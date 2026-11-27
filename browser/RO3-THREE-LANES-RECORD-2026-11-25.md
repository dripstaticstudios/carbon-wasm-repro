# Carbon RO3 — Three Working Uses, Different Lanes
Date: 2026-11-25 ~22:50–23:00 ET · Kyle's order: "ro3 has to apply here. we need 3 working uses, different lanes"
All three run the SAME verified Carbon program in-tab (LLVM-IR → wasm32-wasi, unofficial). Output SHA-256 cbe5cfbd7a361e3e6e7243384a5fe24c231bfead558e2725fc0cd455f29cadeb = native, in every lane, every viewport. Nothing posted.

## The three lanes
1. **CREATIVE / PERFORMANCE** — `carbon-live.html` (1.8 MB, SHA 0393ee72…)
   Smooth DSS-branded 3D mesh duck, choreographed live by Carbon. Pre-existing, re-verified as Lane 1 in this gate.
2. **GAME** — `carbon-says.html` (1,099,580 B, SHA ae77ee9a…)
   "Carbon Says": playable routine game. Carbon's 8 scored segments (IDLE/WAVE/DUCK/DANCE/BOW/WAVE/DANCE/IDLE, HOLD excluded) drive a flat puppet rendered from Carbon's exact joint layout (0 hip, 1 neck, 2 head, 3/4 hands, 5/6 feet, 7/8 elbows, 9/10 knees). Scoring is JS, disclosed on-page; every pose is Carbon's.
3. **DEV / AGENT TOOL** — `carbon-signal-bench.html` (1,099,921 B, SHA b6963c64…)
   Signal Bench: all 15,840 Carbon values plotted as joint trajectories, frame scrubber, joint isolate, global stats, and a machine-readable JSON receipt (copy + download + `window.CARBON_RECEIPT` for agents). No server, no API cost.

## RO3 passes
- **Pass 1 — Logic/hash (Node):** native `pose_stream` re-run SHA = cbe5cfbd…; Node WASI run of `pose_stream.wasm` byte-identical (diff clean). Segment logic test: 8 scored moves, names/order correct. All 3 pages embed the hash gate + wasm.
- **Pass 2 — Render (Playwright, desktop 1200 + true 390):** all 3 lanes, both viewports: `hashMatchesNative=true`, mode `live-wasm`, 0 page errors, iw==sw (no overflow). Lane 1 audit: 32 calls / 30,252 tris. Lane 3 scrub test: frame set to 300, label "FRAME 300 · DANCE" ✓. Lane 2 play test: routine advanced to Move 2/8 ✓.
  - DEFECTS CAUGHT: (a) Lane 2+3 coordinate scale 100× off (raw values are ×10000) — duck/trajectories off-canvas; (b) Lane 2 joint pairing wrong (contorted puppet) — fixed to Carbon's real joint layout; (c) Lane 3 Y-scale clipped trajectories at top — rescaled to fit 110–330 range.
- **Pass 3 — Polish + re-verify:** fixes rebuilt via `ro3-build.py`, full gate re-run clean. Screenshots inspected by eye: `ro3-says-still.png` (waving duck, full frame), `ro3-says-phone.png`, `ro3-bench-desktop.png` (all 11 trajectories in frame). Scripted gameplay proof: start → Move 2 (WAVE) → tap WAVE → **score 100, "✓ WAVE — Carbon confirms."**
  - Known cosmetic note: Lane 1's hash tag is hidden by design under 560px (its own CSS); its audit object still reports hashMatchesNative=true on phone.

## Honest limits
- One Carbon program, three uses — the program is a pose engine; lanes differ in what the user *does* with its verified output (watch / play / inspect-and-receipt). No claim that Carbon compiled three different programs.
- The compiler does not run in the browser in any lane; compiled Carbon code does. Stated on every page.
