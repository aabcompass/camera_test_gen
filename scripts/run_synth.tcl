# Standalone post-synthesis timing smoke. Final timing requires Aragatz BD route.
set root [file normalize [file join [file dirname [info script]] ..]]
set out [file join $root build synth]
file mkdir $out
create_project -force ctg_synth $out -part xc7z035ffg676-2
set_property target_language Verilog [current_project]
foreach f [glob -nocomplain [file join $root rtl *.sv]] {add_files -norecurse $f}
foreach f [glob -nocomplain [file join $root rtl *.v]] {add_files -norecurse $f}
set_property top camera_test_gen_bd [get_filesets sources_1]
add_files -fileset constrs_1 -norecurse [file join $root constraints clock.xdc]
update_compile_order -fileset sources_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property STATUS [get_runs synth_1]] ne "synth_design Complete!"} {
    puts "Synthesis status: [get_property STATUS [get_runs synth_1]]"
    if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "Synthesis failed"}
}
open_run synth_1
if {[llength [get_clocks -quiet]] == 0} {error "No timing clocks defined"}
file mkdir [file join $root build reports]
report_timing_summary -file [file join $root build reports timing_summary.rpt]
report_utilization -file [file join $root build reports utilization.rpt]
report_timing -delay_type max -max_paths 20 -file [file join $root build reports worst_setup_paths.rpt]
puts "SYNTHESIS REPORTS: $root/build/reports"
close_project
