//Входной кварц 27 МГц
create_clock -name sys_clk -period 37.037 -waveform {0 18.518} [get_ports {sys_clk}]

//Выходы rPLL_1 (70.2 МГц)
create_clock -name clk_70 -period 14.244 -waveform {0 7.122} [get_nets {clk_70}]
create_clock -name clk_70_p -period 14.244 -waveform {0 7.122} [get_nets {clk_70_p}]

//12
create_clock -name clk_12 -period 83.333 -waveform {0 41.166} [get_nets {clk_12}]

//83
//create_clock -name clk_83 -period 12.048 -waveform {0 6.024} [get_nets {clk_83}]
//create_clock -name clk_83 -period 14.285 -waveform {0 7.142} [get_nets {clk_83}]

//Выходы делителя 3.51 МГц для Z80
//create_clock -name z80_clk -period 284.900 -waveform {0 142.450} [get_nets {z80_clk}]

//Разделяем тактовые группы
//set_clock_groups -asynchronous -group [get_clocks {z80_clk}] -group [get_clocks {clk_14}] -group [get_clocks {clk_166 clk_83}]
set_clock_groups -asynchronous -group [get_clocks {clk_70 clk_70_p}] -group [get_clocks {clk_12}] 

//set_clock_groups -asynchronous -group [get_clocks {sys_clk}] -group [get_clocks {z_pll/rpll_inst/CLKOUT.default_gen_clk z_pll/rpll_inst/CLKOUTD.default_gen_clk u_cpu_clkdiv/CLKOUT.default_gen_clk}] -group [get_clocks {r_pll/rpll_inst/CLKOUT.default_gen_clk psram/u_psram_top/clkdiv/CLKOUT.default_gen_clk}]