# Browser verification — gate receipts
Run: 2026-11-25 ~22:53–23:00 ET (RO3 three-lanes gate) + runner-fix re-check 2026-11-26.
Method: Playwright Chromium (SwiftShader WebGL), `file://` load of each single-file page,
desktop 1200×850 and true 390×844 (deviceScaleFactor 2, is_mobile). No server.

## What the browser claim actually is
Each page instantiates the embedded WebAssembly module in the tab with a small
hand-written WASI shim (8 imports), runs the Carbon program, SHA-256-hashes the
captured output **in the page**, and compares it to the native binary's hash
`cbe5cfbd7a361e3e6e7243384a5fe24c231bfead558e2725fc0cd455f29cadeb`.
The compiler does not run in the browser; the compiled Carbon code does.

## Results — all three pages, both viewports
- carbon-live.html — audit object: mode `live-wasm`, carbonOutputSha256 = cbe5cfbd…,
  hashMatchesNative **true**, 32 draw calls / 30,252 triangles, 0 page errors.
  (On ≤560px wide its own CSS hides the hash tag; the audit object still reports true.)
- carbon-says.html — `window.CARBON_GAME`: frames 720, hashOk **true**, outSha cbe5cfbd…,
  mode `live-wasm`, 0 page errors, no horizontal overflow (iw == sw at 390).
- carbon-signal-bench.html — `window.CARBON_RECEIPT`: outputSha256 = expectedNativeSha256
  = cbe5cfbd…, hashMatchesNative **true**, frames 720, totalValues 15,840, 0 page errors.

## Interaction tests (not just loads)
- Game: scripted playthrough — Start, wait to Move 2/8 (WAVE segment), click WAVE →
  score 100, verdict "✓ WAVE — Carbon confirms."
- Bench: set scrubber to frame 300 → display reads "FRAME 300", trajectories drawn,
  frame label "FRAME 300 · DANCE".
- Screenshots eye-inspected (desktop + phone): duck visible and correctly posed,
  all 11 joint trajectories inside the bench plot frame, no cropped headlines.

## Parser note
The in-page parser splits the raw output on `F:` frame markers and extracts the
integers per block — it does not assume one line per frame (the stream has a
newline after every number; 16,560 physical lines / 720 blocks). The hash check
runs on the raw captured bytes before parsing, so a parser failure cannot fake
a hash match.

Full gate record: RO3-THREE-LANES-RECORD-2026-11-25.md (included in this folder).
