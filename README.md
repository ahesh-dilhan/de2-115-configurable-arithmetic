# Configurable arithmetic on the DE2-115

This project implements unsigned integer multiplication, unsigned division, and
square matrix multiplication in Verilog, without arithmetic IP or vendor library
instances. The board is the Terasic DE2-115, Cyclone IV E EP4CE115F29C7.
Board bring-up was skipped because the board is already known to work.

## Final individual project report

**Dilhan W.A. — 230145E | University of Moratuwa | 11 December 2026**

- [Final report — PDF](deliverables/Dilhan_WA_230145E_Report_Times_New_Roman.pdf)
- [Editable report — Word](deliverables/Dilhan_WA_230145E_Report_Times_New_Roman.docx)
- [Eight editable circuit diagrams — draw.io](deliverables/Arithmetic_Circuits_Times_New_Roman.drawio)
- [Complete report and evidence package — ZIP](deliverables/Dilhan_WA_230145E_Report_Package_Times_New_Roman.zip)
- [Report contents, validation and checksums](docs/report/README.md)

The final report has 42 portrait pages, Times New Roman text, the UoM title-page
logo in its original proportions, circuit diagrams, all 21 actual GTKWave captures,
and the 17 representative board-test records. The archive preserves the source,
VCD traces, original screenshots, raw tool reports and programming image.

## Specification and choices

- Integer operand widths: 8, 16, 32, 64, 128 bits, selected at runtime by mode 0..4.
  Bits above the selected width are ignored. Modes 5..7 are errors.
- Multiplication returns the complete 2N-bit result, zero-extended to 256 bits.
- Division returns quotient and remainder, each zero-extended to 128 bits.
  Division by zero returns zero outputs and asserts `error` and `divide_by_zero`.
- Matrix dimensions: 3x3, 5x5, 7x7, selected at runtime by matrix mode 0, 1, 2.
  Matrix mode 3 is an error.
- Matrix elements: **16-bit unsigned**, selected as a practical balance between
  numerical range and the cost of seven parallel multiply-accumulate lanes.
  This is a project design decision, not a width specified by the assignment.
- Matrix results/accumulators: **35 bits**, because each 16x16 product needs
  32 bits, and summing at most seven products requires three extra bits.
  The maximum is 7 x 65535 x 65535 = 30,063,853,575, below 2^35.
  No truncation or saturation is required. Both matrix cores also support
  compile-time element widths 8,32,64,128, with correspondingly wider results;
  the provided board interface and matrix testbench use 16 bits.
- Integer multiplier parameter `BITS_PER_CYCLE` supports 1 or 2 only.
- All arithmetic is unsigned. Signed support is not implemented.
- Data multiplication, division and modulo operators appear only in testbench
  reference calculations. Constant multiplication in generate-loop bit indexing
  is resolved at elaboration and does not implement an arithmetic multiplier.
  Adders, subtractors, shifts, comparisons, registers and control logic are written
  directly in Verilog. Synthesis reports confirm zero embedded multipliers.

## Files and architecture

| File | Purpose |
|---|---|
| `rtl/integer_multiplier.v` | Radix-2 shift-and-add or radix-4 carry-save multiplication |
| `rtl/integer_divider.v` | Restoring division with shifted trial remainder and conditional subtraction |
| `rtl/integer_divider_nonrestoring.v` | Non-restoring division with signed partial remainder and final correction |
| `rtl/matrix_multiplier.v` | Sequential matrix engine sharing one radix-2 multiplier |
| `rtl/matrix_multiplier_parallel.v` | Seven column lanes computing one row concurrently |
| `rtl/de2_115_top.v` | Switch/button/display interface; radix-4 multiplier, restoring divider, parallel matrix engine |
| `rtl/button_press.v` | Input synchronization and 10 ms button debounce at 50 MHz |
| `sim/` | Self-checking core and board-interface testbenches |
| `constraints/` | DE2-115 pin assignments and 50 MHz clock constraint |
| `scripts/` | Simulation, synthesis comparison, and complete board build |

The matrix engines calculate C[i,j] = sum over k of A[i,k]B[k,j]. Both matrices
are packed in row-major order at addresses 0..N*N-1. The sequential engine
finishes one output element at a time. The parallel engine accumulates all
active columns of a row together using seven multipliers. The 3x3 and 5x5 modes
use three and five results per row; inactive lanes do not write outputs.
The fixed seven-lane hardware remains present in every runtime mode.

## Run verification

From this directory:

```sh
bash scripts/run_tests.sh
quartus_sh -t scripts/compare_architectures.tcl
quartus_sh -t scripts/build_board.tcl
```

The test runner uses Icarus Verilog (`iverilog`, `vvp`) from PATH. On this laptop
it also detects the temporary local copy at `/tmp/fpga-iverilog`; that copy is
not a system installation and may disappear after a reboot. `IVERILOG`, `VVP`
and `IVL_DIR` can override the executables and support directory.
Questa is installed but could not check out a license; Icarus successfully ran
all the tests instead. The older `sim/run_multiplier.do` is a Questa alternative.

Simulation completed successfully for:

- 229 multiplier cases for radix-2 and the same 229 for radix-4, with reset abort,
  all widths, maxima, masking, random values, exact cycle counts, input capture,
  ignored busy starts, result holding, and invalid modes.
- 844 divider cases per architecture, including zero divisor, maxima, identity,
  small divisors, random inputs, exact cycle counts, ignored busy starts, error
  modes, output holding, and reset abort.
- 415 output checks per matrix architecture (15 complete matrices), including
  zeros, identity, all-maximum elements, patterns and random data at all sizes.
  Also checks cycle counts, write protection while busy, bounds, errors, and reset.
- Board integration: debounced loading, multiplication, division, divide by zero,
  hexadecimal display, result paging, 3x3 matrix loading/readout, cycle counter,
  and reset. The testbench reduces debounce time only in simulation.

Saved simulation output: `build/test_results.log`.

## Architecture comparison

Measured by Quartus Prime Lite 21.1 Analysis & Synthesis targeting EP4CE115F29C7.
These are synthesis estimates, not individual placed-and-routed measurements.
Results include each standalone core's storage/control and use the default
128-bit integer datapaths or 16-bit matrix elements. All six designs used the
same target and synthesis settings. Selecting a narrower runtime width reduces
cycles, not the physical size of the integer datapath.

| Architecture | Logic elements | Registers | Embedded 9-bit multipliers | Processing cycles |
|---|---:|---:|---:|---|
| Multiplier, radix-2 | 1,448 | 907 | 0 | W |
| Multiplier, radix-4 carry-save | 2,350 | 1,549 | 0 | W/2 + 2 |
| Divider, restoring | 1,463 | 779 | 0 | W |
| Divider, non-restoring | 1,394 | 781 | 0 | W |
| Matrix, shared multiplier | 6,000 | 3,485 | 0 | N^3 x (16+2) |
| Matrix, seven column lanes | 14,506 | 4,165 | 0 | N^2 x (16+2) |

Reports: `build/comparison/<architecture>/<architecture>.map.rpt`.

Choices for the board demonstration:

- **Radix-4 carry-save multiplication**: processes two multiplier bits per
  iteration, with two additional cycles to combine the carry-save representation.
  The extra logic forms/selects 0A, A, 2A, 3A; 3A is registered at acceptance.
  Each iteration compresses the accumulator, saved carry and selected operand
  using XOR/majority logic, avoiding a long carry propagation chain. Completion
  adds the lower and upper 128-bit halves on separate clocks. The latency is
  W/2+2: 6,10,18,34,66 cycles for the five widths. The additional storage is a
  trade-off for fewer cycles and a shorter critical path. Final synthesis uses
  approximately 62.3% more logic than the radix-2 baseline, with 642 more registers.
- **Restoring division**: straightforward unsigned control and remainder
  interpretation. Non-restoring saved 69 logic elements in this implementation
  at the same cycle count, with two more registers. Both alternatives are kept
  for the report; this small area saving alone does not establish better timing.
- **Parallel matrix multiplication**: approximately 2.42 times the synthesis
  logic for N times fewer computation cycles, prioritizing the assignment's
  matrix-performance objective.

| Matrix size | Shared engine cycles | Parallel engine cycles | Cycle reduction |
|---|---:|---:|---:|
| 3x3 | 486 | 162 | 3x |
| 5x5 | 2,250 | 450 | 5x |
| 7x7 | 6,174 | 882 | 7x |

Cycles count from the accepting start edge to completion and exclude loading and
reading operands/results. Each matrix multiply-accumulate has 16 multiplier
processing cycles and two launch/completion control cycles. Neither engine
accepts a new matrix while busy. Single-engine throughput is therefore bounded
by operation latency plus the idle acceptance interval, with additional host I/O
cost in a complete demonstration. Latency in seconds is cycles / clock frequency.
Only quote 50 MHz execution times after the fitted design meets that clock.

## Final fitted board results

The selected integrated board design completed placement, routing, assembly and
TimeQuest timing analysis successfully on 2026-12-09. The final constraints use
the correct default I/O bank voltages. All setup and hold checks pass at the
actual 50 MHz clock; no unconstrained clocks/input/output ports were reported.

| Measurement | Final tool result |
|---|---:|
| Logic elements | 18,083 / 114,480 (16%) |
| Registers | 7,165 |
| Embedded multipliers | 0 |
| PLLs | 0 |
| Worst setup slack | +5.206 ns |
| Worst hold slack | +0.180 ns |
| Slow 85 C timing-model Fmax | 67.59 MHz |
| Configured clock | 50 MHz |

Fmax is a static timing estimate, not a frequency measured on hardware. The
oscillator remains at 50 MHz; the design does not run at the estimated Fmax.
Final reports are `build/board/individual_project.fit.summary` and
`build/board/individual_project.sta.rpt`. The build fails its timing gate if a
future revision has negative setup/hold slack or missing port/clock constraints.
The remaining compilation warnings concern deliberately unused LED outputs,
constant generate-index sizing, default output drive strength/slew settings,
the Lite edition's unavailable LogicLock feature, and the standard clock-input
electrical notice. The final TimeQuest run reported zero warnings and zero errors.

At the validated 50 MHz clock, the selected cores' calculated computation times
(excluding manual loading/readout and board ready-indicator capture) are:

| Integer width | Carry-save radix-4 multiplication | Restoring division |
|---|---:|---:|
| 8 | 6 cycles / 0.12 us | 8 cycles / 0.16 us |
| 16 | 10 cycles / 0.20 us | 16 cycles / 0.32 us |
| 32 | 18 cycles / 0.36 us | 32 cycles / 0.64 us |
| 64 | 34 cycles / 0.68 us | 64 cycles / 1.28 us |
| 128 | 66 cycles / 1.32 us | 128 cycles / 2.56 us |

Parallel matrix times are 162 cycles / 3.24 us (3x3), 450 cycles / 9.00 us (5x5),
and 882 cycles / 17.64 us (7x7). These times derive from verified cycle counts
and the constrained clock; they are not stopwatch or on-board measurements.

## Core protocol

All cores have active-high synchronous reset and capture `start` only while idle.
Pulse `start` for one clock. Starts during busy are ignored; a held-high start
will be accepted again once the core becomes idle. `done` pulses for one clock.
Outputs remain valid until the next completion or reset. Error flags are held
until the next accepted start or reset. Invalid requests complete on acceptance.
Reset aborts a current operation.

Write every active A and B matrix element before starting. Matrix writes are
accepted only while idle, with no concurrent start. Addresses 49..63 are ignored
on writes and read as zero. Read results only after `done`: the engines write
outputs as computation progresses, so the result array is not an atomic snapshot.
Only addresses 0..N*N-1 belong to the current output; the unused tail can contain
results from a previous larger operation. Reset clears matrix storage.

## Board build and programming

The full build creates `build/board/individual_project.sof`. Open the generated
`individual_project.qpf` in Quartus, open Programmer, choose USB-Blaster, use
JTAG mode, select this `.sof`, tick Program/Configure and click Start. Keep the
board RUN/PROG switch in RUN for this JTAG workflow. This loads volatile FPGA
configuration; no flash programming is required.

Pin definitions follow the DE2-115 manual, Tables 4-1..4-5:
https://manuals.plus/m/952f5f84dc2bfd990b1d528a6b4cf23ff1f6fd6288cee556c64d8ea2e076c37e
The constraints assume the manual's defaults: **JP6=3.3 V, JP7=2.5 V**. HEX3[2..6],
HEX4..HEX6 and HEX7[0..5] follow JP6. HEX0..HEX2 and HEX3[0..1] follow JP7.
CLOCK_50 and HEX7[6] use fixed 3.3 V banks. Match the
constraints to the board's actual jumper voltages before programming; do not
copy 3.3 V settings for every GPIO from unrelated projects.

### Buttons and status

- KEY0: reset; clears operands, matrix storage, results and loading addresses.
- KEY1: load the selected operand byte or one matrix element.
- KEY2: start the selected operation; ignored while any core is busy.
- KEY3: arithmetic result page advance, or reset both matrix loading pointers.
- LEDG0: busy; LEDG1: sticky result ready; LEDG2: error; LEDG3: divide by zero;
  LEDG4: matrix view selected. Ready/error clear on the next operation or reset.
- LEDR2..0: arithmetic page number. LEDR8..3: next matrix load address for the
  selected bank. LEDR17..16: matrix-view and bank selections.
- HEX7..HEX0 show eight hexadecimal digits, most significant digit on HEX7.

Set switches, leave them stable, then press a button for at least 10 ms.
Press and release once per action. Do not change operation switches while busy.
Busy pulses are much too short to reliably see by eye; use the sticky ready LED
and output display to confirm completion.

### Arithmetic controls (SW17 = 0)

| Switches | Meaning |
|---|---|
| SW16 | Operand bank: 0=A/dividend, 1=B/divisor |
| SW15..13 | Width mode: 000=8, 001=16, 010=32, 011=64, 100=128 |
| SW12 | Operation: 0=multiply, 1=divide |
| SW11..8 | Byte index 0..15 for operand loading, least significant byte first |
| SW7..0 | Byte value written by KEY1 |

After reset, unused bytes are zero. Load the bytes needed for each operand,
select width and operation, then press KEY2. Later switch changes cannot change
captured operands. KEY3 selects pages 0..7, each showing 32 bits of the last
arithmetic result, least significant page first.
For multiplication the pages cover the entire 256-bit product. For division,
pages 0..3 show remainder and pages 4..7 show quotient. A new start resets page 0.

First example: 12 x 13.

1. Press KEY0. Keep SW17=0, width mode 000, SW12=0, byte index 0000.
2. Set SW16=0 and SW7..0=00001100 (12); press KEY1.
3. Set SW16=1 and SW7..0=00001101 (13); press KEY1.
4. Press KEY2. Expect LEDG1 on, LEDG2 off, and display `0000009C` (156).

Division example: load A=123 and B=7, set SW12=1, and press KEY2. Page 0 shows
`00000004` (remainder); press KEY3 four times for page 4, showing `00000011`
(quotient 17).

### Matrix controls (SW17 = 1)

1. Press KEY3 to set both loading pointers to zero without clearing matrices.
2. Select SW16=0 for A. Set SW15..0 to one 16-bit element and press KEY1 for
   each entry, row by row. Its pointer advances automatically.
3. Select SW16=1 for B and load the same number of elements in row-major order.
4. Set SW1..0 to 00 (3x3), 01 (5x5), or 10 (7x7); press KEY2.
   These switches carry size only at start, and element data only at load.
5. After LEDG1 turns on, set SW7=0 and SW5..0 to an output address. SW6=0 shows
   the lower 32 result bits; SW6=1 shows the upper three bits.
6. SW7=1 shows the measured core-busy cycle count in hexadecimal instead.

Expected parallel-engine counts are `000000A2` (162) for 3x3,
`000001C2` (450) for 5x5, and `00000372` (882) for 7x7.

Loading pointers saturate at 49; press KEY3 before reloading a new pair of
matrices. Changing read-address switches never loads data unless KEY1 is pressed.
A simple demonstration is A=2I and B=3I: C should be 6I for any supported size.
For 3x3, load A as `2,0,0,0,2,0,0,0,2` and B as `3,0,0,0,3,0,0,0,3`.
Read addresses 0,4,8 for value 6; the other active addresses should show zero.

## Confirmed hardware validation

All 17 planned representative examples passed by user observation. The RTL source
still matches the source hashes of the verified fitted build. These checks are
representative, not exhaustive verification or captured instrument traces.

| Check | User-confirmed result |
|---|---|
| 8/16/32/64/128-bit multiplication and division | One example of each operation at every width passed |
| Division by zero | Ready/error/divide-by-zero indicators and zero placeholder passed |
| 16-bit maximum multiplication | FFFF x FFFF = FFFE0001 |
| Equal maximum division | FFFF / FFFF = 1 remainder 0 |
| 3x3 identity-scaled matrix | Three diagonal outputs, one off-diagonal output and 162 cycles |
| 5x5 all-ones matrix | Outputs 0,12,24 equal 5 and 450 cycles |
| 7x7 all-ones matrix | Outputs 0,24,48 equal 7 and 882 cycles |
| Mixed 3x3 matrix | All nine outputs matched the calculated matrix |

Per-example data: [board functional tests](results/board_functional_tests.json).
Programming evidence: [JTAG configuration result](results/board_programming.json).
The latest actual simulation run passed all seven suites and is preserved in
[simulation.log](results/simulation.log) and the [offline recording](recordings/simulation_run.html).

## Evaluation package

- [Final individual report PDF](deliverables/Dilhan_WA_230145E_Report_Times_New_Roman.pdf) and [editable Word report](deliverables/Dilhan_WA_230145E_Report_Times_New_Roman.docx)
- [Earlier technical notes](docs/final_report.md)
- [Editable PowerPoint with speaker notes](deliverables/presentation.pptx)
- [Presentation PDF](deliverables/presentation.pdf) and [slide source](docs/presentation.json)
- [Viva notes and algorithm-to-code explanations](docs/viva_notes.md)
- [Demonstration and recording checklist](docs/demo_and_recording.md)
- [Actual simulation terminal recording](recordings/simulation.cast) and [offline HTML player](recordings/simulation_run.html)

To rebuild the document exports, install `docs/requirements-docs.txt` in a Python
virtual environment, then run `python3 scripts/build_evaluation.py`. The renderer
uses the standard DejaVu fonts supplied by Ubuntu. Arithmetic RTL does not depend
on these document-generation packages. To capture another actual simulation run,
run `python3 scripts/record_simulation.py` with Icarus available.

The final individual report includes the student's name and index on the cover.
Physical-board photos/video can be added following the demonstration checklist.
The terminal replay is simulation evidence, not physical-board footage. Keep the
report's distinction between synthesis estimates, fitted static timing, verified
cycle counts and user-observed board results.

## PPA demonstration

The presentation now includes a PPA slide. See [PPA demonstration guide](docs/ppa_demo.md) and [machine-readable summary](results/ppa_summary.json).

- Power: **302.38 mW estimated FPGA thermal power**, vectorless analysis with **Low confidence** and no workload activity file. It is not measured board power.
- Performance: 50 MHz actual clock; positive setup/hold margins; 128-bit multiplication 66 cycles and 7x7 matrix multiplication 882 cycles.
- Area: 18,083 LE (16%), 7,165 registers, zero embedded multipliers.

Run `bash scripts/estimate_power.sh` after fitting to reproduce the preliminary power flow. Review its assumptions before presenting or comparing power values.
