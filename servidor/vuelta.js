// Lee y comprueba la grabación de una vuelta. Mismo formato que VUE en index.html: diez muestras por segundo, distancia recorrida y sitio en el ancho de la pista.
export function abre(g) {
  try {
    const t = atob(g), s = [], l = []; let i = 0, a = 0, d = 0, m = 0;
    const v = () => { let z = 0, k = 0, x; do { x = t.charCodeAt(i++); if (x !== x || k > 28) throw 0; z |= (x & 127) << k; k += 7; } while (x > 127); return z & 1 ? -(z + 1) / 2 : z / 2; };
    while (i < t.length) { d += v(); a += d; s.push(a / 8); m += v(); l.push(m / 4); }
    return { s, l };
  } catch (e) { return null; }
}
// Devuelve '' si la vuelta es creíble o el motivo si no. P = pistas.json[clave]: l largo, v punta, m tiempo mínimo (ms), a ancho y t velocidad máxima posible en cada trozo de la pista.
// Frena los tiempos inventados y las grabaciones aceleradas; no puede detectar a un robot que conduzca bien.
export function revisa(P, ms, g) {
  if (!P) return 'pista';
  if (!Number.isInteger(ms) || ms < P.m || ms > 600000) return 'tiempo';
  if (typeof g !== 'string' || g.length > 20000 || !/^[A-Za-z0-9+/]+=*$/.test(g)) return 'grabacion';
  const V = abre(g); if (!V) return 'grabacion';
  const { s, l } = V, n = s.length, N = P.t.length, h = 0.1;
  if (n !== Math.floor(ms / 100) + 1 || Math.abs(s[0]) > 2) return 'duracion';
  const fin = P.l - s[n - 1]; if (fin < -2 || fin > P.v * 0.13) return 'meta';
  let v0 = null;
  for (let i = 1; i < n; i++) {
    const v = (s[i] - s[i - 1]) / h; if (v < -3 || v > P.v * 1.2) return 'velocidad';
    if (Math.abs(l[i]) > P.a || Math.abs(l[i] - l[i - 1]) / h > P.v * 0.8) return 'carril';
    const z = x => Math.min(N - 1, Math.max(0, Math.floor(x / P.l * N))), b = z(s[i]); let q = 0; for (let j = z(s[i - 1]); j <= b; j++) q = Math.max(q, P.t[j]); if (v > q * 1.04) return 'curva';
    if (v0 != null && v - v0 > P.v * 0.2) return 'aceleracion'; v0 = v;
  }
  // el último trozo, hasta la meta, tiene que hacerse a una velocidad parecida
  const r = ms / 1000 - (n - 1) * h; if (r > 0.02 && fin / r > P.v * 1.35) return 'meta';
  return '';
}
const limpio = x => x.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/0/g, 'o').replace(/[1!|]/g, 'i').replace(/3/g, 'e').replace(/4/g, 'a').replace(/[5$]/g, 's').replace(/[^a-z]/g, '');
const VETO = ['puta', 'puto', 'mierda', 'cabron', 'gilipoll', 'maricon', 'polla', 'follar', 'violador', 'nazi', 'hitler', 'fuck', 'shit', 'bitch', 'cunt', 'nigger', 'nigga', 'faggot', 'whore', 'rapist', 'porn'];
export function apodo(x) {
  const n = String(x || '').normalize('NFC').replace(/[^\p{L}\p{N} _.-]/gu, '').replace(/\s+/g, ' ').trim().slice(0, 14).trim();
  if (n.length < 3) return ''; const q = limpio(n); return VETO.some(v => q.includes(v)) ? '' : n;
}
