create_clock -name CLOCK_50 -period 20.000 [get_ports {CLOCK_50}]
derive_clock_uncertainty
# External switches/buttons are asynchronous, manually operated controls.
# Synchronizers remain timed internally; only their first capture is excluded.
set_false_path -from [get_ports {SW[*] KEY[*]}]
# LEDs and displays have no externally clocked sampling requirement.
set_false_path -to [get_ports {LEDR[*] LEDG[*] HEX0[*] HEX1[*] HEX2[*] HEX3[*] HEX4[*] HEX5[*] HEX6[*] HEX7[*]}]
