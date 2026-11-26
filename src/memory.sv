//A[15:14]
//  0  0    0000-3FFF   rom
//  0  1    4000-7FFF   pg5(fix),video
//  1  0    8000-BFFF   pg2(fix)
//  1  1    C000-FFFF   pg_mux

//PORT FE
//A0=0 IORQ=0 WR=0

//PORT 7FFD
//A15=0 A1=0 IORQ=0 WR=0
//2:0   pg_mux number
//3     videо select 0-5,1-7
//4     rom select 0-128k, 1-48k
//5     lock bit

//dos active. tr dos rom
//<=1   M1=0,MREQ=0,A[15:8]=3D,rom select=48k
//<=0   MREQ=0,A[15:8]!=00

module memory_manager
(
    input  logic        clk,       // Тактирование (единый домен с psram_bridge)
    input  logic        rst_n,     // Сброс (активный 0)

    // Интерфейс Z80
    input  logic [15:0] cpu_addr,
    inout  logic [7:0]  cpu_data,      // Данные К процессору
    input  logic        cpu_m1_n,     // Цикл выборки инструкции
    input  logic        cpu_mreq_n,   // Запрос памяти
    input  logic        cpu_iorq_n,   // Запрос ввода-вывода
    input  logic        cpu_rd_n,     // Строб чтения
    input  logic        cpu_wr_n,     // Строб записи
    output logic        cpu_wait_n,   // Блокировка если память медленная

    // Интерфейс Видеоконтроллера
    input  logic [14:0] vid_addr,     // Адрес внутри видеостраницы (16 КБ)
    output logic [7:0]  vid_data,
    output logic [2:0]  border,

    // Интерфейс к байтовому адаптеру PSRAM 
    output logic [21:0] psram_addr,
    output logic [7:0]  psram_wdata,
    output logic        psram_we,
    output logic        psram_req,
    input  logic        psram_ready,
    input  logic [7:0]  psram_rdata,
    input  logic        psram_rvalid,
    output logic [5:0]  led
);

// =========================================================================
// Синхронизация управляющих сигналов Z80 в домен clk
// =========================================================================
logic [1:0] m1_sync, mreq_sync, iorq_sync, rd_sync, wr_sync;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        m1_sync   <= 2'b11;
        mreq_sync <= 2'b11;
        iorq_sync <= 2'b11;
        rd_sync   <= 2'b11;
        wr_sync   <= 2'b11;
    end else begin
        m1_sync   <= {m1_sync[0],   cpu_m1_n};
        mreq_sync <= {mreq_sync[0], cpu_mreq_n};
        iorq_sync <= {iorq_sync[0], cpu_iorq_n};
        rd_sync   <= {rd_sync[0],   cpu_rd_n};
        wr_sync   <= {wr_sync[0],   cpu_wr_n};
    end
end

logic m1_n, mreq_n, iorq_n, rd_n, wr_n;
assign m1_n   = m1_sync[1];
assign mreq_n = mreq_sync[1];
assign iorq_n = iorq_sync[1];
assign rd_n   = rd_sync[1];
assign wr_n   = wr_sync[1];

// =========================================================================
// Логика портов и автомата TR-DOS
// =========================================================================
logic [7:0] port_eff7_reg;
logic [7:0] port_7ffd_reg;
logic [7:0] port_dffd_reg;
logic [7:0] port_xxfe_reg;

logic       dos_active;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        port_eff7_reg <= '0;
        port_7ffd_reg <= '0;
        port_dffd_reg <= '0;
        dos_active    <= 1'b0;
    end else begin
        if(!iorq_n && !wr_n && !cpu_addr[0])begin 
            port_xxfe_reg<=cpu_data; 
        end
        if(!iorq_n && !wr_n && m1_n && !cpu_addr[1] && !cpu_addr[15] && !port_7ffd_reg[5])begin 
            port_7ffd_reg[5:0]<=cpu_data[5:0];
        end

        // Автомат переключения ПЗУ TR-DOS
        if (!mreq_n) begin
            // Вход в TR-DOS: выборка инструкции (M1=0) по адресам #3D00-#3DFF при активном 48K ROM
            if (!m1_n && (cpu_addr[15:8] == 8'h3D) && port_7ffd_reg[4]) begin
                dos_active <= 1'b1;
            end
            // Выход из TR-DOS: любое обращение к памяти выше #3FFF (в область ОЗУ)
            else if (cpu_addr[15:14] != 2'b00) begin
                dos_active <= 1'b0;
            end
        end
    end
end
    
assign border = port_xxfe_reg [2:0];
// =========================================================================
// Трансляция адресов и выбор источника памяти
// =========================================================================
logic       is_rom;
logic [2:0] target_ram_page;
logic [1:0] target_rom_bank;
logic       is_bram_page; // 1 = страница 5 или 7 (идем в BSRAM), 0 = идем в PSRAM

always_comb begin
    is_rom          = (cpu_addr[15:14] == 2'b00);
    target_ram_page = 3'd0;

    // Выбор страницы ОЗУ в зависимости от окна Z80
    case (cpu_addr[15:14])
        2'b01:   target_ram_page = 3'd5;              // #4000-#7FFF -> всегда стр. 5
        2'b10:   target_ram_page = 3'd2;              // #8000-#BFFF -> всегда стр. 2
        2'b11:   target_ram_page = port_7ffd_reg[2:0]; // #C000-#FFFF -> из порта #7FFD
        default: target_ram_page = 3'd0;
    endcase

    // Выбор банка ПЗУ
    if (dos_active) begin
        target_rom_bank = 2'b10;//tr-dos
    end else begin
        target_rom_bank = port_7ffd_reg[4] ? 2'b01 : 2'b00;
    end

    // Страницы 5 (3'b101) и 7 (3'b111) лежат в быстрой внутренней BSRAM
    is_bram_page = (!is_rom) && (target_ram_page == 3'd5 || target_ram_page == 3'd7);

    // Формирование 22-битного физического адреса в PSRAM:
    // 0x000000 - 0x00FFFF (64 КБ):  4 банка ПЗУ по 16 КБ
    // 0x010000 - 0x02FFFF (128 КБ): Страницы ОЗУ 0..7 по 16 КБ
    if (is_rom) begin
        psram_addr = {6'b000000, target_rom_bank, cpu_addr[13:0]};
    end else begin
        psram_addr = {5'b00001, target_ram_page, cpu_addr[13:0]};
    end
end

// =========================================================================
// Внутренняя BSRAM (32 КБ: страницы 5 и 7) как Dual-Port RAM
// =========================================================================
(* ram_style = "block" *) logic [7:0] bram_vram [0:32767];

logic [7:0]  bram_cpu_dout;
logic [14:0] bram_cpu_addr;
logic [14:0] bram_vid_addr;
logic        bram_cpu_we;

// Старший бит адреса = 0 для стр. 5 (3'b101 -> bit 1 = 0), 1 для стр. 7 (3'b111 -> bit 1 = 1)
assign bram_cpu_addr = {target_ram_page[1], cpu_addr[13:0]};
assign bram_vid_addr = {port_7ffd_reg[3], vid_addr[13:0]};
assign bram_cpu_we   = (!mreq_n && !wr_n && is_bram_page);

// Порт А: Процессор Z80
always_ff @(posedge clk) begin
    if (bram_cpu_we) begin
        bram_vram[bram_cpu_addr] <= cpu_data;
    end else begin
        bram_cpu_dout <= bram_vram[bram_cpu_addr];
    end
end

// Порт B: Видеоконтроллер, только чтение
always_ff @(posedge clk) begin
    vid_data <= bram_vram[bram_vid_addr];
end
// -------------------------------------------------------------------------
// Конечный автомат обмена с PSRAM
// -------------------------------------------------------------------------
typedef enum logic [1:0] {
    S_IDLE,
    S_WAIT_ACK,
    S_WAIT_DONE,
    S_HOLD
} psram_fsm_t;

psram_fsm_t state;
logic [7:0] latched_rdata;
logic       psram_done;
logic       mreq_active;
logic       need_psram;

assign mreq_active = !cpu_mreq_n && (!cpu_rd_n || !cpu_wr_n);
assign need_psram  = mreq_active && !is_bram_page;//hit_bram;

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state         <= S_IDLE;
        psram_req     <= 1'b0;
        psram_we      <= 1'b0;
        psram_wdata   <= 8'd0;
        latched_rdata <= 8'd0;
        psram_done    <= 1'b0;
    end else begin
        case (state)
            //Ждем запрос от Z80 и готовность адаптера PSRAM
            S_IDLE: begin
                psram_req  <= 1'b0;
                psram_done <= 1'b0;
                if (need_psram && psram_ready) begin
                    psram_we    <= !cpu_wr_n;
                    psram_wdata <= cpu_data;
                    psram_req   <= 1'b1;
                    state       <= S_WAIT_ACK;
                end
            end

            //Удерживаем psram_req = 1, пока адаптер PSRAM не примет запрос (psram_ready упадет в 0)
            S_WAIT_ACK: begin
                if (!psram_ready) begin
                    psram_req <= 1'b0;
                    state     <= S_WAIT_DONE;
                end
            end

            //Ждем завершения операции от адаптера PSRAM
            S_WAIT_DONE: begin
                if (psram_rvalid) begin
                    latched_rdata <= psram_rdata;
                end
                // Как только адаптер снова готов (psram_ready == 1) — транзакция завершена!
                if (psram_ready) begin
                    psram_done <= 1'b1;
                    state      <= S_HOLD;
                end
            end

            //Ждем, пока Z80 завершит текущий цикл MREQ
            S_HOLD: begin
                if (!mreq_active) begin
                    psram_done <= 1'b0;
                    state      <= S_IDLE;
                end
            end

            default: state <= S_IDLE;
        endcase
    end
end

// Асинхронный WAIT_n активируется мгновенно по фронту MREQ при обращении к PSRAM
logic raw_need_psram;
assign raw_need_psram = !cpu_mreq_n && (!cpu_rd_n || !cpu_wr_n) && !is_bram_page && !(is_rom && !cpu_wr_n);

assign cpu_wait_n = !(raw_need_psram && !psram_done);
assign cpu_data = (!cpu_mreq_n && !cpu_rd_n) ? (is_bram_page ? bram_cpu_dout : latched_rdata) : 8'hZZ;

assign led[0] = ~dos_active;        // Горит, когда rPLL захватил частоту 140.4 МГц
assign led[1] = ~port_7ffd_reg[4];   // Горит, когда встроенная PSRAM успешно откалибровалась
assign led[2] = 1'b1;   // Горит, когда 64 КБ ПЗУ скопировано из Flash в PSRAM

endmodule