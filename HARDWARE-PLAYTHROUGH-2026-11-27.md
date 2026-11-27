# Hardware playthrough — real GPU receipts (2026-11-27, Vira RTX 5080)

The RO3 browser gate (BROWSER-VERIFY.md) ran under SwiftShader (software
WebGL). This run repeats the browser claim on real hardware, closing the
"software renderer" objection before any referee raises it.

## Setup
- Machine: **Vira** — Kyle's ASUS ROG tower, Windows, **NVIDIA GeForce
  RTX 5080** (driver stack as found; busy check before the run: GPU 0%,
  1 MiB used, 34 °C).
- Browser: **Google Chrome 158.0.8127.37**, headless (`--headless=new
  --use-angle=d3d11`), fresh profile, windowless over SSH — the driver's
  launch route is the one previously proven to reach the discrete GPU on
  this machine (browser-level CDP + Target.createTarget).
- Files: the exact pack-v2 browser pages, SHA-256 verified byte-identical
  after transfer to Vira (carbon-live 0393ee72…, carbon-says ae77ee9a…,
  carbon-signal-bench b6963c64…). Loaded via file://, no server.
- Driver: `cdp-carbon.mjs` (in the playthrough folder of the source repo):
  polls each page's audit global, independently probes the WebGL renderer
  via WEBGL_debug_renderer_info, screenshots each page.
- Note: Kyle's interactive Edge on Vira routes WebGL to the Intel iGPU
  (about:gpu, GPU0 active). This run's Chrome reached the discrete GPU —
  proven by the renderer string below, not assumed.

## Results — all three pages
WebGL renderer (independent probe, identical on all three pages):
**ANGLE (NVIDIA, NVIDIA GeForce RTX 5080 (0x00002C02) Direct3D11 vs_5_0
ps_5_0, D3D11)** · vendor "Google Inc. (NVIDIA)".

- **carbon-live.html** — mode `live-wasm`, carbonOutputSha256 cbe5cfbd…,
  hashMatchesNative **true**, **32 draw calls / 30,252 triangles** (same
  counts as the SwiftShader gate), page footer itself reads "RENDERER
  ANGLE (NVIDIA … RTX 5080 …) · 60 FPS · output hash ✓ MATCHES NATIVE".
  Screenshot eye-inspected: duck posed mid-routine, OG DSS medallion.
- **carbon-says.html** — CARBON_GAME: frames 720, hashOk **true**, mode
  `live-wasm`. Screenshot eye-inspected: puppet mid-WAVE, correct pose.
- **carbon-signal-bench.html** — CARBON_RECEIPT: outputSha256 =
  expectedNativeSha256 = cbe5cfbd…, hashMatchesNative **true**, frames
  720, totalValues 15,840, wasmSha256 8d4eec4c…. Screenshot eye-inspected:
  all joint trajectories inside the plot frame.

Full machine receipts: `playthrough/receipts.json`; screenshots:
`playthrough/shot-live.png`, `shot-says.png`, `shot-bench.png`.

## Cleanup
Test Chrome profiles deleted, 0 stray test processes, GPU back to
0% / 1 MiB after the run. Vira left as found.

Claim scope, unchanged: the Carbon *compiler* does not run in the
browser; compiled Carbon code does — now verified on a real RTX 5080 as
well as in software rendering.
