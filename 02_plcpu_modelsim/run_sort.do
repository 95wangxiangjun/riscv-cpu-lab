transcript on
if {[file exists work]} {vdel -lib work -all}
vlib work
vmap work work
vlog ctrl_encode_def.v RF.v PC.v EXT.v NPC.v alu.v dm.v im.v pl_reg.v ctrl.v PLCPU.v plcomp.v tb/pl_final_tb.v
vsim -voptargs=+acc work.pl_final_tb +IMEM=testcode/riscv_sidascsorting_sim.dat +CYCLES=8000
onfinish stop
view wave
log -r /*
add wave -r /*
run -all
