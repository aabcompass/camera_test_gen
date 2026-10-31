# Source in an OPEN camera_test_gen Vivado 2023.1 project.
# Do not use import_files: point at working-tree sources.
set root [file normalize [file join [file dirname [info script]] ..]]
foreach f [glob -nocomplain [file join $root rtl *.sv]] {add_files -norecurse $f}
foreach f [glob -nocomplain [file join $root rtl *.v]] {add_files -norecurse $f}
foreach f [glob -nocomplain [file join $root sim *.sv]] {add_files -fileset sim_1 -norecurse $f}
add_files -fileset constrs_1 -norecurse [file join $root constraints clock.xdc]
set_property top camera_test_gen_bd [get_filesets sources_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "camera_test_gen V1 sources added to current project (no copies)"
