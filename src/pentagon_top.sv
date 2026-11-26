module pentagon_top (
    input  logic        sys_clk,          // Входной кварц 27 МГц
    input  logic        sys_rst_n,        // Кнопка сброса (активный 0)

    // Пины внешней SPI Flash (в Gowin IDE включить "Use MSPI as regular IO")
    output logic        flash_cs_n,
    output logic        flash_clk,
    output logic        flash_mosi,
    input  logic        flash_miso,

    // Пины встроенной PSRAM
    output logic [0:0]  O_psram_ck,
    output logic [0:0]  O_psram_ck_n,
    inout  logic [0:0]  IO_psram_rwds,
    inout  logic [7:0]  IO_psram_dq,
    output logic [0:0]  O_psram_reset_n,
    output logic [0:0]  O_psram_cs_n,

    // Пины LCD
    output logic        LCD_CLK,
    output logic        LCD_HYNC,         // HSYNC
    output logic        LCD_SYNC,         // VSYNC
    output logic        LCD_DEN,          // Data Enable
    output logic [4:0]  LCD_R,
    output logic [5:0]  LCD_G,
    output logic [4:0]  LCD_B,
    
    //usb keyboard
    inout logic usb_dn,
    inout logic usb_dp,

    output logic [5:0]  led
);
// =========================================================================
// Тактовые сигналы и сброс
// =========================================================================
logic clk_12;
logic r_pll_lock;

logic clk_70;   
logic clk_70_p;
logic z_pll_lock;

logic rst_n;

rPLL_z80 z_pll (
    .clkin   (sys_clk),
    .lock    (z_pll_lock),
    .clkout  (clk_70),
    .clkoutp (clk_70_p)
);

rPLL_psram r_pll (
    .clkin   (sys_clk),
    .lock    (r_pll_lock),
    .clkout (clk_12)
);
assign pll_lock = z_pll_lock & r_pll_lock;
assign rst_n = sys_rst_n & z_pll_lock & r_pll_lock;
assign O_psram_reset_n = rst_n;

//logic [4:0] cpu_div_cnt;
logic [31:0] cpu_div_cnt;
logic       t80_cen;
logic [1:0] turbo_mode; // 00 = 3.51 МГц, 01 = 7.02 МГц, 10 = 14.04 МГц

assign turbo_mode = 2'b00;

always_ff @(posedge clk_70 or negedge rst_n) begin
    if (!rst_n) begin
        cpu_div_cnt <= 5'd0;
        t80_cen     <= 1'b0;
    end else begin
        t80_cen <= 1'b0;
        case (turbo_mode)
            2'b00: begin // 70.2 / 20 = 3.51 МГц
//                if (cpu_div_cnt == 5'd19) begin
                if (cpu_div_cnt == 32'd35000000) begin
                    cpu_div_cnt <= 5'd0;
                    t80_cen     <= 1'b1;
                end else begin
                    cpu_div_cnt <= cpu_div_cnt + 5'd1;
                end
            end
            2'b01: begin // 70.2 / 10 = 7.02 МГц
                if (cpu_div_cnt >= 5'd9) begin
                    cpu_div_cnt <= 5'd0;
                    t80_cen     <= 1'b1;
                end else begin
                    cpu_div_cnt <= cpu_div_cnt + 5'd1;
                end
            end
            default: begin // 70.2 / 5 = 14.04 МГц
                if (cpu_div_cnt >= 5'd4) begin
                    cpu_div_cnt <= 5'd0;
                    t80_cen     <= 1'b1;
                end else begin
                    cpu_div_cnt <= cpu_div_cnt + 5'd1;
                end
            end
        endcase
    end
end

// =========================================================================
// Контроллер PSRAM (работает на 140.4 МГц, выдает clk_70)
// =========================================================================
//    logic        ip_init_calib;
//    logic [20:0] ip_addr;
//    logic        ip_cmd;
//    logic        ip_cmd_en;
//    logic [31:0] ip_wr_data;
//    logic [3:0]  ip_data_mask;
//    logic [31:0] ip_rd_data;
//    logic        ip_rd_valid;

//    psram_memory_interface_hs psram (
//        .clk            (sys_clk),
//        .memory_clk     (clk_140),
//        .pll_lock       (pll_lock),
//        .rst_n          (rst_n),

//        .O_psram_ck     (O_psram_ck),
//        .O_psram_ck_n   (O_psram_ck_n),
//        .IO_psram_rwds  (IO_psram_rwds),
//        .IO_psram_dq    (IO_psram_dq),
//        .O_psram_reset_n(O_psram_reset_n),
//        .O_psram_cs_n   (O_psram_cs_n),

//        .clk_out        (clk_83),
//        .init_calib     (ip_init_calib),
//        .addr           (ip_addr),
//        .cmd            (ip_cmd),
//        .cmd_en         (ip_cmd_en),
//        .wr_data        (ip_wr_data),
//        .data_mask      (ip_data_mask),
//        .rd_data        (ip_rd_data),
//        .rd_data_valid  (ip_rd_valid)
//    );
// =========================================================================
// Разделение шины PSRAM между загрузчиком ПЗУ и диспетчером памяти Z80
// =========================================================================
logic        rom_tested;
logic        rom_load_done;
//
logic [21:0] test_addr;
logic [7:0]  test_wdata;
logic        test_we;
logic        test_rd;
logic [15:0] test_rdata;
//
logic [21:0] ldr_addr;
logic [7:0]  ldr_wdata;
logic        ldr_we;
//logic        ldr_req;
//
logic [21:0] cpu_m_addr;
logic [7:0]  cpu_m_wdata;
logic        cpu_m_we;
logic        cpu_m_rd;
logic [15:0] cpu_m_rdata;
//logic        cpu_m_req;

//    logic [21:0] psram_addr;
//    logic [7:0]  psram_wdata;
//    logic        psram_we;
//    logic        psram_req;
//    logic        psram_ready;
//    logic [7:0]  psram_rdata;
//    logic        psram_rvalid;
logic [21:0] psram_addr;//
logic [15:0] psram_wdata;//
logic        psram_we;//
logic        psram_rd;//
logic        psram_busy;//
logic [15:0] psram_rdata;//

// До окончания загрузки шиной владеет загрузчик, после — процессор Z80
assign psram_addr  = rom_load_done ? cpu_m_addr  : (!rom_tested ? test_addr : ldr_addr);//
assign psram_wdata = rom_load_done ? cpu_m_wdata : (!rom_tested ? test_wdata : ldr_wdata);//
assign psram_we    = rom_load_done ? cpu_m_we    : (!rom_tested ? test_we : ldr_we);//
//    assign psram_req   = rom_load_done ? cpu_m_req   : ldr_req;
assign psram_rd    = rom_tested ? cpu_m_rd : test_rd;
//assign psram_rdata = rom_tested ? cpu_m_rdata : test_rdata;

logic psram_init;

localparam [21:0] BYTES = 1024*1024;    // Test write/read this many bytes

localparam [1:0] TEST_WRITE = 2'd0;
localparam [1:0] TEST_READ = 2'd1;
localparam [1:0] TEST_DONE = 2'd2;
localparam [1:0] TEST_FAIL_READ_WRONG = 2'd3;
// pass in address to get hash value
`define hash(a) (a[7:0] ^ a[15:8] ^ a[21:16] ^ 8'hc3)


// pipeline addr+1 to meet timing constraint
//logic [8:0] new_addr_0;
//logic [8:0] new_addr_1;
//logic [21:0] new_addr;        // available after 3 cycles
//logic [21:0] address;
//always_ff @(posedge clk_70 or negedge rst_n) begin
//    if(!rst_n)begin
//        new_addr_0<= 9'd0;
//        new_addr_1<= 9'd0;
//        new_addr <= 22'd0;
//    end else begin
////         stage 0
//        new_addr_0 <= address[7:0] + 1;
////         stage 1
//        new_addr_1 <= address[15:8] + new_addr_0[8];
////         stage 2, add higher 6 bits
//        new_addr <= {address[21:16] + new_addr_1[8], new_addr_1[7:0], new_addr_0[7:0]};
//    end
//end
//
logic [3:0] state;
logic [4:0] cycle = 0;        // max 16
logic [7:0] dout_byte = test_addr[0] ? test_rdata[15:8] : test_rdata[7:0];
always_ff @(posedge clk_70 or negedge rst_n)begin
    if (!rst_n) begin
        psram_init     <= 1'b0;
        state <= TEST_WRITE;
        cycle <= 5'b0;
        test_addr <= 22'd0;
        led[2] <= 1'b1;
        led[3] <= 1'b1;
//        led[4] <= 1'b1;
    end else begin
        test_we <= 0;
        test_rd <= 0;        
        if (!psram_busy) begin
            //test ram
            led[3]<=0;
            case(state)
                TEST_WRITE:begin
                    // write some bytes
                    cycle <= cycle + 1;
                    if (cycle == 0) begin
                        // issue write command
                        test_we <= 1;
                        test_wdata <= {`hash(test_addr), `hash(test_addr)};
                    end else if (!test_we && !psram_busy) begin
                        // write finished
                        cycle <= 0;
                        if (test_addr == BYTES - 1) begin
                            state <= TEST_READ;
                            test_addr <= 22'd0;
                        end else
                            test_addr <= test_addr + 1;
                    end else if (cycle == 11) begin//timeout
//                            led[3] <= 0;
                    end
                end
                
                TEST_READ:begin
                    led[2]<=0;
                    // read and verify some bytes
                    cycle <= cycle + 1;
                    if (cycle == 0) begin
                        // issue read command
                        test_rd <= 1;
                    end else if (!test_rd && !psram_busy) begin
                        // read finished
                        cycle <= 0;
                        if (dout_byte != `hash(test_addr)) begin//error
//                            led[3] <= 0;
//                            led[2] <= 0;
                        end else if (test_addr == BYTES - 1) begin
                            state <= TEST_DONE;
                        end else
                            test_addr <= test_addr + 1;
                    end else if (cycle == 16) begin//timeout
//                            led[2] <= 0;
                    end
                end 

                TEST_DONE:begin
                    psram_init <= 1;
                end
                default:begin end
            endcase
        end 
    end
end
// =========================================================================
// Мост пакетного доступа к PSRAM
// =========================================================================
//    psram_bridge mem_subsys (
//        .clk_ram        (clk_83),
//        .rst_n         (rst_n),

//      Байтовый порт PSRAM
//        .psram_addr    (psram_addr),
//        .psram_wdata   (psram_wdata),
//        .psram_we      (psram_we),
//        .psram_req     (psram_req),
//        .psram_ready   (psram_ready),
//        .psram_rdata   (psram_rdata),
//        .psram_rvalid  (psram_rvalid),

//      Связь с IP-ядром PSRAM
//        .ip_init_calib (ip_init_calib),
//        .ip_addr       (ip_addr),
//        .ip_cmd        (ip_cmd),
//        .ip_cmd_en     (ip_cmd_en),
//        .ip_wr_data    (ip_wr_data),
//        .ip_data_mask  (ip_data_mask),
//        .ip_rd_data    (ip_rd_data),
//        .ip_rd_valid   (ip_rd_valid)
//    );
PsramController mem_subsys (
    .clk (clk_70),
    .clk_p (clk_70_p),              // phase-shifted clock for driving O_psram_ck
    .resetn (rst_n),
    .read (psram_rd),               // Set to 1 to read from RAM
    .write (psram_we),              // Set to 1 to write to RAM
    .addr (psram_addr),        // Byte address to read / write
    .din (psram_wdata),         // Data word to write
    .byte_write (1'b1),         // When writing, only write one byte instead of the whole word. 
                    // addr[0]==1 means we write the upper half of din. lower half otherwise.
    .dout (psram_rdata),   // Last read data. Read is always word-based.
    .busy (psram_busy),              // 1 while an operation is in progress

   .O_psram_ck (O_psram_ck),
   .IO_psram_rwds (IO_psram_rwds),
   .IO_psram_dq (IO_psram_dq),
   .O_psram_cs_n (O_psram_cs_n)
);
// =========================================================================
// Загрузчик 64 КБ ПЗУ из SPI Flash в PSRAM 
// =========================================================================
flash_rom_loader #(
    .FLASH_OFFSET (24'h000000),
    .PSRAM_OFFSET (22'h000000),
    .BYTE_COUNT   (65536)
) u_rom_loader (
    .clk         (clk_70),
    .rst_n       (psram_init),
//    .psram_calib (ip_init_calib),
    .load_done   (rom_load_done),

    .flash_cs_n  (flash_cs_n),
    .flash_clk   (flash_clk),
    .flash_mosi  (flash_mosi),
    .flash_miso  (flash_miso),

   .psram_write   (ldr_we),
   .psram_addr    (ldr_addr),
   .psram_din     (ldr_wdata),
   .psram_busy    (psram_busy),

   .led           ()
);

// =========================================================================
// Диспетчер памяти Pentagon 128
// =========================================================================
logic        cpu_reset_n;
logic        cpu_wait_n;
logic        cpu_int_n;
logic [15:0] cpu_addr;
wire  [7:0]  cpu_data;
logic        cpu_m1_n, cpu_mreq_n, cpu_iorq_n, cpu_rd_n, cpu_wr_n;

logic [14:0] vid_addr;     // Адрес внутри видеостраницы (16 КБ)
logic [7:0]  vid_data;
logic [2:0]  border_color;

logic [7:0]  mem_to_cpu_data;
logic        mem_to_cpu_oe;

// Снимаем сброс (активный 0) с Z80 и диспетчера памяти только после загрузки ПЗУ
assign cpu_reset_n = rst_n & rom_load_done;

//    memory_manager u_mem_manager (
//        .clk          (clk_70),
//        .rst_n        (cpu_reset_n),

//        .cpu_addr     (cpu_addr),
//        .cpu_data     (cpu_data),
//        .cpu_m1_n     (cpu_m1_n),
//        .cpu_mreq_n   (cpu_mreq_n),
//        .cpu_iorq_n   (cpu_iorq_n),
//        .cpu_rd_n     (cpu_rd_n),
//        .cpu_wr_n     (cpu_wr_n),
//        .cpu_wait_n   (cpu_wait_n),

//        .vid_addr     (vid_addr),
//        .vid_data     (vid_data),
//        .border       (border_color),

//        .psram_addr   (cpu_m_addr),
//        .psram_wdata  (cpu_m_wdata),
//        .psram_we     (cpu_m_we),
//        .psram_req    (cpu_m_req),
//        .psram_ready  (psram_ready),
//        .psram_rdata  (psram_rdata),
//        .psram_rvalid (psram_rvalid)
//    );
memory_manager u_mem_manager (
    .clk (clk_70),       
    .rst_n (psram_init),     

    .cpu_addr (cpu_addr),
    .cpu_data (cpu_data),      
    .cpu_m1_n (cpu_m1_n),     
    .cpu_mreq_n (cpu_mreq_n),   
    .cpu_iorq_n (cpu_iorq_n),   
    .cpu_rd_n (cpu_rd_n),
    .cpu_wr_n (cpu_wr_n),     
    .cpu_wait_n (cpu_wait_n),   

    .vid_addr (vid_addr),
    .vid_data (vid_data),
    .border (border_color),

    .psram_read (cpu_m_rd),
    .psram_write (cpu_m_we),
    .psram_addr (cpu_m_addr),
    .psram_din (cpu_m_wdata),
    .psram_dout (psram_rdata),
    .psram_busy (psram_busy),

    .led (led[1:0])
);
// =========================================================================
// Процессор Z80
// =========================================================================
T80a #(.Mode(0)) u_z80 (
    .RESET_n   (cpu_reset_n),
    .CLK_n     (clk_70),
    .CEN       (t80_cen),
    .WAIT_n    (1'b1),//(cpu_wait_n),
    .INT_n     (cpu_int_n),
    .NMI_n     (1'b1),
    .BUSRQ_n   (1'b1),
    .M1_n      (cpu_m1_n),
    .MREQ_n    (cpu_mreq_n),
    .IORQ_n    (cpu_iorq_n),
    .RD_n      (cpu_rd_n),
    .WR_n      (cpu_wr_n),
    .RFSH_n    (),
    .HALT_n    (),
    .BUSAK_n   (),
    .A         (cpu_addr),
    .D         (cpu_data),
    .r800_mode (1'b0)
);

// =========================================================================
// Видеоконтроллер Pentagon 128 (40-pin RGB LCD)
// =========================================================================
pentagon_lcd_video #(
    .RES_800x480 (1'b0)
) u_video (
    .clk_14       (clk_12),
    .rst_n        (cpu_reset_n),
    .border_color (border_color),
    .cpu_int_n    (cpu_int_n),
    .bram_b_addr  (vid_addr),
    .bram_b_rdata (vid_data),
    .lcd_pclk     (LCD_CLK),
    .lcd_de       (LCD_DEN),
    .lcd_hsync    (LCD_HYNC),
    .lcd_vsync    (LCD_SYNC),
    .lcd_bl       (),
    .lcd_r        (LCD_R),
    .lcd_g        (LCD_G),
    .lcd_b        (LCD_B)
);

keyboard kbr(
    .clk (clk_70),
    .clk_usb (clk_12),
    .rst_n (cpu_reset_n),
    .usb_dp (usb_dp),
    .usb_dn (usb_dn),
    .cpu_addr (cpu_addr),
    .cpu_data (cpu_data),
    .iorq_n (cpu_iorq_n),
    .rd_n (cpu_rd_n),
    .fn ()
);

// =========================================================================
// Диагностика, активный 0
// =========================================================================
//assign led[2] = cpu_m1_n;         // Загорается при выборке команды Z80
//assign led[3] = cpu_rd_n;   // Горит, когда 64 КБ ПЗУ скопировано из Flash в PSRAM
assign led[4] = cpu_wr_n;       // Горит при ожидании PSRAM
assign led[5] = cpu_reset_n;      // Горит, пока сброс Z80 активен

endmodule