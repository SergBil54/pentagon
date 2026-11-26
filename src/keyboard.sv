//A8 = 0 (0xFEFE): CAPS SHIFT, Z, X, C, V (от D0 к D4)
//A9 = 0 (0xFDFE): A, S, D, F, G
//A10 = 0 (0xFBFE): Q, W, E, R, T
//A11 = 0 (0xF7FE): 1, 2, 3, 4, 5
//A12 = 0 (0xEFFE): 0, 9, 8, 7, 6
//A13 = 0 (0xDFFE): P, O, I, U, Y
//A14 = 0 (0xBFFE): ENTER, L, K, J, H
//A15 = 0 (0x7FFE): SPACE, SYMBOL SHIFT, M, N, B

module keyboard
(
    input  logic        clk,       //
    input  logic        clk_usb,
    input  logic        rst_n,     // Сброс (активный 0)

    inout  logic        usb_dp,
    inout  logic        usb_dn,
    // Интерфейс Z80
    input  logic [15:0] cpu_addr,
    inout  logic [7:0]  cpu_data,      // Данные К процессору
    input  logic        iorq_n,   // Запрос ввода-вывода
    input  logic        rd_n,     // Строб чтения
    
    output logic [12:1] fn
);

logic [7:0] key0;
logic [7:0] key1;
logic [7:0] key2;
logic [7:0] key3;
logic [7:0] key4;
logic [7:0] key5;
logic [7:0] key6;
logic [47:0]data;
logic new_packet;
logic [1:0] new_packet_r;
logic prev_new_packet;
logic conerr;

logic [4:0] keys [11:0];
logic [4:0] row0;
logic [4:0] row1;
logic [4:0] row2;
logic [4:0] row3;
logic [4:0] row4;
logic [4:0] row5;
logic [4:0] row6;
logic [4:0] row7;

ukp2key usb_controller(
    .usbclk (clk_usb),		// 12MHz
    .usbrst_n (rst_n),	// reset
	.usb_dm (usb_dn), 
    .usb_dp (usb_dp),
	.key0 (key0), // modifiers
	.key1 (key1), // pressed keys 1-6
	.key2 (key2),
	.key3 (key3),
	.key4 (key4),
	.key5 (key5),
	.key6 (key6),
	.new_packet (new_packet),
    .conerr (conerr)
);

always_ff @(posedge clk) begin
    new_packet_r[0] <= new_packet;
    new_packet_r[1] <= new_packet_r[0];
end

assign data = {key1, key2, key3, key4, key5, key6};

//Output addressed row to ULA
assign row0 = !cpu_addr[8]  ? keys[0] : 5'b11111;
assign row1 = !cpu_addr[9]  ? keys[1] : 5'b11111;
assign row2 = !cpu_addr[10] ? keys[2] : 5'b11111;
assign row3 = !cpu_addr[11] ? keys[3] : 5'b11111;
assign row4 = !cpu_addr[12] ? keys[4] : 5'b11111;
assign row5 = !cpu_addr[13] ? keys[5] : 5'b11111;
assign row6 = !cpu_addr[14] ? keys[6] : 5'b11111;
assign row7 = !cpu_addr[15] ? keys[7] : 5'b11111;

//assign cpu_data = {3'd0, row0 & row1 & row2 & row3 & row4 & row5 & row6 & row7};

always_ff @(negedge clk or negedge rst_n)begin
    if (!rst_n) begin
        keys[0] <= 5'b11111;
        keys[1] <= 5'b11111;
        keys[2] <= 5'b11111;
        keys[3] <= 5'b11111;
        keys[4] <= 5'b11111;
        keys[5] <= 5'b11111;
        keys[6] <= 5'b11111;
        keys[7] <= 5'b11111;
        keys[8] <= 5'b00000;
        keys[9] <= 5'b00000;
        keys[10]<= 5'b00000;
        keys[11]<= 5'b00000;
        fn <= 12'b000000000000;
    end else begin
        if(prev_new_packet != new_packet_r[1])begin
            prev_new_packet <= new_packet_r[1];
            
            keys[0] <= 5'b11111;
            keys[1] <= 5'b11111;
            keys[2] <= 5'b11111;
            keys[3] <= 5'b11111;
            keys[4] <= 5'b11111;
            keys[5] <= 5'b11111;
            keys[6] <= 5'b11111;
            keys[7] <= 5'b11111;
            keys[8] <= 5'b00000;
            keys[9] <= 5'b00000;
            keys[10]<= 5'b00000;
            keys[11]<= 5'b00000;
            fn <= 12'b000000000000;

            if(key0[1]) keys[0][0] <= 1'b0;  
            if(key0[3]) keys[11][3]<= 1'b0;
            if(key0[4]) keys[7][1] <= 1'b0;
            if(key0[5]) keys[0][0] <= 1'b0;

            for (int ii = 0; ii < 6; ii++) begin
                case (data[ii*8 +: 8])
                    8'h1d: keys[0][1] <= 1'b0; // Z
                    8'h1b: keys[0][2] <= 1'b0; // X
                    8'h06: keys[0][3] <= 1'b0; // C
                    8'h19: keys[0][4] <= 1'b0; // V

                    8'h04: keys[1][0] <= 1'b0; // A
                    8'h16: keys[1][1] <= 1'b0; // S
                    8'h07: keys[1][2] <= 1'b0; // D
                    8'h09: keys[1][3] <= 1'b0; // F
                    8'h0a: keys[1][4] <= 1'b0; // G

                    8'h14: keys[2][0] <= 1'b0; // Q
                    8'h1a: keys[2][1] <= 1'b0; // W
                    8'h08: keys[2][2] <= 1'b0; // E
                    8'h15: keys[2][3] <= 1'b0; // R
                    8'h17: keys[2][4] <= 1'b0; // T

                    8'h1e: keys[3][0] <= 1'b0; // 1
                    8'h1f: keys[3][1] <= 1'b0; // 2
                    8'h20: keys[3][2] <= 1'b0; // 3
                    8'h21: keys[3][3] <= 1'b0; // 4
                    8'h22: keys[3][4] <= 1'b0; // 5

                    8'h27: keys[4][0] <= 1'b0; // 0
                    8'h26: keys[4][1] <= 1'b0; // 9
                    8'h25: keys[4][2] <= 1'b0; // 8
                    8'h24: keys[4][3] <= 1'b0; // 7
                    8'h23: keys[4][4] <= 1'b0; // 6

                    8'h13: keys[5][0] <= 1'b0; // P
                    8'h12: keys[5][1] <= 1'b0; // O
                    8'h0c: keys[5][2] <= 1'b0; // I
                    8'h18: keys[5][3] <= 1'b0; // U
                    8'h1c: keys[5][4] <= 1'b0; // Y

                    8'h28: keys[6][0] <= 1'b0; // ENTER
                    8'h0f: keys[6][1] <= 1'b0; // L
                    8'h0e: keys[6][2] <= 1'b0; // K
                    8'h0d: keys[6][3] <= 1'b0; // J
                    8'h0b: keys[6][4] <= 1'b0; // H

                    8'h2c: keys[7][0] <= 1'b0; // SPACE
                    8'h10: keys[7][2] <= 1'b0; // M
                    8'h11: keys[7][3] <= 1'b0; // N
                    8'h05: keys[7][4] <= 1'b0; // B

                    // Cursor keys
                    8'h50: begin keys[0][0] <= 1'b0; keys[3][4] <= 1'b0; end // Left (CAPS 5)
                    8'h51: begin keys[0][0] <= 1'b0; keys[4][4] <= 1'b0; end // Down (CAPS 6)
                    8'h52: begin keys[0][0] <= 1'b0; keys[4][3] <= 1'b0; end // Up (CAPS 7)
                    8'h4f: begin keys[0][0] <= 1'b0; keys[4][2] <= 1'b0; end // Right (CAPS 8)

                    // Other special keys sent to the ULA as key combinations
                    8'h2a: begin keys[0][0] <= 1'b0; keys[4][0] <= 1'b0; end // Backspace (CAPS 0)
                    8'h39: begin keys[0][0] <= 1'b0; keys[3][1] <= 1'b0; end // Caps lock (CAPS 2)
                    8'h2b: begin keys[0][0] <= 1'b0; keys[7][0] <= 1'b0; end // Tab (CAPS SPACE)
                    8'h37: begin keys[7][2] <= 1'b0; keys[7][1] <= 1'b0; end // .
                    8'h2d: begin keys[6][3] <= 1'b0; keys[7][1] <= 1'b0; end // -
                    8'h35: begin keys[3][0] <= 1'b0; keys[0][0] <= 1'b0; end // ` (EDIT)
                    8'h36: begin keys[7][3] <= 1'b0; keys[7][1] <= 1'b0; end // ,
                    8'h33: begin keys[5][1] <= 1'b0; keys[7][1] <= 1'b0; end // ;
                    8'h34: begin keys[5][0] <= 1'b0; keys[7][1] <= 1'b0; end // "
                    8'h31: begin keys[0][1] <= 1'b0; keys[7][1] <= 1'b0; end // :
                    8'h2e: begin keys[6][1] <= 1'b0; keys[7][1] <= 1'b0; end // =
                    8'h2f: begin keys[4][2] <= 1'b0; keys[7][1] <= 1'b0; end // (
                    8'h30: begin keys[4][1] <= 1'b0; keys[7][1] <= 1'b0; end // )
                    8'h38: begin keys[0][3] <= 1'b0; keys[7][1] <= 1'b0; end // ?

                    // Kempston keys
                    8'h5e: keys[8][0] <= 1'b1; // [6] (Right)
                    8'h5c: keys[8][1] <= 1'b1; // [4] (Left)
                    8'h5a: keys[8][2] <= 1'b1; // [2] (Down)
                    8'h60: keys[8][3] <= 1'b1; // [8] (Up)
                    8'h62: keys[8][4] <= 1'b1; // [0] (Fire)

                    // Fx keys
                    8'h3a: begin keys[9][0]  <= 1'b1; fn[1]  <= 1'b1; end // F1
                    8'h3b: begin keys[9][1]  <= 1'b1; fn[2]  <= 1'b1; end // F2
                    8'h3c: begin keys[9][2]  <= 1'b1; fn[3]  <= 1'b1; end // F3
                    8'h3d: begin keys[9][3]  <= 1'b1; fn[4]  <= 1'b1; end // F4
                    8'h3e: begin keys[9][4]  <= 1'b1; fn[5]  <= 1'b1; end // F5
                    8'h3f: begin keys[10][0] <= 1'b1; fn[6]  <= 1'b1; end // F6
                    8'h40: begin keys[10][1] <= 1'b1; fn[7]  <= 1'b1; end // F7
                    8'h41: begin keys[10][2] <= 1'b1; fn[8]  <= 1'b1; end // F8
                    8'h42: begin keys[10][3] <= 1'b1; fn[9]  <= 1'b1; end // F9
                    8'h43: begin keys[10][4] <= 1'b1; fn[10] <= 1'b1; end // F10
                    8'h44: begin keys[11][0] <= 1'b1; fn[11] <= 1'b1; end // F11
                    8'h45: begin keys[11][1] <= 1'b1; fn[12] <= 1'b1; end // F12

                    // Soft keys
                    8'h46: keys[11][2] <= 1'b1; // PrtScr
                    8'h48: keys[11][4] <= 1'b1; // Pause

                    default: ; // Аналог when others => null
                endcase
            end
        end
    end
end

assign cpu_data = (!iorq_n && !rd_n && !cpu_addr[0]) ? {3'd0, row0 & row1 & row2 & row3 & row4 & row5 & row6 & row7} : 8'hZZ;

endmodule