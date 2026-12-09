# Verification evidence

These small snapshots accompany the source and build scripts. Full generated
Quartus databases and programming binaries are excluded from Git.

- `architecture_comparison.json`: standalone synthesis estimates for the six
  arithmetic/matrix architectures.
- `verification_summary.json`: final selected board design's resource use,
  timing results, source hashes and programming-file hash.
- `board_fit.summary`: final Quartus fitter summary.
- `simulation.log`: successful self-checking simulation output for all seven suites.

Physical board testing has not yet been performed. Static timing estimates and
simulation results are not physical measurements. The programming file referenced
by its hash is regenerated locally with `quartus_sh -t scripts/build_board.tcl`.

Re-run commands from the repository root as described in the main README. These
snapshots record the current implementation; update them after future RTL changes
and verification runs.
