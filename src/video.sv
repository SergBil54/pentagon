module pentagon_lcd_video #(
    parameter bit RES_800x480 = 1'b0 // 0 = 480x272 (4.3"), 1 = 800x480 (5"/7")
)(
    input  logic        clk_14,        // 14.04 МГц (с выхода clkoutd rPLL_1)
    input  logic        rst_n,         // Сброс (активный 0)

    input  logic [2:0]  border_color,  // Цвет бордюра из порта 0xFE (биты [2:0])

    // Прерывание для процессора T80a
    output logic        cpu_int_n,     // Активный 0 (длительность 32 такта Z80)

    // Порт B BSRAM (подключается к memory_manager)
    output logic [14:0] bram_b_addr,
    input  logic [7:0]  bram_b_rdata,

    // 40-pin Parallel RGB LCD интерфейс (формат RGB565)
    output logic        lcd_pclk,      // Пиксель-клок на дисплей
    output logic        lcd_de,        // Data Enable (1 = видимая область)
    output logic        lcd_hsync,     // Строчная синхронизация (активный 0)
    output logic        lcd_vsync,     // Кадровая синхронизация (активный 0)
    output logic        lcd_bl,        // Включение подсветки (1 = вкл)
    output logic [4:0]  lcd_r,         // Красный (5 бит)
    output logic [5:0]  lcd_g,         // Зеленый (6 бит)
    output logic [4:0]  lcd_b          // Синий (5 бит)
);

//-------------------------------------------------------------------------
//Тайминги развертки (480x272 @ ~60 Гц при 14.04 МГц, либо 800x480)
//-------------------------------------------------------------------------
localparam int H_ACTIVE = RES_800x480 ? 800 : 480;
localparam int H_FP     = RES_800x480 ? 40  : 8;
localparam int H_SYNC   = RES_800x480 ? 48  : 41;
localparam int H_BP     = RES_800x480 ? 40  : 8;
localparam int H_TOTAL  = H_ACTIVE + H_FP + H_SYNC + H_BP;

localparam int V_ACTIVE = RES_800x480 ? 480 : 272;
localparam int V_FP     = RES_800x480 ? 13  : 4;
localparam int V_SYNC   = RES_800x480 ? 3   : 10;
localparam int V_BP     = RES_800x480 ? 29  : 4;
localparam int V_TOTAL  = V_ACTIVE + V_FP + V_SYNC + V_BP;

// Смещение окна ZX Spectrum (256x192 или 512x384) по центру LCD
localparam int ZX_W     = RES_800x480 ? 512 : 256;
localparam int ZX_H     = RES_800x480 ? 384 : 192;
localparam int WIN_X0   = (H_ACTIVE - ZX_W) / 2;
localparam int WIN_Y0   = (V_ACTIVE - ZX_H) / 2;

logic [10:0] h_cnt;
logic [9:0]  v_cnt;
logic [4:0]  flash_cnt;
logic [7:0]  int_timer;

//-------------------------------------------------------------------------
//Счетчики развертки, синхроимпульсы и генератор INT_n
//-------------------------------------------------------------------------
always_ff @(posedge clk_14 or negedge rst_n) begin
    if (!rst_n) begin
        h_cnt     <= 11'd0;
        v_cnt     <= 10'd0;
        flash_cnt <= 5'd0;
        int_timer <= 8'd0;
        cpu_int_n <= 1'b1;
    end else begin
        if (h_cnt == H_TOTAL - 1) begin
            h_cnt <= 11'd0;
            if (v_cnt == V_TOTAL - 1) begin
                v_cnt     <= 10'd0;
                flash_cnt <= flash_cnt + 5'd1;
            end else begin
                v_cnt <= v_cnt + 10'd1;
            end
        end else begin
            h_cnt <= h_cnt + 11'd1;
        end

        // Запуск прерывания INT_n в начале обратного хода кадра (32 такта Z80)
        if (h_cnt == 11'd0 && v_cnt == V_ACTIVE + V_FP) begin
            int_timer <= 8'd128;
            cpu_int_n <= 1'b0;
        end else if (int_timer != 8'd0) begin
            int_timer <= int_timer - 8'd1;
            cpu_int_n <= 1'b0;
        end else begin
            cpu_int_n <= 1'b1;
        end
    end
end

// Сигналы синхронизации LCD
assign lcd_pclk  = ~clk_14;
assign lcd_bl    = 1'b1;
assign lcd_de    = (h_cnt < H_ACTIVE) && (v_cnt < V_ACTIVE);
assign lcd_hsync = !((h_cnt >= H_ACTIVE + H_FP) && (h_cnt < H_ACTIVE + H_FP + H_SYNC));
assign lcd_vsync = !((v_cnt >= V_ACTIVE + V_FP) && (v_cnt < V_ACTIVE + V_FP + V_SYNC));

//-------------------------------------------------------------------------
//Вычисление координат ZX Spectrum (0..255 x 0..191) и предвыборка из BSRAM
//-------------------------------------------------------------------------
logic in_zx_x, in_zx_y, in_zx_area, first_ch;
logic [8:0] rel_x;//пиксель lcd x
logic [8:0] rel_y;//пиксель lcd y
logic [4:0] zx_x;//байт пикселя x
logic [7:0] zx_y;//строка пикселя у 

always_comb begin
    in_zx_x    = (h_cnt >= WIN_X0) && (h_cnt < WIN_X0 + ZX_W);
    in_zx_y    = (v_cnt >= WIN_Y0) && (v_cnt < WIN_Y0 + ZX_H);
    in_zx_area = in_zx_x && in_zx_y;
    first_ch   = (h_cnt == WIN_X0-11'd1 ) && in_zx_y;

    rel_x = 9'(h_cnt - WIN_X0);
    rel_y = 9'(v_cnt - WIN_Y0);

    zx_x  = /*RES_800x480 ? rel_x[8:1] :*/ rel_x[7:3]+ 5'd1;
    zx_y  = /*RES_800x480 ? rel_y[8:1] :*/ rel_y[7:0];
end

logic [14:0] pixel_addr;
logic [14:0] attr_addr;
logic [2:0]  sub_x;

assign pixel_addr = {2'b00, zx_y[7:6], zx_y[2:0], zx_y[5:3], zx_x[4:0]};
assign attr_addr  = {5'b10110, zx_y[7:3], zx_x[4:0]};
assign sub_x      = /*RES_800x480 ? rel_x[3:1] :*/ rel_x[2:0];

logic [7:0] next_pixel_byte;
logic [7:0] next_attr_byte;
logic [7:0] pixel_byte;
logic [7:0] attr_byte;

logic fetch_phase;
assign fetch_phase = /*RES_800x480 ? rel_x[0] :*/ h_cnt[0];
assign bram_b_addr = !fetch_phase ? pixel_addr : attr_addr;

always_ff @(posedge clk_14 or negedge rst_n) begin
    if (!rst_n) begin
        pixel_byte  <= 8'd0;
        attr_byte   <= 8'd0;
        next_pixel_byte  <= 8'd0;
        next_attr_byte   <= 8'd0;
    end else begin
        if (!fetch_phase) begin
            next_pixel_byte <= bram_b_rdata;
        end else begin
            next_attr_byte  <= bram_b_rdata;
        end
        if((sub_x == 7 && in_zx_y)/*||(sub_x == 6 && first_ch)*/)begin
            pixel_byte <= next_pixel_byte;
            attr_byte <= next_attr_byte;
        end
    end
end

//-------------------------------------------------------------------------
//Декодирование палитры ZX Spectrum (GRB + BRIGHT + FLASH) в RGB565
//-------------------------------------------------------------------------
logic       pixel_bit;
logic       flash_invert;
logic       use_ink;
logic [2:0] zx_color;
logic       zx_bright;

always_comb begin
    zx_color  = border_color;
    zx_bright = 1'b0;
    lcd_r     = 5'd0;
    lcd_g     = 6'd0;
    lcd_b     = 5'd0;

    pixel_bit    = pixel_byte[3'd7 - sub_x];
    flash_invert = attr_byte[7] && flash_cnt[4];
    use_ink      = pixel_bit ^ flash_invert;

    if (in_zx_area) begin
        zx_bright = ((attr_byte & 8'h40) != 8'd0); // Бит 6 = BRIGHT
        zx_color  = use_ink ? attr_byte[2:0] : attr_byte[5:3];
    end

    if (lcd_de) begin
        // В ZX Spectrum порядок битов цвета: D2=Green, D1=Red, D0=Blue
        lcd_r = zx_color[1] ? (zx_bright ? 5'b11111  : 5'b10110)  : 5'd0;
        lcd_g = zx_color[2] ? (zx_bright ? 6'b111111 : 6'b101100) : 6'd0;
        lcd_b = zx_color[0] ? (zx_bright ? 5'b11111  : 5'b10110)  : 5'd0;
    end
end

endmodule
