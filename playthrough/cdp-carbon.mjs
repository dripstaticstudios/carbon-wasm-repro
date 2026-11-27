// Carbon hardware playthrough driver for Vira (RTX 5080).
// Launches headless Chrome (fresh profile, D3D11 ANGLE), loads each
// single-file Carbon page via file://, polls its audit global, probes the
// real WebGL renderer string, screenshots, prints one JSON receipt per page.
// Usage: node cdp-carbon.mjs <dir>   (dir contains the 3 html files)
// Launch route follows test/cdp-vira.mjs (browser-level WS + createTarget),
// the route proven to reach the real GPU on Vira.
import { spawn } from 'node:child_process';
import { setTimeout as sleep } from 'node:timers/promises';
import { writeFileSync } from 'node:fs';

const dir = process.argv[2];
const chromePath = process.argv[3] || 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
const CDP_PORT = 9341;
const profile = dir + '\\chr-' + Date.now();

const PAGES = [
  { file: 'carbon-live.html',         global: 'window.__DSS_AUDIT',    shot: 'shot-live.png' },
  { file: 'carbon-says.html',         global: 'window.CARBON_GAME',    shot: 'shot-says.png' },
  { file: 'carbon-signal-bench.html', global: 'window.CARBON_RECEIPT', shot: 'shot-bench.png' },
];

const chrome = spawn(chromePath, [
  '--headless=new',
  '--use-angle=d3d11',
  '--no-first-run',
  '--disable-extensions',
  '--window-size=1280,900',
  '--remote-debugging-port=' + CDP_PORT,
  '--user-data-dir=' + profile,
  'about:blank',
], { stdio: 'ignore', windowsHide: true });

let ws, msgId = 0;
const pending = new Map();
function send(method, params = {}, sessionId) {
  return new Promise((resolve, reject) => {
    const id = ++msgId;
    pending.set(id, { resolve, reject });
    ws.send(JSON.stringify({ id, method, params, ...(sessionId ? { sessionId } : {}) }));
  });
}

const receipts = [];
try {
  let version = null;
  for (let i = 0; i < 40 && !version; i++) {
    try { const r = await fetch(`http://127.0.0.1:${CDP_PORT}/json/version`); if (r.ok) version = await r.json(); } catch {}
    if (!version) await sleep(500);
  }
  if (!version) throw new Error('CDP endpoint never came up');
  receipts.push({ browser: version.Browser });

  ws = new WebSocket(version.webSocketDebuggerUrl);
  await new Promise((res, rej) => { ws.onopen = res; ws.onerror = rej; });
  ws.onmessage = (ev) => {
    const m = JSON.parse(ev.data);
    if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.reject(new Error(JSON.stringify(m.error))) : p.resolve(m.result); }
  };

  for (const page of PAGES) {
    const url = 'file:///' + dir.replace(/\\/g, '/') + '/' + page.file;
    const rec = { page: page.file };
    const { targetId } = await send('Target.createTarget', { url });
    const { sessionId } = await send('Target.attachToTarget', { targetId, flatten: true });
    await send('Runtime.enable', {}, sessionId);
    await send('Page.enable', {}, sessionId);
    const evaluate = async (expression) => {
      const r = await send('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true }, sessionId);
      if (r.exceptionDetails) throw new Error('eval exception: ' + JSON.stringify(r.exceptionDetails).slice(0, 300));
      return r.result.value;
    };
    // poll the audit global up to ~30 s
    let audit = null;
    for (let i = 0; i < 60; i++) {
      audit = await evaluate(`${page.global} ? JSON.parse(JSON.stringify(${page.global})) : null`).catch(() => null);
      if (audit) break;
      await sleep(500);
    }
    rec.audit = audit;
    // real WebGL renderer probe (independent of the page's own code)
    rec.webgl = await evaluate(`(() => {
      const c = document.createElement('canvas');
      const gl = c.getContext('webgl2') || c.getContext('webgl');
      if (!gl) return { ok: false };
      const ext = gl.getExtension('WEBGL_debug_renderer_info');
      return { ok: true,
        vendor: ext ? gl.getParameter(ext.UNMASKED_VENDOR_WEBGL) : gl.getParameter(gl.VENDOR),
        renderer: ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER) };
    })()`).catch((e) => ({ ok: false, error: String(e).slice(0, 200) }));
    await sleep(1500);
    const shot = await send('Page.captureScreenshot', { format: 'png' }, sessionId);
    writeFileSync(dir + '\\' + page.shot, Buffer.from(shot.data, 'base64'));
    rec.screenshot = page.shot;
    receipts.push(rec);
    await send('Target.closeTarget', { targetId });
  }
} catch (e) {
  receipts.push({ fatal: String(e).slice(0, 400) });
} finally {
  try { ws && ws.close(); } catch {}
  chrome.kill();
}
console.log(JSON.stringify(receipts, null, 1));
