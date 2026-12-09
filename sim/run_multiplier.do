onerror {quit -code 1 -force}
onbreak {quit -code 1 -force}
vlib work
vlog ../rtl/integer_multiplier.v tb_integer_multiplier.v
vsim work.tb_integer_multiplier
run -all
quit -code 0 -force
