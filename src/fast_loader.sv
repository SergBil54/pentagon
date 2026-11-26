module flash_rom_loader #(
    parameter logic [23:0] FLASH_OFFSET = 24'h000000, // Смещение во Flash 
    parameter logic [21:0] PSRAM_OFFSET = 22'h000000, // Целевой адрес ПЗУ в PSRAM
    parameter int          BYTE_COUNT   = 65536       // Размер копирования: 64 КБ (4 банка по 16 КБ)
)(
    input  logic        clk,        //
    input  logic        rst_n,         //

    // Статус загрузки (1 = загрузка завершена)
    output logic        load_done,

    // Физические пины внешней SPI Flash
    output logic        flash_cs_n,
    output logic        flash_clk,
    output logic        flash_mosi,
    input  logic        flash_miso,

    // Интерфейс к PsramController
    output logic        psram_write,
    output logic [21:0] psram_addr,
    output logic [15:0] psram_din,
    input  logic        psram_busy,

    output logic [1:0] led
);

typedef enum logic [2:0] {
    ST_WAIT_CALIB,
    ST_SPI_CMD,
    ST_SPI_READ_BYTE,
    ST_PSRAM_WR,
    ST_PSRAM_WAIT,
    ST_DONE,
    ST_PAUSE
} state_t;

state_t state;
logic [1:0]  spi_div;       // Делитель на 4
logic [5:0]  bit_cnt;
logic [31:0] cmd_shift;     // 8 бит команды 0x03 + 24 бита адреса
logic [7:0]  rx_byte;
logic [16:0] byte_idx;      // Счетчик 0..65536

logic [4:0] cycle;        // max 16

assign psram_addr = PSRAM_OFFSET + {5'd0, byte_idx};
assign psram_din = {rx_byte, rx_byte};

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state      <= ST_WAIT_CALIB;
        load_done  <= 1'b0;
        flash_cs_n <= 1'b1;
        flash_clk  <= 1'b0;
        flash_mosi <= 1'b0;
//        psram_addr <= 22'd0;
//        psram_din  <= 16'd0;
        psram_write<= 1'b0;
        spi_div    <= 2'd0;
        bit_cnt    <= 6'd0;
        cmd_shift  <= 32'd0;
        rx_byte    <= 8'd0;
        byte_idx   <= 17'd0;

        cycle <= 0;
        led <= 2'b11;

    end else begin
        psram_write <= 1'b0;
        case (state)
            // Ждем готовности PSRAM после подачи питания
            ST_WAIT_CALIB: begin
                load_done  <= 1'b0;
                flash_cs_n <= 1'b1;
                flash_clk  <= 1'b0;
//                if (psram_calib) begin
                    cmd_shift  <= {8'h03, FLASH_OFFSET}; // Команда Read Data (0x03) + 24-бит адрес
                    bit_cnt    <= 6'd31;
                    spi_div    <= 2'd0;
                    byte_idx   <= 17'd0;
                    flash_cs_n <= 1'b0;
                    flash_mosi <= 1'b0; // Старший бит 0x03 равен 0
                    state      <= ST_SPI_CMD;
//                end
            end
            // Передача 32 бит (команда 0x03 + адрес во Flash)
            ST_SPI_CMD: begin
                spi_div <= spi_div + 2'd1;
                if (spi_div == 2'd0) begin
                    flash_clk  <= 1'b0;
                    flash_mosi <= cmd_shift[bit_cnt[4:0]];
                end else if (spi_div == 2'd2) begin
                    flash_clk  <= 1'b1; // Flash защелкивает MOSI по переднему фронту
                end else if (spi_div == 2'd3) begin
                    if (bit_cnt == 6'd0) begin
                        bit_cnt <= 6'd7;
                        state   <= ST_SPI_READ_BYTE;
                    end else begin
                        bit_cnt <= bit_cnt - 6'd1;
                    end
                end
            end
            // Чтение очередного байта из SPI Flash (непрерывный поток)
            ST_SPI_READ_BYTE: begin
                spi_div <= spi_div + 2'd1;
                if (spi_div == 2'd0) begin
                    flash_clk <= 1'b0; // Flash выставляет следующий бит на MISO
                end else if (spi_div == 2'd2) begin
                    flash_clk <= 1'b1;
                    rx_byte   <= {rx_byte[6:0], flash_miso};
                end else if (spi_div == 2'd3) begin
                    if (bit_cnt == 6'd0) begin
                        flash_clk <= 1'b0;
                        state     <= ST_PSRAM_WR;
                    end else begin
                        bit_cnt <= bit_cnt - 6'd1;
                    end
                end
            end

            // Запись принятого байта в PSRAM
            ST_PSRAM_WR: begin            
                // write 
                cycle <= cycle + 1;
                if (cycle == 0) begin
                    // issue write command
                    psram_write <= 1'b1;
                end else if (!psram_write && !psram_busy) begin
                    // write finished
                    cycle <= 0;
                    if (byte_idx == BYTE_COUNT - 1) begin
                        state      <= ST_DONE;
                    end else begin
                        byte_idx <= byte_idx + 17'd1;
                        bit_cnt  <= 6'd7;
                        spi_div  <= 2'd0;
                        state    <= ST_SPI_READ_BYTE;
                    end
                end else if (cycle == 11) begin
                    //WRITE TIMEOUT;
                    led[0] <= 1'b0;
                    if(!psram_busy)
                        led[1] <= 1'b0;
                    state <= ST_PAUSE;
                end
            end

            // Загрузка завершена, шина PSRAM свободна для процессора Z80
            ST_DONE: begin
                load_done  <= 1'b1;
                flash_cs_n <= 1'b1;
            end

            ST_PAUSE: begin
            end

            default: state <= ST_WAIT_CALIB;
        endcase
    end
end

endmodule
