# Vivado 2023.1 batch simulation from portable sources, no existing XPR needed.
set root [file normalize [file join [file dirname [info script]] ..]]
if {[llength $argv] != 1} { error "Usage: run_sim.tcl <tb_top>" }
set tb [lindex $argv 0]
set tb_file [file join $root sim ${tb}.sv]
if {![file exists $tb_file]} { error "Testbench not found: $tb_file" }
set out [file join $root build sim_$tb]
file mkdir $out
create_project -force ctg_sim $out -part xc7z035ffg676-2
set_property target_language Verilog [current_project]
foreach f [glob -nocomplain [file join $root rtl *.sv]] {add_files -norecurse $f}
foreach f [glob -nocomplain [file join $root rtl *.v]] {add_files -norecurse $f}
add_files -fileset sim_1 -norecurse $tb_file
set_property top $tb [get_filesets sim_1]
set_property xsim.simulate.runtime all [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
launch_simulation -simset sim_1 -mode behavioral
close_sim -force
close_project
