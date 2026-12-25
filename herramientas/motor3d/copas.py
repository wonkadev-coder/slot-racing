# Junta lo que saca arbol_cenital.py: textura de color con transparencia, textura de relieve y rejilla de alturas de cada copa.
# Uso: python copas.py carpeta_con_npz ../../m3d/entorno
import sys, json, os
import numpy as np
from PIL import Image
D, O = sys.argv[1:3]; N = 25; J = {}
srgb = lambda x: np.where(x <= .0031308, x * 12.92, 1.055 * np.clip(x, 1e-6, 1) ** (1 / 2.4) - .055)
def caja(x, r):                          # media en un cuadrado de lado 2r+1, con sumas acumuladas
    q = np.pad(x.astype(np.float64), r + 1, mode='edge').cumsum(0).cumsum(1); k = 2 * r + 1; n = x.shape[0]
    return ((q[k:k + n, k:k + n] - q[:n, k:k + n] - q[k:k + n, :n] + q[:n, :n]) / k / k).astype(np.float32)
def rellena(c, a):                       # extiende el color por los huecos para que no salgan bordes negros
    c = c * a[..., None]; out = c.copy(); ow = a.copy()
    for r in (2, 6, 18, 60, 150):
        bw = caja(a, r); v = np.stack([caja(c[..., i], r) for i in range(3)], -1) / np.maximum(bw, 1e-4)[..., None]; ok = bw > 1e-3
        out = np.where(ok[..., None], out + v * np.clip(1 - ow, 0, 1)[..., None], out); ow = np.where(ok, 1, ow)
    return out
for n in ('arbol', 'pino', 'pinonero'):
    f = os.path.join(D, n + '.npz')
    if not os.path.exists(f): continue
    z = np.load(f); a = np.clip(z['luz'][..., 3], 0, 1); sa = np.maximum(a, .02)[..., None]
    luz, alb = z['luz'][..., :3] / sa, z['color'][..., :3] / np.maximum(np.clip(z['color'][..., 3], 0, 1), .02)[..., None]
    c = np.clip(alb * .35 + luz * .75, 0, 1); m = c[a > .5].mean(); c = np.clip(c * max(1, .055 / m), 0, 1);   # las coníferas salen casi negras: se aclaran
    c = rellena(c, a)
    nm = rellena(np.clip(z['normal'][..., :3] / np.maximum(np.clip(z['normal'][..., 3], 0, 1), .02)[..., None], 0, 1), a) * 2 - 1
    nm[..., 2] = np.abs(nm[..., 2]); nm /= np.maximum(np.linalg.norm(nm, axis=-1, keepdims=True), 1e-3)
    h = rellena(np.clip(z['alt'][..., :3] / np.maximum(np.clip(z['alt'][..., 3], 0, 1), .02)[..., None], 0, 1), a)[..., 2]
    hb = caja(h, 9)
    # la copa se redondea: el relieve fino sale de las hojas y el volumen grande, de la altura
    gy, gx = np.gradient(caja(hb, 16)); k = c.shape[0] * float(z['H'] / z['W'])
    g = np.stack([-gx * k, gy * k, np.ones_like(gx)], -1); g /= np.linalg.norm(g, axis=-1, keepdims=True)
    nm = nm * .55 + g * .8; nm /= np.linalg.norm(nm, axis=-1, keepdims=True)
    S = 512; P = lambda x: (np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)
    im = Image.fromarray(np.dstack([P(srgb(np.clip(c, 0, 1))), P(a)]), 'RGBA').resize((S, S), Image.LANCZOS); im.save(f'{O}/{n}-copa.webp', quality=86, method=6, exact=True)
    Image.fromarray(P(nm * .5 + .5)).resize((S, S), Image.LANCZOS).save(f'{O}/{n}-copa-n.webp', quality=82, method=6)
    i = np.linspace(0, c.shape[0] - 1, N).round().astype(int)
    J[n] = {'n': N, 'alto': round(float(z['H'] / z['W']), 3), 'h': [round(float(v), 3) for v in hb[np.ix_(i, i)].ravel()]}
    print(n, J[n]['alto'], 'media', (c[a > .5]).mean(0).round(3), 'cubre', a.mean().round(2), hb[a > .5].min().round(2), hb.max().round(2))
p = f'{O}/copas.json'
if os.path.exists(p): J = {**json.load(open(p)), **J}
json.dump(J, open(p, 'w'), separators=(',', ':'))
