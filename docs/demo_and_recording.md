# Demonstration and recording plan

## Evidence status

All planned representative hardware checks have been confirmed by the user.
The report preserves the difference between user observations, simulation,
synthesis estimates and static timing. A real board video/photo is still needed
for visual evidence. A simulation-run recording is supplied separately and must
not be described as physical-board footage.

## Suggested 5-minute demonstration

| Time | Show | Explain |
|---|---|---|
| 0:00-0:30 | Board, repo and system slide | Device, clock, runtime modes, unsigned scope |
| 0:30-1:15 | Program selected .sof; show successful status | SRAM configuration; power-off loses this configuration |
| 1:15-2:00 | 128-bit multiplier example and result pages | Two bits per iteration, carry-save, two final cycles |
| 2:00-2:45 | Division result and divide-by-zero indicators | A=BQ+R, remainder bound, early zero check |
| 2:45-4:15 | Prepared mixed matrix output readout and 7x7 cycle result | Row-major storage, column lanes, 18N^2 cycles |
| 4:15-5:00 | Resource/timing reports and source map | Cost/latency trade-off, 50 MHz versus estimated Fmax |

Use the existing README for exact switch loading. Record loading as well as
readout if evidence must show a complete independent run. Board reset clears
stored operands and matrices; KEY3 resets matrix loading pointers without
clearing data when matrix mode is selected. Starting an arithmetic operation
returns its display to page 0.

## Mixed 3x3 verification table

A = [1,2,3;4,5,6;7,8,9], B = [9,8,7;6,5,4;3,2,1].
Load every value row-major, press KEY1 after every element, then set matrix
mode 00 before KEY2. In matrix view, SW5..0 select address, SW6=0 selects low
result bits and SW7=0 selects result rather than cycle count. Never press KEY1
while merely reading results.

| Address | Decimal result | Hex display |
|---|---:|---|
| 0 | 30 | 0000001E |
| 1 | 24 | 00000018 |
| 2 | 18 | 00000012 |
| 3 | 84 | 00000054 |
| 4 | 69 | 00000045 |
| 5 | 54 | 00000036 |
| 6 | 138 | 0000008A |
| 7 | 114 | 00000072 |
| 8 | 90 | 0000005A |

## Capture checklist

- Capture the real board clearly with a phone camera, showing switch labels,
  all eight display digits and green status LEDs. Avoid glare and obstructed LEDs.
- Capture the laptop screen showing the Programmer success message, the
  repository and the relevant source module. A camera view beside the screen
  recording connects the physical output to the operation being explained.
- State the width, operands, expected answer, display page/address and observed
  value aloud. For matrix cycle counts, show SW7 selection and the value.
- Keep one uncut successful example. Save additional short clips for the
  remaining examples if manual loading makes a combined video too long.
- The arithmetic takes microseconds; compilation and manual loading take much
  longer. Do not label the video's total duration as computational latency.
- Record only the project windows and board, keeping unrelated private material
  outside the capture. Use the desktop's recording feature or your preferred
  recorder; no particular recording application is required.

## Suggested filenames

```
board_multiplier_128.mp4
board_divider_and_zero.mp4
board_matrix_mixed_3x3.mp4
board_matrix_7x7_cycles.mp4
programmer_success.png
board_result_photos/
```

Large videos are better attached to the submission or a video-hosting link than
committed directly to Git. Small source/evidence files stay in the repository.
No video or photo should be marked captured until an actual file exists.

## If JTAG programming stalls

Confirm external board power, SW19=RUN, USB-Blaster selection and JTAG mode.
Run jtagconfig and check that it reads device ID 0x020F70DD. The ID can be shared
by several device labels; use the board's EP4CE115 selection. A prior stalled
local jtagd session recovered after restarting that process, but this does not
prove all JTAG errors have the same cause. Do not recompile working RTL merely
because the cable cannot access the JTAG chain. Re-uploading clears the current
operands, so reload them after programming.
