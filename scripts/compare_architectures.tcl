load_package flow
foreach {name top step} {
    multiplier_radix2 integer_multiplier 1
    multiplier_radix4 integer_multiplier 2
    divider_restoring integer_divider 0
    divider_nonrestoring integer_divider_nonrestoring 0
    matrix_serial matrix_multiplier 0
    matrix_parallel matrix_multiplier_parallel 0
} {
    project_new $name -revision $name -overwrite
    set_global_assignment -name FAMILY "Cyclone IV E"
    set_global_assignment -name DEVICE EP4CE115F29C7
    set_global_assignment -name TOP_LEVEL_ENTITY $top
    set_global_assignment -name NUM_PARALLEL_PROCESSORS 2
    set_global_assignment -name PROJECT_OUTPUT_DIRECTORY build/comparison/$name
    set_global_assignment -name VERILOG_FILE rtl/integer_multiplier.v
    if {$top ne "integer_multiplier"} {
        set_global_assignment -name VERILOG_FILE rtl/$top.v
    } else {
        set_parameter -name BITS_PER_CYCLE $step
    }
    execute_module -tool map
    project_close
}
