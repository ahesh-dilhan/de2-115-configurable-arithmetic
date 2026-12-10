# Simulation recording

Open `simulation_run.html` in a browser and press Play. It works offline and
contains the actual captured output. Use 0.25x playback to read the fast test run.
`simulation.cast` preserves the real elapsed timestamps in asciicast v2 format;
`metadata.json` records the command, status and suite count.

Regenerate with `python3 scripts/record_simulation.py` after installing Icarus
Verilog or configuring the test runner. This is a simulation-run recording and
must not be described as physical-board camera footage. The physical examples
were confirmed separately by the user in `results/board_functional_tests.json`.

Capture actual board video/photos using `docs/demo_and_recording.md` before the
evaluation. Large camera videos are not automatically committed to the repo.
