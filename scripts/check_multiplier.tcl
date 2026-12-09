# Run from the repository root: quartus_sh -t scripts/check_multiplier.tcl
load_package flow
project_new multiplier_check -revision multiplier_check -overwrite
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE115F29C7
set_global_assignment -name TOP_LEVEL_ENTITY integer_multiplier
set_global_assignment -name VERILOG_FILE rtl/integer_multiplier.v
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY build/quartus_multiplier
set_global_assignment -name NUM_PARALLEL_PROCESSORS 2
execute_module -tool map
project_close
