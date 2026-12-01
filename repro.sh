#!/bin/bash
# Carbon-in-the-browser repro checker — Dripstatic Studios, 2026-11-25.
# Rebuilds the Carbon program three ways and checks all three outputs are
# byte-identical: (1) native binary, (2) WebAssembly under Node WASI,
# (3) the expected hash shipped in this pack.
# Step 4 builds the wasm with the same strip configuration as the module
# shipped in the browser pages, so the script checks the module hash too.
#
# You need (env vars or defaults):
#   CARBON  — path to the `carbon` binary of toolchain
#             0.0.0-0.nightly.2026.11.24 (official nightly tarball
#             sha256 c179b43f4a6db71fac6a6bac2933557c3d4a6a338cf62bd1a885aa20497c7ee3)
#   ZIG     — a zig binary with cc (verified with 0.13.0)
#   node    — Node.js 20+ (for the WASI runner)
set -u
cd "$(dirname "$0")"
CARBON="${CARBON:?set CARBON to the pinned carbon toolchain binary}"
ZIG="${ZIG:?set ZIG to a zig binary}"
EXPECTED="cbe5cfbd7a361e3e6e7243384a5fe24c231bfead558e2725fc0cd455f29cadeb"
EXPECTED_WASM="99f2ce70f1d73dc96860e57fc0ab182859289c23cec5e1b4c36fddcd6a205e17"
fail(){ echo "FAIL: $1"; exit 1; }

echo "== 1/5 native build (Carbon toolchain) =="
"$CARBON" compile pose_stream.carbon --output=pose_stream.o || fail "carbon compile (native)"
"$CARBON" link pose_stream.o --output=pose_stream_native || fail "carbon link (native)"
./pose_stream_native > native-out.log || fail "native run"
H_NATIVE=$(sha256sum native-out.log | cut -d' ' -f1)
echo "native output sha256: $H_NATIVE"

echo "== 2/5 Carbon -> LLVM IR =="
"$CARBON" compile --phase=lower --dump-llvm-ir pose_stream.carbon --output=pose_stream.o > pose_stream.ll 2>/dev/null || fail "carbon IR dump"
[ -f pose_stream.ll ] || fail "pose_stream.ll missing"

echo "== 3/5 IR adaptations (respellings + lifetime-intrinsic signature form; output bytes are the invariant) =="
# The pinned nightly emits LLVM 22-flavoured IR; zig cc's LLVM 18 needs
# these four respellings. See README.md for the why of each.
sed -E \
  -e 's/f0x([0-9A-Fa-f]{16})/0x\1/g' \
  -e 's/getelementptr inbounds nuw/getelementptr inbounds/g' \
  -e 's/captures\(none\)/nocapture/g' \
  pose_stream.ll > pose_stream_wasm.ll
python3 - <<'PYEOF' || fail "lifetime intrinsic adaptation"
import re
src = open('pose_stream_wasm.ll').read()
# declarations in the no-size form first: add the i64 immarg parameter
src = re.sub(r'(declare void @llvm\.lifetime\.(?:start|end)\.p0\()ptr ', r'\g<1>i64 immarg, ptr ', src)
# calls with an explicit size: force it to -1 (unknown size)
src = re.sub(r'(call void @llvm\.lifetime\.(?:start|end)\.p0\(i64) -?\d+,', r'\g<1> -1,', src)
# calls with no size argument at all: add -1
src = re.sub(r'(call void @llvm\.lifetime\.(?:start|end)\.p0\()ptr ', r'\g<1>i64 -1, ptr ', src)
open('pose_stream_wasm.ll','w').write(src)
PYEOF

echo "== 4/5 WebAssembly build (zig cc, wasm32-wasi, stripped — the shipped module's configuration) =="
"$ZIG" cc -target wasm32-wasi -O2 -g0 -ffile-prefix-map="$PWD=/build" -fdebug-prefix-map="$PWD=/build" -Wl,--strip-all pose_stream_wasm.ll shim.c -o pose_stream.wasm || fail "zig cc wasm build"
H_WASM=$(sha256sum pose_stream.wasm | cut -d' ' -f1)
echo "wasm sha256: $H_WASM"
[ "$H_WASM" = "$EXPECTED_WASM" ] || fail "wasm module hash != shipped module ($EXPECTED_WASM) — module bytes differ; the OUTPUT hash below remains the primary invariant"
echo "module hash matches the module shipped in the browser pages"

echo "== 5/5 run the wasm under Node WASI, compare all three =="
node --experimental-wasi-unstable-preview1 run_wasi.mjs pose_stream.wasm wasm-out.log 2>/dev/null || fail "wasm run"
H_WASMOUT=$(sha256sum wasm-out.log | cut -d' ' -f1)
echo "wasm output sha256:   $H_WASMOUT"
cmp -s native-out.log wasm-out.log || fail "native and wasm outputs differ"
[ "$H_NATIVE" = "$EXPECTED" ] || fail "native output hash != expected ($EXPECTED)"
[ "$H_WASMOUT" = "$EXPECTED" ] || fail "wasm output hash != expected ($EXPECTED)"
echo ""
echo "PASS — native Carbon binary and browser-bound WebAssembly produce"
echo "byte-identical output: sha256 $EXPECTED"
echo "(720 frames / 15,840 pose values of choreography, computed by Carbon.)"
