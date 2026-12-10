# Verification evidence

- `architecture_comparison.json`: same-target standalone synthesis estimates for six architectures.
- `verification_summary.json`: integrated fitted resources/timing, source hashes, programming-image hash and current hardware status.
- `board_fit.summary`: final Quartus fitter summary.
- `simulation.log`: latest actual run of all seven self-checking simulation suites.
- `board_programming.json`: successful physical FPGA configuration, JTAG ID and programmer checksum. Its pending-test flag is a historical snapshot from programming time.
- `board_functional_tests.json`: 17 user-confirmed representative hardware examples, including all integer widths, all matrix sizes, error and boundary cases, and all nine mixed-matrix outputs.

Matrix identity/all-ones checks sampled selected addresses; the mixed 3x3 test
checked all nine outputs. The matrix cycle counts 162/450/882 were read on the
board. No physical scope/frequency measurement or exhaustive hardware verification
is claimed. Microsecond latencies are calculated from cycles and the 50 MHz clock.

Full generated Quartus databases and .sof binaries are excluded from Git. Rebuild
with `quartus_sh -t scripts/build_board.tcl`. The software recording is in
`recordings/`; actual board photos/video still need to be captured separately.
Document exports and the report explain the evidence categories and limitations.

PPA evidence: `ppa_summary.json`, `power_estimate.summary` and `power_estimate.rpt`. Power is a Low-confidence vectorless FPGA thermal estimate, not a physical board measurement. The analysis has no VCD/SAF workload input and no board thermal model.
