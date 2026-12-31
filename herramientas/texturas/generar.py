# Texturas PBR del circuito para Godot (repetibles sin costuras): color, normal y rugosidad.
# Todo es procedural (ruido filtrado por FFT y celdas de Voronoi periódicas), sin fotos de terceros.
# Uso: python -I generar.py carpeta_salida [tamaño=1024]
import sys, os
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

OUT = sys.argv[1]
N = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
os.makedirs(OUT, exist_ok=True)
R = np.random.default_rng(2026)


def noise(f0, f1=None, n=N, seed=None):
    """ruido periódico con energía entre las frecuencias f0 y f1 (ciclos por textura), normalizado a 0..1"""
    r = np.random.default_rng(seed) if seed is not None else R
    k = np.fft.fftfreq(n) * n
    kx, ky = np.meshgrid(k, k)
    kr = np.hypot(kx, ky) + 1e-6
    f1 = f1 or f0 * 4
    amp = np.where((kr >= f0) & (kr <= f1), kr ** -1.0, 0.0)
    ph = r.normal(size=(n, n)) + 1j * r.normal(size=(n, n))
    a = np.real(np.fft.ifft2(ph * amp))
    a -= a.min()
    return a / a.max()


def voronoi(cells, n=N, seed=None):
    """distancia al punto más cercano (F1), al segundo (F2) e id de celda, con el borde periódico"""
    r = np.random.default_rng(seed)
    p = r.random((cells, 2)) * n
    t = cKDTree(p, boxsize=n)
    yy, xx = np.mgrid[0:n, 0:n]
    q = np.stack([xx.ravel() + 0.5, yy.ravel() + 0.5], 1) % n
    d, i = t.query(q, k=2)
    return d[:, 0].reshape(n, n), d[:, 1].reshape(n, n), i[:, 0].reshape(n, n)


def normal_map(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    nz = np.ones_like(h)
    l = np.sqrt(gx * gx + gy * gy + nz * nz)
    # convenio OpenGL (Godot): verde hacia arriba
    return np.stack([(-gx / l) * 0.5 + 0.5, (gy / l) * 0.5 + 0.5, (nz / l) * 0.5 + 0.5], -1)


def save(name, rgb_or_gray):
    a = np.clip(rgb_or_gray, 0, 1)
    img = Image.fromarray((a * 255 + 0.5).astype(np.uint8))
    img.save(os.path.join(OUT, name + ".png"), optimize=True)
    print("  ", name, img.size)


def srgb(c):
    return np.array(c, dtype=np.float32)


# ---------- asfalto: árido de varios tamaños en betún, con poros oscuros ----------
print("asfalto")
d1, d2, cid = voronoi(int(N * N / 55), seed=1)           # piedrecitas de 6-8 px
edge = np.clip((d2 - d1) / 2.2, 0, 1)                    # 0 en las juntas
stone_r = np.sqrt(N * N / 55 / np.pi)
stone = np.clip(1 - d1 / (stone_r * 0.95), 0, 1) ** 0.6  # cúpula de cada piedra
shade = np.random.default_rng(3).random(cid.max() + 1)[cid]   # cada piedra con su tono
big = noise(2, 10, seed=4)
mid = noise(20, 80, seed=5)
fine = noise(150, 512, seed=6)
pores = (noise(60, 300, seed=7) < 0.28).astype(np.float32) * (stone < 0.25)
h = stone * 0.8 * edge + fine * 0.15 - pores * 0.4
alb = 0.11 + 0.07 * shade * (stone > 0.05) + 0.05 * stone * shade + 0.04 * mid + 0.03 * big - 0.05 * pores
alb += (shade > 0.93) * stone * 0.16                     # algunas piedras claras (cuarzo)
tint = np.stack([alb * 1.0, alb * 1.0, alb * 1.04], -1)
save("asfalto_color", tint ** (1 / 2.2) * 1.0)
save("asfalto_normal", normal_map(h, 3.0))
# rugosidad: las piedras pulidas brillan un poco más que el betún
save("asfalto_rugosidad", 0.88 - 0.22 * stone * edge + 0.08 * fine + 0.1 * pores)

# ---------- hierba cortada: briznas y tréboles ----------
print("hierba")
n = N
yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
blades = np.zeros((n, n), np.float32)
r = np.random.default_rng(8)
cnt = int(n * n / 9)
px = r.integers(0, n, cnt)
py = r.integers(0, n, cnt)
ang = r.normal(0.0, 0.6, cnt)
ln = r.integers(4, 11, cnt)
val = r.random(cnt)
for s in range(11):
    m = ln > s
    x = (px[m] + np.round(np.sin(ang[m]) * s)).astype(int) % n
    y = (py[m] + np.round(np.cos(ang[m]) * s)).astype(int) % n
    blades[y, x] = np.maximum(blades[y, x], val[m] * (0.55 + 0.45 * s / 10))
soil = noise(30, 200, seed=9)
patch = noise(2, 8, seed=10)
h = blades * 0.9 + soil * 0.1
g = np.stack([0.06 + 0.10 * blades + 0.03 * patch, 0.13 + 0.22 * blades + 0.05 * patch, 0.035 + 0.05 * blades], -1)
dry = (patch > 0.62)[..., None] * (blades[..., None] > 0.6) * np.array([0.08, 0.05, 0.0])
g = g + dry
g = g * (0.75 + 0.35 * soil[..., None])
save("hierba_color", g ** (1 / 2.2))
save("hierba_normal", normal_map(h, 2.5))

# ---------- grava: cantos redondeados de colores tostados ----------
print("grava")
d1, d2, cid = voronoi(int(N * N / 130), seed=11)
rr = np.sqrt(N * N / 130 / np.pi)
# cada canto es una cúpula redonda dentro de su celda (hueco oscuro entre cantos)
rad = np.random.default_rng(14).uniform(0.55, 0.85, cid.max() + 1)[cid] * rr
pebble = np.clip(1 - (d1 / rad) ** 2, 0, 1) ** 0.45 * np.clip((d2 - d1) / 2.0, 0, 1)
tone = np.random.default_rng(12).random(cid.max() + 1)[cid][..., None]
warm = np.random.default_rng(13).random(cid.max() + 1)[cid][..., None]
col = srgb([0.50, 0.44, 0.35]) * (0.65 + 0.55 * tone) + srgb([0.06, 0.03, -0.01]) * (warm - 0.5)
col = col * (0.22 + 0.78 * pebble[..., None]) * (0.85 + 0.3 * noise(40, 300, seed=13)[..., None])
save("grava_color", np.clip(col, 0, 1) ** (1 / 2.2))
save("grava_normal", normal_map(pebble * 1.0, 6.0))

# ---------- hormigón (escapatorias, muros, bordillos) ----------
print("hormigon")
c = 0.5 + 0.12 * (noise(4, 30, seed=14) - 0.5) + 0.1 * (noise(80, 512, seed=15) - 0.5)
stains = noise(3, 12, seed=16)
c = c - 0.12 * np.clip(stains - 0.6, 0, 1) * 3
save("hormigon_color", np.stack([c, c * 0.99, c * 0.97], -1) ** (1 / 2.2) * 0.85)
save("hormigon_normal", normal_map(noise(100, 512, seed=17) * 0.6, 2.0))
print("hecho")
