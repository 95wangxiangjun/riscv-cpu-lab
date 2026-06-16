transcript on
if {[file exists work]} {vdel -lib work -all}
vlib work
vmap work work
vlog ctrl_encode_def.v alu.v ctrl.v dm.v EXT.v im.v NPC.v PC.v RF.v sccomp.v SCCPU.v tb/sc_final_tb.v
vsim -voptargs=+acc work.sc_final_tb +IMEM=testcode/riscv_sidascsorting_sim.dat +CYCLES=5000
onfinish stop
view wave
log -r /*
add wave -r /*
run -all
