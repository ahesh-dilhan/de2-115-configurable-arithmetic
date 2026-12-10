#!/usr/bin/env bash
# Preliminary vectorless FPGA power estimate, not a physical measurement.
# Run after scripts/build_board.tcl has successfully fitted the design.
set -euo pipefail
cd "$(dirname "$0")/.."
quartus_pow individual_project -c individual_project \
    --no_input_file \
    --use_vectorless_estimation=on \
    '--default_input_io_toggle_rate=12.5%' \
    --write_settings_files=off
