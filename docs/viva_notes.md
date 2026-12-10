# Algorithm explanations and viva preparation

## Opening explanation (about 45 seconds)

I designed unsigned configurable integer multiplication and division for 8 to 128 bits, and configurable 3x3, 5x5 and 7x7 matrix multiplication on the DE2-115. I compared two multiplier structures, two divider structures and two matrix structures. The selected design uses radix-4 carry-save multiplication, restoring division and seven parallel matrix columns. It meets a 50 MHz clock and uses about 16% of the FPGA's logic elements with no embedded multipliers. I verified the logic in seven simulation suites and checked representative examples on the physical board.

## Questions to practise

### How does your multiplier work?

The baseline consumes one multiplier bit per cycle and conditionally adds the shifted multiplicand. My radix-4 version consumes two bits and selects 0A,A,2A,3A. It stores sum and carry separately using XOR and majority logic, then combines them in two final cycles. Its latency is W/2+2, not exactly W/2. Find `radix4`, `next_saved_carry` and `final_phase` in integer_multiplier.v.

### Why carry-save, and why two final cycles?

Carry-save compression avoids a carry propagating across all 256 bits on each iteration. S and C jointly represent the partial result. The lower 128-bit final sum supplies a carry to the upper half on the following clock. The extra registers and two-cycle completion shorten the critical path. State the invariant S_next+C_next = S+C+D modulo 2^256; do not call this Booth multiplication.

### What happens to 3A?

3A is computed once when inputs are accepted, using A+(A shifted left one), and stored. It shifts alongside A. Recomputing a long 3A addition during every iteration would add combinational delay.

### How does restoring division work?

Consume dividend bits from most significant to least significant. Shift one bit into the partial remainder. If the trial remainder is at least the divisor, subtract and append quotient bit 1; otherwise retain the trial and append 0. My compare-before-subtract form avoids a separate restore cycle. After W iterations, A=BQ+R and 0<=R<B. Find `trial_remainder` and `can_subtract` in integer_divider.v.

### What is different in non-restoring division?

It allows the partial remainder to be negative. The old sign chooses add versus subtract after shifting. The new sign determines the quotient bit; a negative final remainder receives a correction. Signed internal storage does not mean the external operands support negative numbers.

### Why choose restoring if non-restoring uses fewer logic elements?

The measured area difference was only 69 logic elements and two registers, and both versions take W cycles. The selected restoring design has straightforward unsigned control and passed timing in the integrated build. I did not collect standalone fitted Fmax for both dividers, so I do not claim one has a higher maximum frequency.

### How is the matrix engine faster?

For C[i,j], accumulate N products. The baseline has one multiplier and computes N^2 output elements sequentially, taking 18N^3 cycles. The selected engine broadcasts A[i,k] to seven column lanes and provides a different B[k,j] to each lane. It completes a row's active columns together, taking 18N^2 cycles. The matrix lanes use radix-2 16-bit multipliers, not the standalone radix-4 core. Find `column_lane`, `inner` and `row_base` in matrix_multiplier_parallel.v.

### Why 16-bit matrix elements and 35-bit outputs?

The assignment specified dimensions but not element width. Sixteen unsigned bits provide range 0..65,535 at a manageable resource cost. A product requires 32 bits, and seven such products need three extra bits. The exact maximum is 30,063,853,575, below 2^35. No result truncation is required.

### What does configurable mean here?

Integer width and matrix dimension are chosen at runtime and captured at start. Upper integer operand bits outside the active width are ignored. The same physical maximum-size datapath remains present. Matrix element width is a compile-time parameter and is 16 bits in the verified board build.

### How do you handle errors and reset?

Check zero divisor before iteration and return an explicit error flag. Zero on the display is a placeholder, not a valid divide-by-zero quotient. Invalid size modes also report errors. Reset aborts an active operation. Starts while busy are ignored; the caller should use a pulse, because a continuously high start can start another operation once idle.

### Is using + an arithmetic library?

No ready-made multiplier/divider IP is instantiated. The RTL directly describes adders, subtractors, Boolean logic, comparisons, shifts and state. Synthesis maps this to FPGA logic. The reports show zero embedded multipliers. Multiplication/division/modulo operators in the testbench form reference answers, not the synthesized arithmetic datapath. Constant width/index calculations are elaboration-time expressions.

### Which performance numbers are measured?

Standalone LE/register values are synthesis estimates. The integrated 18,083 LE/7,165 register result is fitted. Setup +5.206 ns and hold +0.180 ns are static timing results. Matrix 162/450/882 cycle counts were read on the board. Microsecond execution times are calculated from verified cycles and 50 MHz. The 67.59 MHz Fmax is a model estimate; the board runs at 50 MHz.

### What did you test on hardware?

Representative multiply/divide cases at each width, divide by zero, maximum 16-bit multiplication/equal-operand division, sampled outputs and cycle counts at all matrix sizes, and every output of one mixed 3x3 matrix. Say which checks are user-observed; do not claim exhaustive verification or photographed traces that were not captured.

### What limitations would you address next?

Signed arithmetic, systematic host-controlled hardware tests, more fitted architecture-level timing comparisons, efficient matrix storage/streaming, and additional pipelining. Any change needs renewed simulation and timing analysis. Smaller runtime widths do not reduce the hardware cost of the fixed datapath.

## Numbers to know without reading slides

| Item | Answer |
|---|---|
| FPGA / clock | EP4CE115F29C7 / 50 MHz |
| Integrated logic / registers | 18,083 LE (16%) / 7,165 registers |
| DSP multiplier use | 0 |
| Radix-2 versus carry-save radix-4 latency | W versus W/2+2 |
| 128-bit multiplier / divider | 66 / 128 cycles |
| Matrix parallel cycles | 162,450,882 |
| Matrix element / output widths | 16 / 35 bits |
| Longest clock constraint versus setup margin | 20 ns period / +5.206 ns slack |

## Before presenting

Open the selected top-level module, all six core files, the repository README,
hardware evidence JSON and the presentation. Practise one worked multiplication,
one division invariant and one mixed matrix dot product. Read the source around
the signal names above so you can explain the data path and state updates rather
than memorizing lines. Add your name, student number and module details to the
cover if your evaluation format requires them.

## How do you demonstrate PPA?

Power is the preliminary 302.38 mW vectorless estimate with Low confidence; it is not measured board power. Performance is the 50 MHz clock, positive timing margins and operation-cycle counts. Area is 18,083 logic elements (16%) and 7,165 registers, with zero embedded multipliers. A power-aware comparison needs matching workloads, voltage, temperature and I/O assumptions. Resource use alone does not prove lower power, and a lower cycle count does not automatically prove lower energy. See docs/ppa_demo.md.
