load_package flow
project_new matrix_check -revision matrix_check -overwrite
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE115F29C7
set_global_assignment -name TOP_LEVEL_ENTITY matrix_multiplier
set_global_assignment -name VERILOG_FILE rtl/integer_multiplier.v
set_global_assignment -name VERILOG_FILE rtl/matrix_multiplier.v
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY build/quartus_matrix
set_global_assignment -name NUM_PARALLEL_PROCESSORS 2
execute_module -tool map
project_close
