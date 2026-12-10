# Configurable Integer and Matrix Arithmetic on the DE2-115

Individual FPGA project | Unsigned Verilog implementation | Evaluation edition, 10 December 2026

## Abstract

This project implements runtime-configurable 8/16/32/64/128-bit integer multiplication and division, and 3x3/5x5/7x7 matrix multiplication on a Terasic DE2-115. Arithmetic is designed from scratch using registers, shifts, Boolean logic, addition, subtraction and comparisons. No vendor arithmetic IP or embedded multiplier blocks are used. Radix-2 and radix-4 carry-save multipliers, restoring and non-restoring dividers, and shared and seven-column matrix engines are compared. The selected integrated design uses 18,083 logic elements and 7,165 registers and meets a 50 MHz clock constraint. Seven simulation suites passed. Seventeen representative hardware examples were confirmed by the user, including every integer width, every matrix size, division by zero, maximum 16-bit operands and all nine outputs of a mixed-value matrix example. These observations are representative verification, not exhaustive coverage or instrument-captured timing measurements.

## 1. Requirements and scope

| Requirement | Implementation |
|---|---|
| Configurable integer multiplication | Runtime width modes 0..4 select 8,16,32,64,128 bits |
| Configurable integer division | Same modes; quotient, remainder and divide-by-zero indication |
| Investigate latency and logic cost | Six standalone architectures synthesized for EP4CE115F29C7 |
| Configurable matrix multiplication | Runtime dimension modes 0,1,2 select 3x3,5x5,7x7 |
| Design from scratch | Own arithmetic RTL; zero embedded multipliers in reports |

All operands are unsigned. Signed arithmetic is a limitation of the present specification and implementation. Matrix elements are 16-bit unsigned numbers, chosen because they provide a useful integer range while keeping a seven-lane datapath manageable. The assignment did not specify matrix element width. Each element product requires 32 bits. The maximum output is 7 x 65,535 squared = 30,063,853,575, which is below 2^35. Therefore 35-bit accumulators and result storage preserve full precision for every supported dimension.

Integer multiplication returns all 2W result bits in a 256-bit port. Division returns W-bit quotient and remainder, zero-extended to 128 bits. Bits above the selected operand width are ignored. Invalid integer modes 5..7 and matrix mode 3 report errors. Runtime configuration changes the active width and cycle count; it does not remove hardware from the fixed synthesized design. Matrix element width is a compile-time parameter, whereas matrix dimension is selected at runtime.

## 2. System architecture and interface

![System architecture](assets/system_architecture.png)

The 50 MHz board clock drives the complete design. Pushbuttons pass through synchronization and debounce logic; switches are synchronized and kept stable by the operator before each action. KEY1 writes an operand byte or matrix element. KEY2 starts an operation while idle. KEY3 advances arithmetic result pages or resets matrix loading pointers. KEY0 resets the design. The top-level wrapper selects a radix-4 carry-save integer multiplier, a restoring divider and a seven-column matrix engine.

An accepted start captures the operands and mode. Busy remains asserted during computation; further starts are ignored until idle. Done pulses for one clock. The wrapper captures the result and keeps a ready indicator asserted so a person can see completion. Invalid requests complete immediately with an error. A held start can be accepted again after the core becomes idle, so the interface uses one-cycle start pulses. Reset aborts an active operation.

The display shows eight hexadecimal digits, or 32 result bits, at a time. Multiplication pages 0..7 cover the complete 256-bit output, least significant page first. For division, pages 0..3 contain the remainder and pages 4..7 contain the quotient. Matrix result addresses are packed row-major. Writes are accepted only while idle and without a concurrent start. Results should be read after completion because the matrix engines update their result arrays as computation progresses.

## 3. Integer multiplier algorithms

### 3.1 Radix-2 baseline

The baseline inspects one multiplier bit per iteration. If it is one, the shifted multiplicand is added to the accumulator. The multiplicand shifts left and the multiplier shifts right. With W active bits the core requires W processing cycles. This structure shares one datapath over time rather than building all partial-product rows concurrently.

### 3.2 Radix-4 carry-save architecture

The selected design processes two multiplier bits per iteration. The digit 00,01,10,11 selects 0A,A,2A,3A respectively. A and a precomputed 3A are captured at acceptance and shifted left by two bits each iteration. The multiplier shifts right by two bits. A normal 256-bit carry-propagating addition in every iteration would create a long critical path. Instead, the design stores the partial result as two vectors S and C and compresses S,C,D, where D is the selected partial product:

```
S_next = S XOR C XOR D
C_next = ((S AND C) OR (S AND D) OR (C AND D)) << 1
```

For each bit, XOR forms the sum bit and the majority function forms the carry bit. The representation preserves S+C+D modulo 2^256 without propagating a carry across the complete word during an iteration. After all digits have been consumed, two final cycles combine the representation: the lower 128 bits are added first, then the upper 128 bits are added with the saved carry. Only after this second final cycle is the full product committed. This gives latency W/2+2, or 6,10,18,34,66 cycles at the five supported widths. The two final cycles are included in all reported multiplier latency figures.

For example, with A=12 and B=13, the least-significant radix-4 digits of B are 01 and 11. Their contributions are 12 and 3 x (12 shifted left two bits) = 144, giving 156. Remaining active digits are zero. This is unsigned radix-4 digit selection, not signed Booth recoding.

## 4. Integer divider algorithms

### 4.1 Restoring division

The selected divider initializes remainder and quotient to zero and consumes dividend bits from most significant to least significant. At each iteration it forms trial = 2 x remainder + next dividend bit. If trial is at least the divisor, it subtracts the divisor and appends one to the quotient; otherwise it retains trial and appends zero. This compare-before-subtract implementation avoids a separate physical restoration cycle while implementing restoring division's conditional subtraction. Normal latency is W cycles.

The invariant is that the retained remainder is nonnegative and below the divisor after each valid iteration. After W bits, the result must satisfy dividend = divisor x quotient + remainder and 0 <= remainder < divisor. A zero divisor is detected before iteration. Zero outputs are an error placeholder, not a mathematical quotient; error and divide_by_zero identify the invalid request.

### 4.2 Non-restoring alternative

The alternative stores a signed partial remainder. It shifts in the next dividend bit, adds the divisor when the old partial remainder was negative, and subtracts when it was nonnegative. The sign of the new partial remainder determines the next quotient bit. A negative final remainder is corrected by adding the divisor. A 130-bit signed internal quantity supports the full unsigned 128-bit operand range. The external operands remain unsigned. This implementation also uses W cycles, with different combinational logic and storage.

The restoring divider is selected for its straightforward unsigned remainder interpretation and the fact that the integrated selected design closes timing. Non-restoring saved 69 synthesis logic elements but used two more registers. Separate fitted Fmax results for the two standalone dividers were not collected, so the area result alone does not establish which can run faster.

## 5. Matrix multiplication algorithms

The mathematical operation is C[i,j] = sum over k of A[i,k] x B[k,j]. Both implementations use packed row-major storage with N x N active entries in each matrix. The shared baseline computes one output element at a time with one multiplier and accumulator. The selected design has seven column lanes and computes all active columns of one row concurrently. Each lane receives the same A[i,k] and its own B[k,j], then accumulates its output. Only the first N lanes write results; the physical seven-lane hardware remains present in smaller modes.

![Matrix cycle comparison](assets/matrix_cycles.png)

Each matrix lane uses the radix-2 multiplier at 16 bits, not the standalone selected radix-4 integer multiplier. One multiply-accumulate term takes 16 multiplier cycles plus two launch/completion control cycles. Therefore the baseline requires 18N^3 cycles and the parallel engine 18N^2 cycles. The parallel engine does not overlap independent matrices; these are complete-operation latencies, excluding operand loading and result reading.

| Dimension | Shared cycles | Parallel cycles | Parallel time at 50 MHz | Cycle reduction |
|---|---:|---:|---:|---:|
| 3x3 | 486 | 162 | 3.24 us | 3x |
| 5x5 | 2,250 | 450 | 9.00 us | 5x |
| 7x7 | 6,174 | 882 | 17.64 us | 7x |

## 6. Logic-resource evaluation

All standalone synthesis estimates use Quartus Prime Lite 21.1 and EP4CE115F29C7 with the same synthesis settings. The integer cores retain their maximum 128-bit datapath; matrix cores use 16-bit elements. These values include each core's storage and control. They are not individual post-fit area or timing measurements.

![Standalone synthesis cost](assets/resource_comparison.png)

| Architecture | Logic elements | Registers | Embedded multipliers |
|---|---:|---:|---:|
| Radix-2 multiplier | 1,448 | 907 | 0 |
| Radix-4 carry-save multiplier | 2,350 | 1,549 | 0 |
| Restoring divider | 1,463 | 779 | 0 |
| Non-restoring divider | 1,394 | 781 | 0 |
| Shared matrix engine | 6,000 | 3,485 | 0 |
| Seven-column matrix engine | 14,506 | 4,165 | 0 |

The radix-4 design uses approximately 62.3% more logic elements and 642 more registers than the baseline, reducing 128-bit multiplication from 128 to 66 cycles. Its improvement is smaller at narrow widths because the two final cycles are fixed overhead. The parallel matrix engine uses approximately 2.42 times the logic of the baseline for N-fold fewer cycles. This is the selected trade-off for the matrix-performance requirement.

## 7. Integrated implementation and timing

| Measurement | Final selected board build |
|---|---:|
| Logic elements | 18,083 / 114,480 (16%) |
| Registers | 7,165 |
| Embedded multiplier elements | 0 |
| PLLs | 0 |
| Actual constrained clock | 50 MHz |
| Worst setup slack | +5.206 ns |
| Worst hold slack | +0.180 ns |
| Slow 85 C timing-model Fmax | 67.59 MHz |

The design passes fitted setup and hold timing at the 50 MHz board clock. Fmax is a static timing estimate and is not the operating frequency or a frequency measured on the board. External controls are asynchronous; false paths exclude their external arrival times while internal synchronizer paths remain timed. LEDs and seven-segment displays have no externally clocked sampling requirement. The timing gate rejects a future build with negative setup/hold margin or missing port/clock constraints.

At 50 MHz, one cycle is 20 ns. The selected 128-bit multiplication latency is 66 cycles, calculated as 1.32 us; division takes 128 cycles, calculated as 2.56 us. These are verified cycle counts converted using the constrained clock, not stopwatch measurements. Input/output handling adds substantial time to a manual demonstration and must not be counted as arithmetic execution time.

### 7.1 PPA: preliminary power estimate

Quartus Power Analyzer estimated 302.38 mW of FPGA thermal dissipation: 134.81 mW core dynamic, 100.61 mW core static and 66.97 mW I/O thermal power (display rounding accounts for a 0.01 mW component-sum difference). This is not a physical measurement or the board's total input power. The analysis used the fitted design, vectorless activity, 12.5% default input toggles, typical device power characteristics and 25 C ambient temperature, with no VCD/SAF activity input. Confidence was Low because signal activity was insufficient. The tool also warned that KEY[0] had no valid clock domain for relative toggle-rate calculation and that no board thermal model was selected. Its 27 C computed junction temperature is an estimate.

This preliminary result can be presented as the power column of PPA, with the validated performance and resource figures above. It does not establish low-power superiority, architecture-level power savings or per-operation energy. Representative workload activity and, separately, physical supply measurements would strengthen the power evaluation. Evidence is preserved in results/power_estimate.summary, results/power_estimate.rpt and results/ppa_summary.json; reproduce it with bash scripts/estimate_power.sh after fitting. See docs/ppa_demo.md for the demonstration procedure.

## 8. Verification and hardware evidence

Seven automated suites passed: both multiplier architectures, both divider architectures, both matrix architectures and the board wrapper. Each multiplier architecture has 229 case checks plus reset-abort coverage; each divider architecture has 844 checks plus reset-abort coverage. Each matrix architecture checks 415 output elements over 15 complete matrix cases, including zero, identity, maximum values, patterns and random data. Tests also exercise exact latency, captured inputs, invalid modes, result holding, busy behaviour, bounds and reset as applicable. Board-wrapper simulation checks debounced loading, paging, display decoding, divide-by-zero handling, high operand bytes and matrix readout.

The user confirmed 17 representative physical-board examples. The five integer widths each have multiplication and division examples. Additional examples cover division by zero, maximum 16-bit multiplication and equal-maximum division, three matrix dimensions, and a mixed 3x3 matrix. Matrix cycle counts were read on the board as 162,450,882. The original identity/all-ones examples sampled selected output addresses; the mixed example checked all nine outputs.

The mixed-value example was A=[1,2,3;4,5,6;7,8,9], B=[9,8,7;6,5,4;3,2,1], and C=[30,24,18;84,69,54;138,114,90]. The first output, for example, is 1x9 + 2x6 + 3x3 = 30. The maximum-value case produced FFFF x FFFF = FFFE0001, preserving the full 32-bit result. FFFF / FFFF produced quotient 1 and remainder 0.

Evidence is stored in results/board_functional_tests.json, results/board_programming.json, results/simulation.log, results/architecture_comparison.json and results/verification_summary.json. Hardware confirmations are user observations. Photographs and a physical-board video still need to be captured and attached; they are not fabricated or replaced with simulation footage. The separate terminal recording demonstrates a real simulation run and is labelled accordingly.

## 9. Reproducibility and algorithm-to-code map

Repository: https://github.com/ahesh-dilhan/de2-115-configurable-arithmetic

```
bash scripts/run_tests.sh
quartus_sh -t scripts/compare_architectures.tcl
quartus_sh -t scripts/build_board.tcl
```

Icarus Verilog runs the simulations. Quartus Prime Lite 21.1 with Cyclone IV device support builds the FPGA image. The generated .sof loads volatile configuration memory through USB-Blaster in JTAG mode. SW19 must be RUN. Constraints assume the manual defaults JP6=3.3 V and JP7=2.5 V. Rebuilding generates the project files and programming image; large generated databases do not belong in Git.

| Algorithm or responsibility | File and identifying signals |
|---|---|
| Radix-2 / radix-4 carry-save multiplication | rtl/integer_multiplier.v: radix2, radix4, next_saved_carry, final_phase |
| Restoring division | rtl/integer_divider.v: trial_remainder, can_subtract, next_quotient |
| Non-restoring division | rtl/integer_divider_nonrestoring.v: partial_remainder, corrected_remainder |
| Shared matrix engine | rtl/matrix_multiplier.v: inner, column, row, WAIT_PRODUCT |
| Parallel matrix engine | rtl/matrix_multiplier_parallel.v: column_lane, next_sum, row_base |
| Loading, mode selection and result paging | rtl/de2_115_top.v: operand_a, operand_b, page, display_word |
| Synchronization and debounce | rtl/button_press.v: sync1, sync2, stable, count |

## 10. Limitations and conclusion

The implementation is unsigned and not a floating-point or signed arithmetic engine. Runtime mode selection reduces active processing cycles rather than physical resource allocation. Matrix element width changes require recompilation, and only 16-bit matrix elements were verified in the supplied matrix testbench and board interface. The parameterized alternatives should be reverified before using other element widths. Standalone synthesis estimates and integrated fitted measurements are different evidence categories. The hardware examples are representative, not exhaustive proof. A single operation occupies its engine until completion; matrix loading/readout and the idle acceptance interval affect system throughput.

Within this scope, all three required arithmetic functions were implemented from scratch, alternative hardware structures were evaluated, the selected design closed timing at 50 MHz, and all planned representative board checks passed. The main design lesson is that fewer arithmetic iterations alone do not guarantee a faster FPGA implementation: carry propagation, storage, control overhead and routing must also be considered. Carry-save accumulation and parallel matrix columns provide concrete latency/resource trade-offs supported by tool results and the reported board checks.

## References and evidence provenance

1. Terasic, DE2-115 User Manual, configuration and pin tables: https://www.terasic.com.tw/attachment/archive/502/DE2_115_User_manual.pdf
2. Manufacturer manual mirror used for pin-bank detail: https://manuals.plus/m/952f5f84dc2bfd990b1d528a6b4cf23ff1f6fd6288cee556c64d8ea2e076c37e
3. Quartus reports generated from this project's RTL: results/board_fit.summary and local build/board/individual_project.sta.rpt.
4. Standalone architecture estimates: results/architecture_comparison.json and local build/comparison/.
5. Simulation and board confirmations: results/simulation.log and results/board_functional_tests.json.
6. All algorithm descriptions above were derived from the supplied source; source hashes and the programming-file hash are preserved in results/verification_summary.json.

7. Power-analysis assumptions and confidence: https://www.intel.com/programmable/technical-pdfs/683506.pdf
