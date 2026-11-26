module gw_gao(
    \O_psram_ck[0] ,
    \O_psram_reset_n[0] ,
    \O_psram_cs_n[0] ,
    \psram_addr[21] ,
    \psram_addr[20] ,
    \psram_addr[19] ,
    \psram_addr[18] ,
    \psram_addr[17] ,
    \psram_addr[16] ,
    \psram_addr[15] ,
    \psram_addr[14] ,
    \psram_addr[13] ,
    \psram_addr[12] ,
    \psram_addr[11] ,
    \psram_addr[10] ,
    \psram_addr[9] ,
    \psram_addr[8] ,
    \psram_addr[7] ,
    \psram_addr[6] ,
    \psram_addr[5] ,
    \psram_addr[4] ,
    \psram_addr[3] ,
    \psram_addr[2] ,
    \psram_addr[1] ,
    \psram_addr[0] ,
    \psram_wdata[15] ,
    \psram_wdata[14] ,
    \psram_wdata[13] ,
    \psram_wdata[12] ,
    \psram_wdata[11] ,
    \psram_wdata[10] ,
    \psram_wdata[9] ,
    \psram_wdata[8] ,
    \psram_wdata[7] ,
    \psram_wdata[6] ,
    \psram_wdata[5] ,
    \psram_wdata[4] ,
    \psram_wdata[3] ,
    \psram_wdata[2] ,
    \psram_wdata[1] ,
    \psram_wdata[0] ,
    \psram_rdata[15] ,
    \psram_rdata[14] ,
    \psram_rdata[13] ,
    \psram_rdata[12] ,
    \psram_rdata[11] ,
    \psram_rdata[10] ,
    \psram_rdata[9] ,
    \psram_rdata[8] ,
    \psram_rdata[7] ,
    \psram_rdata[6] ,
    \psram_rdata[5] ,
    \psram_rdata[4] ,
    \psram_rdata[3] ,
    \psram_rdata[2] ,
    \psram_rdata[1] ,
    \psram_rdata[0] ,
    \IO_psram_dq[7] ,
    \IO_psram_dq[6] ,
    \IO_psram_dq[5] ,
    \IO_psram_dq[4] ,
    \IO_psram_dq[3] ,
    \IO_psram_dq[2] ,
    \IO_psram_dq[1] ,
    \IO_psram_dq[0] ,
    \IO_psram_rwds[0] ,
    \led[3] ,
    clk_70,
    tms_pad_i,
    tck_pad_i,
    tdi_pad_i,
    tdo_pad_o
);

input \O_psram_ck[0] ;
input \O_psram_reset_n[0] ;
input \O_psram_cs_n[0] ;
input \psram_addr[21] ;
input \psram_addr[20] ;
input \psram_addr[19] ;
input \psram_addr[18] ;
input \psram_addr[17] ;
input \psram_addr[16] ;
input \psram_addr[15] ;
input \psram_addr[14] ;
input \psram_addr[13] ;
input \psram_addr[12] ;
input \psram_addr[11] ;
input \psram_addr[10] ;
input \psram_addr[9] ;
input \psram_addr[8] ;
input \psram_addr[7] ;
input \psram_addr[6] ;
input \psram_addr[5] ;
input \psram_addr[4] ;
input \psram_addr[3] ;
input \psram_addr[2] ;
input \psram_addr[1] ;
input \psram_addr[0] ;
input \psram_wdata[15] ;
input \psram_wdata[14] ;
input \psram_wdata[13] ;
input \psram_wdata[12] ;
input \psram_wdata[11] ;
input \psram_wdata[10] ;
input \psram_wdata[9] ;
input \psram_wdata[8] ;
input \psram_wdata[7] ;
input \psram_wdata[6] ;
input \psram_wdata[5] ;
input \psram_wdata[4] ;
input \psram_wdata[3] ;
input \psram_wdata[2] ;
input \psram_wdata[1] ;
input \psram_wdata[0] ;
input \psram_rdata[15] ;
input \psram_rdata[14] ;
input \psram_rdata[13] ;
input \psram_rdata[12] ;
input \psram_rdata[11] ;
input \psram_rdata[10] ;
input \psram_rdata[9] ;
input \psram_rdata[8] ;
input \psram_rdata[7] ;
input \psram_rdata[6] ;
input \psram_rdata[5] ;
input \psram_rdata[4] ;
input \psram_rdata[3] ;
input \psram_rdata[2] ;
input \psram_rdata[1] ;
input \psram_rdata[0] ;
input \IO_psram_dq[7] ;
input \IO_psram_dq[6] ;
input \IO_psram_dq[5] ;
input \IO_psram_dq[4] ;
input \IO_psram_dq[3] ;
input \IO_psram_dq[2] ;
input \IO_psram_dq[1] ;
input \IO_psram_dq[0] ;
input \IO_psram_rwds[0] ;
input \led[3] ;
input clk_70;
input tms_pad_i;
input tck_pad_i;
input tdi_pad_i;
output tdo_pad_o;

wire \O_psram_ck[0] ;
wire \O_psram_reset_n[0] ;
wire \O_psram_cs_n[0] ;
wire \psram_addr[21] ;
wire \psram_addr[20] ;
wire \psram_addr[19] ;
wire \psram_addr[18] ;
wire \psram_addr[17] ;
wire \psram_addr[16] ;
wire \psram_addr[15] ;
wire \psram_addr[14] ;
wire \psram_addr[13] ;
wire \psram_addr[12] ;
wire \psram_addr[11] ;
wire \psram_addr[10] ;
wire \psram_addr[9] ;
wire \psram_addr[8] ;
wire \psram_addr[7] ;
wire \psram_addr[6] ;
wire \psram_addr[5] ;
wire \psram_addr[4] ;
wire \psram_addr[3] ;
wire \psram_addr[2] ;
wire \psram_addr[1] ;
wire \psram_addr[0] ;
wire \psram_wdata[15] ;
wire \psram_wdata[14] ;
wire \psram_wdata[13] ;
wire \psram_wdata[12] ;
wire \psram_wdata[11] ;
wire \psram_wdata[10] ;
wire \psram_wdata[9] ;
wire \psram_wdata[8] ;
wire \psram_wdata[7] ;
wire \psram_wdata[6] ;
wire \psram_wdata[5] ;
wire \psram_wdata[4] ;
wire \psram_wdata[3] ;
wire \psram_wdata[2] ;
wire \psram_wdata[1] ;
wire \psram_wdata[0] ;
wire \psram_rdata[15] ;
wire \psram_rdata[14] ;
wire \psram_rdata[13] ;
wire \psram_rdata[12] ;
wire \psram_rdata[11] ;
wire \psram_rdata[10] ;
wire \psram_rdata[9] ;
wire \psram_rdata[8] ;
wire \psram_rdata[7] ;
wire \psram_rdata[6] ;
wire \psram_rdata[5] ;
wire \psram_rdata[4] ;
wire \psram_rdata[3] ;
wire \psram_rdata[2] ;
wire \psram_rdata[1] ;
wire \psram_rdata[0] ;
wire \IO_psram_dq[7] ;
wire \IO_psram_dq[6] ;
wire \IO_psram_dq[5] ;
wire \IO_psram_dq[4] ;
wire \IO_psram_dq[3] ;
wire \IO_psram_dq[2] ;
wire \IO_psram_dq[1] ;
wire \IO_psram_dq[0] ;
wire \IO_psram_rwds[0] ;
wire \led[3] ;
wire clk_70;
wire tms_pad_i;
wire tck_pad_i;
wire tdi_pad_i;
wire tdo_pad_o;
wire tms_i_c;
wire tck_i_c;
wire tdi_i_c;
wire tdo_o_c;
wire [9:0] control0;
wire gao_jtag_tck;
wire gao_jtag_reset;
wire run_test_idle_er1;
wire run_test_idle_er2;
wire shift_dr_capture_dr;
wire update_dr;
wire pause_dr;
wire enable_er1;
wire enable_er2;
wire gao_jtag_tdi;
wire tdo_er1;

IBUF tms_ibuf (
    .I(tms_pad_i),
    .O(tms_i_c)
);

IBUF tck_ibuf (
    .I(tck_pad_i),
    .O(tck_i_c)
);

IBUF tdi_ibuf (
    .I(tdi_pad_i),
    .O(tdi_i_c)
);

OBUF tdo_obuf (
    .I(tdo_o_c),
    .O(tdo_pad_o)
);

GW_JTAG  u_gw_jtag(
    .tms_pad_i(tms_i_c),
    .tck_pad_i(tck_i_c),
    .tdi_pad_i(tdi_i_c),
    .tdo_pad_o(tdo_o_c),
    .tck_o(gao_jtag_tck),
    .test_logic_reset_o(gao_jtag_reset),
    .run_test_idle_er1_o(run_test_idle_er1),
    .run_test_idle_er2_o(run_test_idle_er2),
    .shift_dr_capture_dr_o(shift_dr_capture_dr),
    .update_dr_o(update_dr),
    .pause_dr_o(pause_dr),
    .enable_er1_o(enable_er1),
    .enable_er2_o(enable_er2),
    .tdi_o(gao_jtag_tdi),
    .tdo_er1_i(tdo_er1),
    .tdo_er2_i(1'b0)
);

gw_con_top  u_icon_top(
    .tck_i(gao_jtag_tck),
    .tdi_i(gao_jtag_tdi),
    .tdo_o(tdo_er1),
    .rst_i(gao_jtag_reset),
    .control0(control0[9:0]),
    .enable_i(enable_er1),
    .shift_dr_capture_dr_i(shift_dr_capture_dr),
    .update_dr_i(update_dr)
);

ao_top_0  u_la0_top(
    .control(control0[9:0]),
    .trig0_i(\led[3] ),
    .data_i({\O_psram_ck[0] ,\O_psram_reset_n[0] ,\O_psram_cs_n[0] ,\psram_addr[21] ,\psram_addr[20] ,\psram_addr[19] ,\psram_addr[18] ,\psram_addr[17] ,\psram_addr[16] ,\psram_addr[15] ,\psram_addr[14] ,\psram_addr[13] ,\psram_addr[12] ,\psram_addr[11] ,\psram_addr[10] ,\psram_addr[9] ,\psram_addr[8] ,\psram_addr[7] ,\psram_addr[6] ,\psram_addr[5] ,\psram_addr[4] ,\psram_addr[3] ,\psram_addr[2] ,\psram_addr[1] ,\psram_addr[0] ,\psram_wdata[15] ,\psram_wdata[14] ,\psram_wdata[13] ,\psram_wdata[12] ,\psram_wdata[11] ,\psram_wdata[10] ,\psram_wdata[9] ,\psram_wdata[8] ,\psram_wdata[7] ,\psram_wdata[6] ,\psram_wdata[5] ,\psram_wdata[4] ,\psram_wdata[3] ,\psram_wdata[2] ,\psram_wdata[1] ,\psram_wdata[0] ,\psram_rdata[15] ,\psram_rdata[14] ,\psram_rdata[13] ,\psram_rdata[12] ,\psram_rdata[11] ,\psram_rdata[10] ,\psram_rdata[9] ,\psram_rdata[8] ,\psram_rdata[7] ,\psram_rdata[6] ,\psram_rdata[5] ,\psram_rdata[4] ,\psram_rdata[3] ,\psram_rdata[2] ,\psram_rdata[1] ,\psram_rdata[0] ,\IO_psram_dq[7] ,\IO_psram_dq[6] ,\IO_psram_dq[5] ,\IO_psram_dq[4] ,\IO_psram_dq[3] ,\IO_psram_dq[2] ,\IO_psram_dq[1] ,\IO_psram_dq[0] ,\IO_psram_rwds[0] }),
    .clk_i(clk_70)
);

endmodule
