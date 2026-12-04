# ============================================================
# run.do - Bien dich + mo phong + hien waveform (Bai 7 - dong ho)
# Cach chay: trong ModelSim, File > Change Directory... chon
#            thu muc modelsim_Simulator, roi go:  do run.do
# ============================================================
transcript on
catch {quit -sim}

if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work

# Phan cung that
vlog -work work -timescale "1ns/1ps" switches.v
vlog -work work -timescale "1ns/1ps" hex_display.v
vlog -work work system_timer_0.v
# Testbench (CPU mo hinh + kich ban gat SW)
vlog -work work tb_Bai7.v

# +acc: giu lai tin hieu ben trong de xem waveform
vsim -t 1ps -voptargs="+acc" work.tb_Bai7

do wave.do
run -all
wave zoom full
