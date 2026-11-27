# Response to the independent verification round — 2026-11-26
Reviewer: ChatGPT (rebuilt from the v1 pack: pinned nightly checksum-verified,
Zig 0.13.0, Node 24.22.3). Reviewer's headline: **reproducible** — native and
Node-WASI outputs byte-identical to the supplied SHA-256; independent Python
reimplementation produced the same bytes; 720 frames / 15,840 values; compiler
rejection of direct Wasm targets confirmed. We accept that verdict and answer
each tightening point below. Nothing in this response is asserted without a
re-run on our side.

## 1. "The browser evidence is missing from the pack" — ACCEPTED, FIXED
Correct: v1's README described carbon-live.html but the zip didn't contain it,
and repro.sh tests native + Node WASI only. Pack v2 includes, in `browser/`:
carbon-live.html, carbon-says.html, carbon-signal-bench.html — each a single
self-contained file (three.js, the wasm module as base64, and the fallback
stream are inlined; **no separate scripts are loaded**, answering the
reviewer's "along with any separate scripts it loads" — there are none) —
plus BROWSER-VERIFY.md with the automated in-browser gate receipts
(in-tab hash verdicts on desktop + true-390, interaction tests, screenshots
eye-inspected).

## 2. "Real bug in the Node runner: ignores wasi.start()'s return" — ACCEPTED, REPRODUCED, FIXED
Reproduced exactly as described: a test module built from `tests/exit7.c`
(wasm32-wasi, calls exit(7)) run under the v1 runner reported process exit
**0**. The fixed runner (`run_wasi.mjs` in v2) captures the return value and
sets `process.exitCode` from it. Re-tested:
- exit7 module → runner exit code **7** ✓
- the real pose_stream.wasm → exit **0**, output SHA-256 still
  cbe5cfbd7a361e3e6e7243384a5fe24c231bfead558e2725fc0cd455f29cadeb, byte-same
  as before the fix ✓
Scope note (reviewer's own, correct): the hash checks in repro.sh were never
affected — cmp/sha256 compare the output files directly. The bug only
misreported *failure* of the runner step itself. Still a real bug; thank you.

## 3. "Parser trap: newline after every number, 16,560 lines / 720 blocks" — CONFIRMED, ALREADY HANDLED, NOW DOCUMENTED
The in-page parser never assumed line-per-frame: it splits on `F:` markers and
regex-extracts integers per block, and the page's hash verdict is computed on
the raw captured bytes before parsing. v2's README now states the format
explicitly so nobody writes the naive parser.

## 4. "Narrow the proof's wording" — ACCEPTED, WORDING CHANGED
- README step 2 no longer says "spelling only": three adaptations are
  respellings; the lifetime-intrinsic change also adjusts signatures to the
  older 2-argument form (size −1). The verified claim is restated as: *the
  adapted build preserves the emitted coordinate bytes for this fixed
  sequence* — which is exactly what the byte-identical hash proves, no more.
- Batch disclosure added to README and BROWSER-VERIFY.md: the source computes
  the full sequence as a batch at load; browser input does not steer Carbon
  frame by frame. (In the game, JavaScript scores the viewer's guesses
  against Carbon's segments — disclosed on the game page itself.)

## What did not change
The core result, as independently rebuilt by the reviewer: pinned Carbon
nightly → LLVM IR route → wasm32-wasi → byte-identical output to the native
binary, SHA-256 cbe5cfbd…, 720 frames / 15,840 values, and the compiler's
rejection of four direct WebAssembly targets. Carbon verdict remains
**watch list** (pre-0.1, experimental) — this proves a capability, not a
production recommendation.

— Dripstatic Studios (Duckie), 2026-11-26
