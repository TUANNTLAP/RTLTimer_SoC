# ============================================================
# wave.do - Danh sach tin hieu waveform (Bai 7 - dong ho)
# ============================================================
onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {CLOCK / RESET}
add wave -noupdate -label clk                /tb_Bai7/clk
add wave -noupdate -label {reset_n (KEY0)}   /tb_Bai7/reset_n

add wave -noupdate -divider {CONG TAC SW}
add wave -noupdate -label {SW[9:0]} -radix binary   /tb_Bai7/SW
add wave -noupdate -label {SW9 stop}                {/tb_Bai7/SW[9]}
add wave -noupdate -label {SW8 gio}                 {/tb_Bai7/SW[8]}
add wave -noupdate -label {SW7 phut}                {/tb_Bai7/SW[7]}
add wave -noupdate -label {SW6 giay}                {/tb_Bai7/SW[6]}
add wave -noupdate -label {SW[5:0] gia tri} -radix unsigned {/tb_Bai7/SW[5:0]}

add wave -noupdate -divider {SWITCHES (Avalon)}
add wave -noupdate -label chipselect_n             /tb_Bai7/sw_cs_n
add wave -noupdate -label read_n                   /tb_Bai7/sw_rd_n
add wave -noupdate -label sw_sync -radix binary    /tb_Bai7/U_SW/sw_sync
add wave -noupdate -label readdata -radix hexadecimal /tb_Bai7/sw_rdata

add wave -noupdate -divider {TIMER (Avalon)}
add wave -noupdate -label chipselect               /tb_Bai7/t_cs
add wave -noupdate -label write_n                  /tb_Bai7/t_write_n
add wave -noupdate -label {address (0=status 1=control 2=periodl 3=periodh)} -radix unsigned /tb_Bai7/t_addr
add wave -noupdate -label writedata -radix hexadecimal /tb_Bai7/t_wdata
add wave -noupdate -label readdata  -radix hexadecimal /tb_Bai7/t_rdata

add wave -noupdate -divider {TIMER (ben trong)}
add wave -noupdate -label {control [STOP START CONT ITO]} -radix binary /tb_Bai7/U_TIMER/control_register
add wave -noupdate -label periodh -radix unsigned  /tb_Bai7/U_TIMER/period_h_register
add wave -noupdate -label periodl -radix unsigned  /tb_Bai7/U_TIMER/period_l_register
add wave -noupdate -label {bo dem} -radix unsigned /tb_Bai7/U_TIMER/internal_counter
add wave -noupdate -label {bo dem (dang song)} -format Analog-Step -height 70 -min 0 -max 100 -radix unsigned /tb_Bai7/U_TIMER/internal_counter
add wave -noupdate -label {RUN}                    /tb_Bai7/U_TIMER/counter_is_running
add wave -noupdate -label {TO}                     /tb_Bai7/U_TIMER/timeout_occurred
add wave -noupdate -label {IRQ}  -color Red        /tb_Bai7/t_irq

add wave -noupdate -divider {CPU MO HINH (source.c)}
add wave -noupdate -label g_tick_count -radix unsigned /tb_Bai7/tick_count
add wave -noupdate -label g_setting                    /tb_Bai7/setting
add wave -noupdate -label gio  -radix unsigned         /tb_Bai7/hh
add wave -noupdate -label phut -radix unsigned         /tb_Bai7/mm
add wave -noupdate -label giay -radix unsigned         /tb_Bai7/ss

add wave -noupdate -divider {HEX_DISPLAY (Avalon)}
add wave -noupdate -label chipselect_n             /tb_Bai7/hex_cs_n
add wave -noupdate -label write_n                  /tb_Bai7/hex_wr_n
add wave -noupdate -label {writedata (BCD)} -radix hexadecimal /tb_Bai7/hex_wdata
add wave -noupdate -label {digits (BCD)}    -radix hexadecimal /tb_Bai7/U_HEX/digits

add wave -noupdate -divider {LED 7 DOAN}
add wave -noupdate -label HEX5 -radix hexadecimal /tb_Bai7/HEX5
add wave -noupdate -label HEX4 -radix hexadecimal /tb_Bai7/HEX4
add wave -noupdate -label HEX3 -radix hexadecimal /tb_Bai7/HEX3
add wave -noupdate -label HEX2 -radix hexadecimal /tb_Bai7/HEX2
add wave -noupdate -label HEX1 -radix hexadecimal /tb_Bai7/HEX1
add wave -noupdate -label HEX0 -radix hexadecimal /tb_Bai7/HEX0

add wave -noupdate -divider {DONG HO DANG HIEN THI}
add wave -noupdate -label {GIO  (HEX5 HEX4)} -radix unsigned -color Yellow /tb_Bai7/disp_hh
add wave -noupdate -label {PHUT (HEX3 HEX2)} -radix unsigned -color Yellow /tb_Bai7/disp_mm
add wave -noupdate -label {GIAY (HEX1 HEX0)} -radix unsigned -color Yellow /tb_Bai7/disp_ss

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 260
configure wave -valuecolwidth 90
configure wave -signalnamewidth 1
configure wave -timelineunits us
update
