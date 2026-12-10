# PPA demonstration: power, performance and area

PPA is a useful way to explain the design trade-offs. Present all three categories
with their evidence type. FPGA resource use is an area proxy; the physical chip
does not shrink when fewer logic elements are used.

| Category | What to show | Evidence |
|---|---|---|
| Power | 302.38 mW estimated FPGA thermal dissipation | Quartus Power Analyzer; vectorless, Low confidence |
| Performance | 50 MHz operating clock, positive setup/hold margins, computation cycles | Fitted timing plus simulated cycles and user-observed matrix counter |
| Area | 18,083 / 114,480 LE (16%), 7,165 registers, zero embedded multipliers | Fitter report |

## Power: preliminary estimate

| Component | Quartus estimate |
|---|---:|
| Core dynamic | 134.81 mW |
| Core static | 100.61 mW |
| I/O thermal | 66.97 mW |
| Total thermal | 302.38 mW |

The tool's displayed component values have rounding; their sum can differ from
the displayed total by 0.01 mW. The result is an FPGA thermal estimate, not the
DE2-115's total input power. It excludes the board-level supply conversion and
other components as a complete board measurement.

This analysis used the fitted design, a 50 MHz clock, typical device power
characteristics, 25 C ambient temperature, vectorless internal activity and a
12.5% default input I/O toggle rate. No VCD/SAF workload activity file was used.
The tool reported Low confidence, an indeterminate clock domain for KEY[0], and
no selected board thermal model. The auto-computed 27 C junction temperature is
also an estimate, not a temperature measurement. The uniform input-toggle
assumption does not describe a person's actual button/switch activity.

For a demonstration, say: "Quartus estimates about 0.302 W of FPGA thermal
dissipation under these assumptions. This is a preliminary low-confidence
estimate; I have not measured physical power or energy per operation."

Improve the estimate by supplying representative simulation activity with the
correct operating duty cycle and I/O behaviour. Measuring actual board input
voltage and current is a different experiment. Do not compare this estimate
against another design's measured board power or claim per-operation energy
without matching activity and measurement scope.

Reproduce with `bash scripts/estimate_power.sh` after fitting. Saved evidence:
`results/power_estimate.summary`, `results/power_estimate.rpt`, and
`results/ppa_summary.json`.

## Performance: show latency and timing separately

The actual clock is 50 MHz, so the period is 20 ns. The fitted worst setup slack
is +5.206 ns and hold slack +0.180 ns. The 67.59 MHz slow-corner Fmax is a static
timing estimate, not the operating frequency.

| Operation | Cycles | Calculated time at 50 MHz |
|---|---:|---:|
| 128-bit multiplication | 66 | 1.32 us |
| 128-bit division | 128 | 2.56 us |
| 3x3 matrix | 162 | 3.24 us |
| 5x5 matrix | 450 | 9.00 us |
| 7x7 matrix | 882 | 17.64 us |

Latency = cycles / clock frequency. System throughput also depends on the
initiation interval and data loading/readout; do not equate it with clock rate.
For matrix computation, finish an operation, select matrix view and turn SW7 ON
to show the stored busy-cycle count: A2, 1C2 or 372 in hexadecimal. Leave the
current mode/operands untouched while an operation is busy.

## Area: explain the resource report

Open the Fitter report and show the integrated totals. The device contains
114,480 logic elements; 18,083 are used. The 16% figure is the rounded fitter
percentage. Register and LE counts overlap because a register can occupy a
logic element with combinational logic. Do not add them together as independent
area units. The integrated build uses zero embedded multipliers, zero PLLs and
zero embedded memory bits; matrix storage is implemented in logic/registers.

Then show the standalone comparison chart. Radix-4 carry-save multiplication
uses 2,350 LE versus 1,448 for radix-2, exchanging more hardware for fewer
cycles. The matrix engine uses 14,506 LE versus 6,000 for the shared baseline,
with 7x fewer computation cycles for 7x7. These are area/performance trade-offs.
Power was estimated only for the selected integrated build, so no architecture-
level power comparison has been measured.

## A 90-second evaluation sequence

1. Show the PPA slide and state the evidence type for each column.
2. Show Fitter resource use and the timing margins in the compiled reports.
3. Show a matrix result and its cycle-count readout on the board.
4. Show Power Analyzer Summary, its Low confidence and the assumptions.
5. Explain why more parallel arithmetic reduces cycles but increases resources,
   and why the power effect requires activity-aware analysis rather than guesswork.

Power interpretation follows the manufacturer guide:
https://www.intel.com/programmable/technical-pdfs/683506.pdf
