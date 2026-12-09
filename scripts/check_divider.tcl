load_package flow
project_new divider_check -revision divider_check -overwrite
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE115F29C7
set_global_assignment -name TOP_LEVEL_ENTITY integer_divider
set_global_assignment -name VERILOG_FILE rtl/integer_divider.v
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY build/quartus_divider
set_global_assignment -name NUM_PARALLEL_PROCESSORS 2
execute_module -tool map
project_close
