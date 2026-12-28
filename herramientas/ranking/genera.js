// Calcula servidor/pistas.json: lo que el servidor necesita para saber si una vuelta es creíble. Hay que volver a pasarlo si cambia la física, un circuito o el calendario.
// Uso: servir el repositorio en http://127.0.0.1:8123 y ejecutar «node herramientas/ranking/genera.js»
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
(async () => {
  const b = await chromium.launch(), p = await b.newPage();
  await p.route('**/index.html*', async r => { const q = await r.fetch(); r.fulfill({ response: q, body: (await q.text()).replace('window.__slot={', 'window.__slot={CR,simLap,makeCar,perfOf,VUE,grip,CLS:()=>CLASSES,cen:()=>center,vmx:()=>VMAX,amx:()=>AMAX,anc:()=>TRACK_W,modo:m=>{mode=m;},') }); });
  await p.route('**/m3d/**', r => r.abort()); await p.goto('http://127.0.0.1:8123/index.html'); await p.waitForTimeout(400);
  const o = await p.evaluate(() => {
    const s = __slot, CR = s.CR, o = {}; s.modo('free'); s.opt.solo = 1; s.opt.diff = 1; Math.random = () => 0.5;
    for (let c = 0; c < s.CLS().length; c++) for (const t of CR.cats(c)) {
      CR.c = c; CR.t = t; CR.pon(); const C = s.cen(), V = s.vmx(), A = s.amx(), n = C.n, N = Math.round(C.len / 40), q = s.makeCar(0, '', true); q.skill = 1.04; q.lin = 1; q.ty = 0; q.nw = 1; Object.assign(q, s.perfOf({})); const ms = s.simLap(q) * 1000, T = Array(N).fill(0);
      q.tg = 1.05; const pt = i => { const k = Math.abs(C.k[i]); let v = V * 1.15; for (; v > 20; v *= 0.985) { q.v = v; if (v * v * k / (A * s.grip(q, k)) <= 1.45) break; } return v * (1 + k * s.anc() / 2); };
      for (let i = 0; i < n; i++) { const v = pt(i); const b = Math.min(N - 1, Math.floor(i / n * N)); T[b] = Math.max(T[b], v); }
      o[CR.k()] = { l: +C.len.toFixed(1), v: +V.toFixed(1), m: Math.floor(ms * 0.965), a: Math.ceil(s.anc() * 0.6), t: T.map(Math.ceil) };
    } return o;
  });
  fs.writeFileSync(path.join(__dirname, '../../servidor/pistas.json'), '{\n' + Object.entries(o).map(([k, v]) => JSON.stringify(k) + ':' + JSON.stringify(v)).join(',\n') + '\n}\n'); console.log(Object.keys(o).length, 'pistas'); await b.close();
})();
