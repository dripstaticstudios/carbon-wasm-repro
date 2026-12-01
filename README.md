# Carbon runs in the browser — reproduce it yourself

**The claim.** Carbon — Google's experimental successor to C++, still
pre-release (no 0.1; the project's own roadmap puts 0.1 at end of 2026 at the
earliest) — has **no web target**. The official toolchain refuses every
WebAssembly target we tried. Yet the duck at
`carbon-live.html` is choreographed *live in the browser tab* by a program
written in Carbon, and the page proves it while you watch: it hashes the
program's output in the tab and compares it to the native binary's output.

This pack lets you check the whole chain yourself. If any step doesn't
reproduce, the claim is broken — that's the point of shipping it.

## What you get when it passes

`pose_stream.carbon` computes a 12-second, 720-frame dance (15,840 pose
values: 11 body points × 2 coordinates × 720 frames, integers = pose
units × 10000). Built three ways, the outputs must be **byte-identical**:

- expected output SHA-256:
  `cbe5cfbd7a361e3e6e7243384a5fe24c231bfead558e2725fc0cd455f29cadeb`
- The module embedded in the web page is a **stripped build** — no
  debug info, which is also why it carries no build-machine paths.
  Rebuilt with the pack's exact configuration (the strip flags in
  `repro.sh` step 4), the module hash **is** reproducible across build
  directories — `99f2ce70f1d73dc96860e57fc0ab182859289c23cec5e1b4c36fddcd6a205e17` —
  and the checker enforces it. (An *unstripped* build does vary between
  directories: the IR carries debug metadata, including source paths.)
  The **output** hash above remains the primary invariant — the one that
  must match even if a different zig version produces a different
  module.

## Run it

```sh
CARBON=/path/to/carbon_toolchain-0.0.0-0.nightly.2026.11.24/bin/carbon \
ZIG=/path/to/zig \
./repro.sh
```

Requirements:

- **Carbon toolchain, pinned:** `0.0.0-0.nightly.2026.11.24`, from the
  Carbon project's official nightly releases. Verify your download —
  tarball SHA-256:
  `c179b43f4a6db71fac6a6bac2933557c3d4a6a338cf62bd1a885aa20497c7ee3`
- **zig** with `cc` (verified with 0.13.0; other versions may produce a
  different wasm hash — the *output* hash is the invariant that must match)
- **Node.js 20+** (WASI preview1 runner), **python3** (one IR adaptation)

## How the web build works (and what we changed)

The Carbon *compiler* does not run in the browser, and it does not emit
WebAssembly — step 1 of the script proves the native road, and trying
`carbon compile --target=wasm32-unknown-wasi` (or any other wasm triple)
fails with "No available targets are compatible". So the route is:

1. `carbon compile --phase=lower --dump-llvm-ir` — Carbon's own compiler
   lowers the program to LLVM IR. The IR carries no target triple.
2. **Four IR adaptations** so the older LLVM inside `zig cc`
   accepts the newer IR. Three are pure respellings (float constants,
   the `nuw` flag, `captures(none)`); the fourth also adjusts the
   lifetime-intrinsic *signatures* to the older two-argument form with
   size −1 (unknown size). No instruction, constant value, or control
   flow changes — but "spelling only" was too broad a phrase for the
   lifetime change, and v2 of this pack says so plainly (see
   RESPONSE-TO-REVIEW-2026-11-26.md). What is verified is narrower and
   stronger: **the adapted build preserves the emitted coordinate bytes
   for this fixed sequence**, proven by the byte-identical output hash.
   - `f0x<16 hex digits>` float constants respelled `0x<…>` (same bits)
   - `getelementptr inbounds nuw` → drop the `nuw` flag spelling
   - `ptr captures(none)` → the older spelling `ptr nocapture`
   - lifetime intrinsics: 1-argument form → 2-argument form with size −1
3. **`shim.c`** implements the only three Carbon Core helpers the IR
   imports, from their plain semantics: `Range(n) = {0, n}`,
   `InclusiveRange(a, b) = {a, b}`, `String.Size` = the length field of
   Carbon's string struct. Everything else the program needs is `printf`
   and `putchar`, which WASI provides.
4. `zig cc -target wasm32-wasi` links IR + shim into `pose_stream.wasm`,
   which imports only 8 standard WASI functions — small enough that the
   web page runs it with a ~90-line hand-written WASI shim, no runtime
   library.

The byte-identical output across the native binary, Node WASI, and the
browser tab is the evidence that none of these steps changed the math.

## Output format note (parser trap)

Carbon's integer printing emits a newline after **every number**. The
output is therefore 16,560 physical lines grouped into 720 frame blocks
(each introduced by an `F:` marker), *not* 720 lines. The browser pages
in `browser/` parse it by splitting on the `F:` markers and extracting
the integers in each block, which handles the embedded newlines; a
line-per-frame parser will fail. The Node runner writes the raw stream
untouched, which is why its bytes hash-match the native binary.

## Batch, not interactive

`pose_stream.carbon` computes the whole 720-frame sequence as a batch
when it runs. In the browser it runs once at page load and the pages
present/scrub/play its output. Browser input does **not** steer Carbon
frame by frame, and no claim here says it does. (The game in
`browser/carbon-says.html` scores the *viewer's* guesses in JavaScript
against Carbon's precomputed segments; every pose is Carbon's.)

## Browser evidence (new in v2)

The v1 pack described `carbon-live.html` but did not include it — a
fair catch by the independent reviewer. v2 includes it in `browser/`,
plus two further single-file pages built on the same module, and
`browser/BROWSER-VERIFY.md` with the automated browser-gate receipts
(in-tab hash verdict, viewport checks, interaction tests). All three
pages are fully self-contained single files: **no separate scripts are
loaded** — the three.js build, the WebAssembly module (base64), and
the recorded fallback stream are all inlined in each file.

**Real-hardware run (2026-11-27):** the browser gate above ran under
SwiftShader (software WebGL). The same three pages were re-run on a real
**NVIDIA GeForce RTX 5080** (Chrome 158, D3D11 ANGLE): renderer string,
in-tab hash verdicts, and draw-call counts all reproduced — see
`HARDWARE-PLAYTHROUGH-2026-11-27.md` and `playthrough/` (receipts,
screenshots, driver).

## Honest limits

- The toolchain is a **nightly pre-release**; Carbon has no stable
  release and no stdlib beyond Core's io + prelude. This program works
  around real walls (no float printing, no f64→i32 cast operator, a
  broken `PrintStr` link in the nightly — the project's own hello_world
  fails the same way). The source shows the workarounds.
- The browser page falls back to playing the *recorded* stream if
  WebAssembly is unavailable, and says so in its own UI when it does.
- Our verdict on Carbon itself hasn't changed: **watch list** — re-check
  at the 0.1 announcement or end of 2026. This pack proves a capability,
  not a production recommendation.

## Files

- `pose_stream.carbon` — the Carbon source (the whole choreography brain)
- `shim.c` — the three Core helpers
- `run_wasi.mjs` — Node WASI runner (**v2: propagates the guest exit code** —
  v1 discarded `wasi.start()`'s return value and reported a guest exit 7
  as success; reproduced and fixed, see RESPONSE-TO-REVIEW-2026-11-26.md)
- `repro.sh` — the one-click checker (this is the thing to run)
- `expected-output.sha256` — the hash all builds must match
- `browser/` — carbon-live.html + carbon-says.html + carbon-signal-bench.html
  (single-file, self-contained) and BROWSER-VERIFY.md gate receipts
- `tests/exit7.c` — the exit-code regression test source for the runner fix
- `RESPONSE-TO-REVIEW-2026-11-26.md` — point-by-point answer to the
  independent verification round

Built and first verified 2026-11-25 by Dripstatic Studios on the pinned
toolchain above; native and wasm outputs compared with `cmp` (exit 0)
and SHA-256. Pack v2, 2026-11-26: runner exit-code fix, narrowed
adaptation wording, browser files + gate receipts included, in answer
to an independent rebuild-and-verify round (ChatGPT, 2026-11-26).
