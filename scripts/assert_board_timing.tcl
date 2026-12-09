# Can run independently: tclsh scripts/assert_board_timing.tcl [report-path]
set report_path build/board/individual_project.sta.rpt
if {[info exists argv] && [llength $argv] > 0} {
    set report_path [lindex $argv 0]
}
set report_file [open $report_path r]
set timing_report [read $report_file]
close $report_file
if {![regexp {;\s*Worst-case Slack\s*;\s*(-?[0-9.]+)\s*;\s*(-?[0-9.]+)} $timing_report match setup_slack hold_slack]} {
    error "Cannot find fitted setup/hold summary; board timing is unverified"
}
if {$setup_slack < 0 || $hold_slack < 0 || [string match {*Timing requirements not met*} $timing_report]} {
    error "Board timing failed: setup slack $setup_slack ns, hold slack $hold_slack ns"
}
foreach category {"Unconstrained Clocks" "Unconstrained Input Ports" "Unconstrained Output Ports"} {
    set pattern [format {;\s*%s\s*;\s*([0-9]+)} $category]
    if {![regexp $pattern $timing_report match count] || $count != 0} {
        error "Board has missing timing constraints: $category"
    }
}
puts "BOARD TIMING PASSED: setup $setup_slack ns, hold $hold_slack ns"
