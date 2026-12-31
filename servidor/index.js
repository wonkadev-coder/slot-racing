// Servidor del ranking de Motorsport Driver (Cloudflare Workers + un Durable Object con SQLite).
// Sirve también la propia web del juego. Guarda apodo, tiempo y grabación de cada vuelta: ni correos, ni nombres, ni direcciones IP.
import { DurableObject } from 'cloudflare:workers';
import PISTAS from './pistas.json';
import { revisa, apodo } from './vuelta.js';

const CAB = { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', 'access-control-allow-origin': '*' };
const da = (o, st = 200) => new Response(JSON.stringify(o), { status: st, headers: CAB });
const huella = async t => [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(t)))].map(x => x.toString(16).padStart(2, '0')).join('');
const TOP = 60;

export class Ranking extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env); this.q = ctx.storage.sql; this.tb = new Map(); this.ip = new Map(); this.min = 0;
    this.q.exec('CREATE TABLE IF NOT EXISTS jug(u INTEGER PRIMARY KEY AUTOINCREMENT,id TEXT UNIQUE,h TEXT,n TEXT,f INTEGER)');
    this.q.exec('CREATE TABLE IF NOT EXISTS tie(k TEXT,u INTEGER,ms INTEGER,f INTEGER,g TEXT,PRIMARY KEY(k,u))');
    this.q.exec('CREATE INDEX IF NOT EXISTS orden ON tie(k,ms,f)');
  }
  uno(sql, ...a) { return this.q.exec(sql, ...a).toArray()[0] || null; }
  // tope de envíos por minuto y dirección; solo en memoria, no se guarda
  prisa(ip) { const m = Math.floor(Date.now() / 60000); if (m !== this.min) { this.min = m; this.ip.clear(); } const n = (this.ip.get(ip) || 0) + 1; this.ip.set(ip, n); return n > 60; }
  tabla(k, id) {
    let t = this.tb.get(k);
    if (!t || Date.now() - t.f > 10000) { t = { f: Date.now(), n: this.uno('SELECT COUNT(*) c FROM tie WHERE k=?', k).c, top: this.q.exec('SELECT tie.u u,jug.n n,tie.ms ms FROM tie JOIN jug ON jug.u=tie.u WHERE tie.k=? ORDER BY tie.ms,tie.f LIMIT ' + TOP, k).toArray().map((r, i) => ({ p: i + 1, ...r })) }; this.tb.set(k, t); }
    let yo = null;
    if (id) { const j = this.uno('SELECT tie.u u,tie.ms ms,tie.f f FROM jug JOIN tie ON tie.u=jug.u WHERE jug.id=? AND tie.k=?', id, k); if (j) yo = { u: j.u, ms: j.ms, p: this.uno('SELECT COUNT(*) c FROM tie WHERE k=? AND (ms<? OR ms=? AND f<?)', k, j.ms, j.ms, j.f).c + 1 }; }
    return { n: t.n, top: t.top, yo };
  }
  fantasma(k, u) { return this.uno('SELECT ms,g FROM tie WHERE k=? AND u=?', k, u); }
  // la primera vez que llega un jugador se queda con la huella de su clave; después tiene que coincidir
  quien(id, h) { const j = this.uno('SELECT u,h FROM jug WHERE id=?', id); return j ? (j.h === h ? j.u : -1) : 0; }
  tiempo(id, h, n, k, ms, g) {
    let u = this.quien(id, h); if (u < 0) return 0;
    if (!u) u = this.uno('INSERT INTO jug(id,h,n,f) VALUES(?,?,?,?) RETURNING u', id, h, n, Date.now()).u; else this.q.exec('UPDATE jug SET n=? WHERE u=?', n, u);
    const a = this.uno('SELECT ms FROM tie WHERE k=? AND u=?', k, u);
    if (!a || ms < a.ms) this.q.exec('INSERT OR REPLACE INTO tie(k,u,ms,f,g) VALUES(?,?,?,?,?)', k, u, ms, Date.now(), g);
    this.tb.delete(k); return 1;
  }
  apodo(id, h, n) { const u = this.quien(id, h); if (u > 0) this.q.exec('UPDATE jug SET n=? WHERE u=?', n, u); this.tb.clear(); return u >= 0; }
  borra(id, h) { const u = this.quien(id, h); if (u > 0) this.quita(u); return u >= 0; }
  quita(u) { this.q.exec('DELETE FROM tie WHERE u=?', u); this.q.exec('DELETE FROM jug WHERE u=?', u); this.tb.clear(); return true; }
}

export default {
  async fetch(r, env) {
    const U = new URL(r.url), i = U.pathname.indexOf('/api/v1/'); if (i < 0) return env.ASSETS.fetch(r);
    const p = U.pathname.slice(i + 8), R = env.RANKING.get(env.RANKING.idFromName('mundo'));
    if (r.method === 'OPTIONS') return new Response(null, { headers: { ...CAB, 'access-control-allow-methods': 'GET,POST', 'access-control-allow-headers': 'content-type' } });
    try {
      if (r.method === 'GET') {
        if (p === 'hola') return da({ juego: 'motorsport-driver', v: 1 });
        const k = U.searchParams.get('k'); if (!Object.hasOwn(PISTAS, k || '')) return da({ error: 'pista' }, 404);
        if (p === 'tabla') { const id = U.searchParams.get('id'); return da(await R.tabla(k, /^[0-9a-f]{16}$/.test(id || '') ? id : null)); }
        if (p === 'fantasma') { const f = await R.fantasma(k, +U.searchParams.get('u') | 0); return f ? da(f) : da({ error: 'no' }, 404); }
        return da({ error: 'no' }, 404);
      }
      if (r.method !== 'POST') return da({ error: 'no' }, 405);
      const t = await r.text(); if (t.length > 30000) return da({ error: 'largo' }, 413);
      let b; try { b = JSON.parse(t); } catch (e) { return da({ error: 'json' }, 400); }
      if (!b || typeof b !== 'object') return da({ error: 'json' }, 400);
      if (await R.prisa(r.headers.get('cf-connecting-ip') || '')) return da({ error: 'prisa' }, 429);
      // retirar a un jugador con un apodo ofensivo: hace falta la clave secreta CLAVE_ADMIN
      if (p === 'modera') { if (!env.CLAVE_ADMIN || await huella(String(b.clave)) !== await huella(env.CLAVE_ADMIN)) return da({ error: 'no' }, 404); await R.quita(b.u | 0); return da({ ok: 1 }); }
      if (!/^[0-9a-f]{16}$/.test(b.id) || !/^[0-9a-f]{40}$/.test(b.sec)) return da({ error: 'jugador' }, 400);
      const h = await huella(b.sec);
      if (p === 'borra') return await R.borra(b.id, h) ? da({ ok: 1 }) : da({ error: 'clave' }, 403);
      const n = apodo(b.n); if ((p === 'tiempo' || p === 'apodo') && !n) return da({ error: 'apodo' }, 409);
      if (p === 'apodo') return await R.apodo(b.id, h, n) ? da({ ok: 1, n }) : da({ error: 'clave' }, 403);
      if (p === 'tiempo') {
        const k = String(b.k), e = Object.hasOwn(PISTAS, k) ? revisa(PISTAS[k], b.ms, b.g) : 'pista'; if (e) return da({ error: e }, 422);
        return await R.tiempo(b.id, h, n, k, b.ms, b.g) ? da({ ok: 1 }) : da({ error: 'clave' }, 403);
      }
      return da({ error: 'no' }, 404);
    } catch (e) { console.error(e); return da({ error: 'servidor' }, 500); }
  }
};
