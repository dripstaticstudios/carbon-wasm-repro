import { WASI } from 'node:wasi';
import { readFileSync, openSync } from 'node:fs';
const out = openSync(process.argv[3] || 'wasm-out.log', 'w');
const wasi = new WASI({ version: 'preview1', args: ['pose_stream'], stdout: out, stderr: 2 });
const { instance } = await WebAssembly.instantiate(readFileSync(process.argv[2] || 'pose_stream.wasm'), wasi.getImportObject());
// Fixed 2026-11-26 (GPT verification round): wasi.start() RETURNS the guest's
// exit code — the original runner discarded it, so a guest exiting 7 was
// reported as success (0). Propagate it as this process's exit code.
const guestExit = wasi.start(instance);
process.exitCode = typeof guestExit === 'number' ? guestExit : 0;
