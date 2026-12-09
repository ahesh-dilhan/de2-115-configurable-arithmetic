load_package flow
project_new individual_project -revision individual_project -overwrite
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE115F29C7
set_global_assignment -name TOP_LEVEL_ENTITY de2_115_top
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY build/board
set_global_assignment -name NUM_PARALLEL_PROCESSORS 2
set_global_assignment -name RESERVE_ALL_UNUSED_PINS "AS INPUT TRI-STATED"
set_global_assignment -name SDC_FILE constraints/de2_115.sdc
foreach source {integer_multiplier integer_divider matrix_multiplier_parallel button_press de2_115_top} {
    set_global_assignment -name VERILOG_FILE rtl/$source.v
}
source constraints/de2_115_pins.tcl
execute_flow -compile
project_close
# Quartus may exit successfully despite a timing-critical warning. Treat a
# negative fitted setup/hold margin as a failed board build for this project.
source scripts/assert_board_timing.tcl
