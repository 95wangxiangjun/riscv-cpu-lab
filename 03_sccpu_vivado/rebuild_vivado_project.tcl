# Rebuild Vivado project with relative source paths
# Usage in Vivado Tcl Console:
#   cd {<path_to>/03_sccpu_vivado}
#   source rebuild_vivado_project.tcl

set script_dir [file dirname [file normalize [info script]]]
set proj_dir [file join $script_dir vivado_project_rebuild project_1sccpu_fpga_30instr]
file mkdir $proj_dir
create_project project_1sccpu_fpga_30instr $proj_dir -part xc7a100tcsg324-1 -force

add_files -fileset sources_1 [list \
    [file join $script_dir source ctrl_encode_def.v] \
    [file join $script_dir source alu.v] \
    [file join $script_dir source ctrl.v] \
    [file join $script_dir source EXT.v] \
    [file join $script_dir source NPC.v] \
    [file join $script_dir source PC.v] \
    [file join $script_dir source RF.v] \
    [file join $script_dir source SCCPU.v] \
    [file join $script_dir source imem.v] \
    [file join $script_dir source FPGATop clk_div.v] \
    [file join $script_dir source FPGATop dm.v] \
    [file join $script_dir source FPGATop MIO_BUS.v] \
    [file join $script_dir source FPGATop Multi_CH32.v] \
    [file join $script_dir source FPGATop RVSCCPU_Top.v] \
    [file join $script_dir source FPGATop seg7x16.v] \
]
add_files -fileset constrs_1 [file join $script_dir source constraints Nexys4DDR_CPU.xdc]
set_property top RVSCCPUSOC_Top [current_fileset]

# ---- Add Verilog include directories ----
set script_dir [file normalize [file dirname [info script]]]
set_property include_dirs [list  [file join $script_dir source]  [file join $script_dir source FPGATop]  ] [current_fileset]
# ----------------------------------------

update_compile_order -fileset sources_1
puts "Project rebuilt successfully. Top = RVSCCPUSOC_Top"
puts "Next: Run Synthesis -> Run Implementation -> Generate Bitstream."
