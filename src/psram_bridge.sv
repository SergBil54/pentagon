module psram_bridge (
    // Тактирование и сброс
    input  logic        clk_ram,        // clk_out PSRAM IP
    input  logic        rst_n,

    //=========================================================================
    //БАЙТОВЫЙ ПОРТ PSRAM
    //=========================================================================
    input  logic [21:0] psram_addr,    // 4 МБ = 22 бита адреса
    input  logic [7:0]  psram_wdata,
    input  logic        psram_we,      // 1 = запись, 0 = чтение
    input  logic        psram_req,     // Запрос транзакции
    output logic        psram_ready,   // 1 = контроллер свободен
    output logic [7:0]  psram_rdata,
    output logic        psram_rvalid,  // 1 = данные на psram_rdata валидны

    //=========================================================================
    //ИНТЕРФЕЙС К PSRAM
    //=========================================================================
    input  logic        ip_init_calib,
    output logic [20:0] ip_addr,
    output logic        ip_cmd,
    output logic        ip_cmd_en,
    output logic [31:0] ip_wr_data,
    output logic [3:0]  ip_data_mask,
    input  logic [31:0] ip_rd_data,
    input  logic        ip_rd_valid
);
//-------------------------------------------------------------------------
//Байтовый адаптер для PSRAM
//-------------------------------------------------------------------------
typedef enum logic [2:0] {
    ST_CALIB,
    ST_IDLE,
    ST_WRITE_BURST,
    ST_READ_WAIT,
    ST_READ_DRAIN,
    ST_COOLDOWN
} state_t;

state_t state;
logic [1:0] beat_cnt;
logic [1:0] byte_sel;
logic [3:0] cooldown_cnt;

// Выравнивание адреса на 4 байта
assign ip_addr = {psram_addr[21:2], 1'b0};

always_ff @(posedge clk_ram or negedge rst_n) begin
    if (!rst_n) begin
        state        <= ST_CALIB;
        ip_cmd       <= 1'b0;
        ip_cmd_en    <= 1'b0;
        ip_wr_data   <= 32'd0;
        ip_data_mask <= 4'hF;
        psram_ready  <= 1'b0;
        psram_rdata  <= 8'd0;
        psram_rvalid <= 1'b0;
        beat_cnt     <= 2'd0;
        byte_sel     <= 2'd0;
        cooldown_cnt <= 4'd0;
    end else begin
        ip_cmd_en    <= 1'b0;
        psram_rvalid <= 1'b0;

        case (state)
            ST_CALIB: begin
                psram_ready <= 1'b0;
                if (ip_init_calib) begin
                    state       <= ST_IDLE;
                    psram_ready <= 1'b1;
                end
            end

            ST_IDLE: begin
                psram_ready <= 1'b1;
                if (psram_req) begin
                    psram_ready <= 1'b0;
                    byte_sel    <= psram_addr[1:0];
                    beat_cnt    <= 2'd0;
                    ip_cmd_en   <= 1'b1;

                    if (psram_we) begin
                        ip_cmd     <= 1'b1;
                        ip_wr_data <= {4{psram_wdata}};
                        case (psram_addr[1:0])
                            2'd0: ip_data_mask <= 4'b1110;
                            2'd1: ip_data_mask <= 4'b1101;
                            2'd2: ip_data_mask <= 4'b1011;
                            2'd3: ip_data_mask <= 4'b0111;
                        endcase
                        state <= ST_WRITE_BURST;
                    end else begin
                        ip_cmd       <= 1'b0;
                        ip_data_mask <= 4'b0000;
                        state        <= ST_READ_WAIT;
                    end
                end
            end

            ST_WRITE_BURST: begin
                ip_data_mask <= 4'b1111; // Маскируем остальные 12 байт пакета
                if (beat_cnt == 2'd2) begin
                    cooldown_cnt <= 4'd5;
                    state        <= ST_COOLDOWN;
                end else begin
                    beat_cnt <= beat_cnt + 2'd1;
                end
            end

            ST_READ_WAIT: begin
                if (ip_rd_valid) begin
                    case (byte_sel)
                        2'd0: psram_rdata <= ip_rd_data[7:0];
                        2'd1: psram_rdata <= ip_rd_data[15:8];
                        2'd2: psram_rdata <= ip_rd_data[23:16];
                        2'd3: psram_rdata <= ip_rd_data[31:24];
                    endcase
                    psram_rvalid <= 1'b1;
                    beat_cnt     <= 2'd1;
                    state        <= ST_READ_DRAIN;
                end
            end

            ST_READ_DRAIN: begin
                if (ip_rd_valid) begin
                    if (beat_cnt == 2'd3) begin
                        cooldown_cnt <= 4'd3;
                        state        <= ST_COOLDOWN;
                    end else begin
                        beat_cnt <= beat_cnt + 2'd1;
                    end
                end
            end

            ST_COOLDOWN: begin
                if (cooldown_cnt == 4'd0) begin
                    state       <= ST_IDLE;
                    psram_ready <= 1'b1;
                end else begin
                    cooldown_cnt <= cooldown_cnt - 4'd1;
                end
            end

            default: state <= ST_CALIB;
        endcase
    end
end

endmodule
