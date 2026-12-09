#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/sim
iverilog_bin="${IVERILOG:-iverilog}"
vvp_bin="${VVP:-vvp}"
if ! command -v "$iverilog_bin" >/dev/null 2>&1 && [[ -x /tmp/fpga-iverilog/usr/bin/iverilog ]]; then
    iverilog_bin=/tmp/fpga-iverilog/usr/bin/iverilog
    vvp_bin=/tmp/fpga-iverilog/usr/bin/vvp
    IVL_DIR=/tmp/fpga-iverilog/usr/lib/x86_64-linux-gnu/ivl
fi
ivl_args=()
vvp_args=()
if [[ -n "${IVL_DIR:-}" ]]; then
    ivl_args=(-B "$IVL_DIR")
    vvp_args=(-M "$IVL_DIR")
fi
for unit in integer_multiplier integer_divider; do
    "$iverilog_bin" "${ivl_args[@]}" -g2012 -Wall -s "tb_$unit" \
        -o "build/sim/$unit.vvp" "rtl/$unit.v" "sim/tb_$unit.v"
    "$vvp_bin" "${vvp_args[@]}" "build/sim/$unit.vvp"
done
"$iverilog_bin" "${ivl_args[@]}" -g2012 -Wall -s tb_integer_multiplier \
    -Ptb_integer_multiplier.STEP=2 -o build/sim/multiplier_radix4.vvp \
    rtl/integer_multiplier.v sim/tb_integer_multiplier.v
"$vvp_bin" "${vvp_args[@]}" build/sim/multiplier_radix4.vvp
"$iverilog_bin" "${ivl_args[@]}" -g2012 -Wall -DNONRESTORING -s tb_integer_divider \
    -o build/sim/divider_nonrestoring.vvp rtl/integer_divider_nonrestoring.v \
    sim/tb_integer_divider.v
"$vvp_bin" "${vvp_args[@]}" build/sim/divider_nonrestoring.vvp
"$iverilog_bin" "${ivl_args[@]}" -g2012 -Wall -s tb_matrix_multiplier \
    -o build/sim/matrix_multiplier.vvp rtl/integer_multiplier.v \
    rtl/matrix_multiplier.v sim/tb_matrix_multiplier.v
"$vvp_bin" "${vvp_args[@]}" build/sim/matrix_multiplier.vvp
"$iverilog_bin" "${ivl_args[@]}" -g2012 -Wall -DPARALLEL_MATRIX -s tb_matrix_multiplier \
    -o build/sim/matrix_parallel.vvp rtl/integer_multiplier.v \
    rtl/matrix_multiplier_parallel.v sim/tb_matrix_multiplier.v
"$vvp_bin" "${vvp_args[@]}" build/sim/matrix_parallel.vvp
"$iverilog_bin" "${ivl_args[@]}" -g2012 -Wall -s tb_de2_115_top \
    -o build/sim/board.vvp rtl/integer_multiplier.v rtl/integer_divider.v \
    rtl/matrix_multiplier_parallel.v rtl/button_press.v rtl/de2_115_top.v \
    sim/tb_de2_115_top.v
"$vvp_bin" "${vvp_args[@]}" build/sim/board.vvp
