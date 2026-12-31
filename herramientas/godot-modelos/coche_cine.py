# Imágenes de un coche vistas desde arriba, calculadas con calidad de cine (Blender Cycles), para la vista del juego.
# El coche se queda quieto y el sol y el cielo giran a su alrededor: una imagen por cada rumbo, más una con cielo cubierto.
# De cada rumbo salen dos renders (pintura en negro, y color 1 en rojo con color 2 en verde) y con ellos se separa
# lo que no cambia (base) de la luz que recibe cada zona de pintura, para que el juego la tiña con los colores del equipo.
# Uso: python -I coche_cine.py coche.glb cielo.hdr salida_sin_extension [rumbos=32] [muestras=96] [pintura=1]
import bpy, sys, math, json, os, tempfile
import numpy as np
from mathutils import Vector

a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
src, hdr, out = a[0], a[1], a[2]
N = int(a[3]) if len(a) > 3 else 32
SPP = int(a[4]) if len(a) > 4 else 96
PAINT = (a[5] != '0') if len(a) > 5 else True
FW = 448                       # ancho de cada imagen en píxeles
ELEV = math.radians(47.9)      # altura del sol, la misma que en el juego
SUN_U = 0.595                  # dónde está el sol en la imagen del cielo
GAIN = 5.0                     # las imágenes se guardan divididas entre esto (el juego lo vuelve a multiplicar)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
meshes = [o for o in sc.objects if o.type == 'MESH']
pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
mn = Vector([min(p[i] for p in pts) for i in range(3)])
mx = Vector([max(p[i] for p in pts) for i in range(3)])
L, W, H = mx.x - mn.x, mx.y - mn.y, mx.z - mn.z
mar = H / math.tan(ELEV) * 1.05 + 0.04 * L
fw, fh = L + 2 * mar, W + 2 * mar
FH = int(math.ceil(FW * fh / fw / 4) * 4)
fh = fw * FH / FW

# --- pintura: la misma regla que el material del juego (zonas blancas sin color = pintura del equipo)
C1 = C2 = None
for m in bpy.data.materials:
    if not m.use_nodes or not PAINT or m.name.split('.')[0] != 'carroceria':
        continue
    nt = m.node_tree
    N_ = nt.nodes
    lk = nt.links
    bsdf = next(n for n in N_ if n.type == 'BSDF_PRINCIPLED')
    tex = bsdf.inputs['Base Color'].links[0].from_socket

    def math_(op, x, y=None, clamp=False):
        n = N_.new('ShaderNodeMath'); n.operation = op; n.use_clamp = clamp
        for i, v in enumerate([x, y]):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: lk.new(v, n.inputs[i])
        return n.outputs[0]

    def smooth(x, e0, e1):
        n = N_.new('ShaderNodeMapRange'); n.interpolation_type = 'SMOOTHSTEP'
        lk.new(x, n.inputs['Value']); n.inputs['From Min'].default_value = e0; n.inputs['From Max'].default_value = e1
        return n.outputs[0]

    bw = N_.new('ShaderNodeRGBToBW'); lk.new(tex, bw.inputs[0]); lum = bw.outputs[0]
    sep = N_.new('ShaderNodeSeparateColor'); lk.new(tex, sep.inputs[0])
    r, g, b = sep.outputs[0], sep.outputs[1], sep.outputs[2]
    sat = math_('SUBTRACT', math_('MAXIMUM', r, math_('MAXIMUM', g, b)), math_('MINIMUM', r, math_('MINIMUM', g, b)))
    pm = math_('MULTIPLY', smooth(lum, 0.22, 0.5), math_('SUBTRACT', 1.0, smooth(sat, 0.06, 0.16)))
    tc = N_.new('ShaderNodeTexCoord'); xyz = N_.new('ShaderNodeSeparateXYZ'); lk.new(tc.outputs['Object'], xyz.inputs[0])
    x, y, z = xyz.outputs[0], xyz.outputs[1], xyz.outputs[2]
    stripe = math_('MULTIPLY', math_('MULTIPLY', math_('LESS_THAN', math_('ABSOLUTE', y), 0.035), math_('LESS_THAN', x, 0.7)), math_('GREATER_THAN', z, 0.0))
    wing = math_('MULTIPLY', math_('MAXIMUM', math_('LESS_THAN', x, -0.82), math_('GREATER_THAN', x, 0.82)), 0.85)
    s = math_('MAXIMUM', stripe, wing)
    k = math_('MINIMUM', math_('MAXIMUM', math_('DIVIDE', lum, 0.75), 0.35), 1.15)
    C1 = N_.new('ShaderNodeRGB'); C2 = N_.new('ShaderNodeRGB')
    mixc = N_.new('ShaderNodeMix'); mixc.data_type = 'RGBA'
    lk.new(s, mixc.inputs[0]); lk.new(C1.outputs[0], mixc.inputs[6]); lk.new(C2.outputs[0], mixc.inputs[7])
    sclk = N_.new('ShaderNodeMix'); sclk.data_type = 'RGBA'; sclk.blend_type = 'MULTIPLY'; sclk.inputs[0].default_value = 1.0
    lk.new(mixc.outputs[2], sclk.inputs[6]); lk.new(k, sclk.inputs[7])
    fin = N_.new('ShaderNodeMix'); fin.data_type = 'RGBA'
    lk.new(pm, fin.inputs[0]); lk.new(tex, fin.inputs[6]); lk.new(sclk.outputs[2], fin.inputs[7])
    lk.new(fin.outputs[2], bsdf.inputs['Base Color'])
    for nm, val in (('Roughness', 0.28), ('Metallic', 0.0)):
        i = bsdf.inputs[nm]
        orig = i.links[0].from_socket if i.links else i.default_value
        keep = math_('MULTIPLY', orig, math_('SUBTRACT', 1.0, pm))
        lk.new(math_('ADD', keep, math_('MULTIPLY', pm, val)), i)
    lk.new(pm, bsdf.inputs['Coat Weight']); bsdf.inputs['Coat Roughness'].default_value = 0.05

# --- suelo que solo recoge la sombra
bpy.ops.mesh.primitive_plane_add(size=60, location=((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
pl = bpy.context.object
pl.is_shadow_catcher = True
gm = bpy.data.materials.new('suelo'); gm.use_nodes = True
gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.09, 0.09, 0.095, 1)
gm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.85
pl.data.materials.append(gm)

# --- cielo y sol
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
wn, wl = w.node_tree.nodes, w.node_tree.links
bg = wn['Background']
env = wn.new('ShaderNodeTexEnvironment'); env.image = bpy.data.images.load(hdr)
mp = wn.new('ShaderNodeMapping'); tcw = wn.new('ShaderNodeTexCoord')
wl.new(tcw.outputs['Generated'], mp.inputs[0]); wl.new(mp.outputs[0], env.inputs[0]); wl.new(env.outputs[0], bg.inputs[0])
bg.inputs[1].default_value = 0.8
sun = bpy.data.lights.new('sol', 'SUN'); sun.energy = 3.2 * math.pi; sun.color = (1.0, 0.94, 0.84); sun.angle = math.radians(1.2)
so = bpy.data.objects.new('sol', sun); sc.collection.objects.link(so)
HDR_AZ = 2 * math.pi - (SUN_U - 0.5) * 2 * math.pi      # rumbo del sol dentro de la imagen del cielo


def light(az, overcast=False):
    if overcast:
        if env.outputs[0].links: wl.remove(env.outputs[0].links[0])
        bg.inputs[0].default_value = (0.62, 0.66, 0.72, 1); bg.inputs[1].default_value = 1.0
        so.hide_render = True
        return
    d = Vector((math.cos(az) * math.cos(ELEV), math.sin(az) * math.cos(ELEV), math.sin(ELEV)))
    so.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    mp.inputs['Rotation'].default_value = (0, 0, -(az - HDR_AZ))


cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = fw
co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
co.location = ((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mx.z + 5)
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = SPP
sc.cycles.use_denoising = False; sc.cycles.use_adaptive_sampling = False
sc.cycles.max_bounces = 4; sc.cycles.sample_clamp_indirect = 8.0; sc.cycles.pixel_filter_type = 'BLACKMAN_HARRIS'
sc.render.use_persistent_data = True
sc.render.resolution_x = FW; sc.render.resolution_y = FH; sc.render.resolution_percentage = 100
sc.render.film_transparent = True
sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_mode = 'RGBA'; sc.render.image_settings.color_depth = '32'
tmp = os.path.join(tempfile.mkdtemp(), 'tmp.exr')


def shot(c1, c2):
    if C1:
        C1.outputs[0].default_value = (c1, 0, 0, 1); C2.outputs[0].default_value = (0, c2, 0, 1)
    sc.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(tmp)
    px = np.array(im.pixels[:], dtype=np.float32).reshape(FH, FW, 4)[::-1].copy()
    bpy.data.images.remove(im)
    return px


def srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(x, 1 / 2.4) - 0.055)


cols = int(math.ceil(math.sqrt(N + 1)))
rows = int(math.ceil((N + 1) / cols))
A = np.zeros((rows * FH, cols * FW, 4), np.float32)
B = np.zeros((rows * FH, cols * FW, 3), np.float32)
for i in range(N + 1):
    light(i * 2 * math.pi / N, i == N)
    r0 = shot(0, 0)
    y0, x0 = (i // cols) * FH, (i % cols) * FW
    A[y0:y0 + FH, x0:x0 + FW, :3] = srgb(r0[..., :3] / GAIN)
    A[y0:y0 + FH, x0:x0 + FW, 3] = np.clip(r0[..., 3], 0, 1)
    if C1:
        # color 1 en rojo puro y color 2 en verde puro: un solo render más separa la luz de las dos zonas
        d = np.maximum(shot(1, 1)[..., :3] - r0[..., :3], 0)
        B[y0:y0 + FH, x0:x0 + FW, 0] = srgb(d[..., 0] / GAIN)
        B[y0:y0 + FH, x0:x0 + FW, 1] = srgb(d[..., 1] / GAIN)
    print('RUMBO', i, flush=True)


def save(arr, path):
    h, w_, c = arr.shape
    im = bpy.data.images.new('o', w_, h, alpha=(c == 4))
    full = np.ones((h, w_, 4), np.float32); full[..., :c] = arr
    im.colorspace_settings.name = 'Non-Color'
    im.pixels.foreach_set(full[::-1].ravel())
    s = bpy.data.scenes.new('s'); s.view_settings.view_transform = 'Raw'
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA' if c == 4 else 'RGB'
    s.render.image_settings.compression = 90
    im.save_render(path, scene=s)


save(A, out + '_a.png')
if C1:
    save(B, out + '_b.png')
os.remove(tmp)
json.dump({'n': N, 'cols': cols, 'rows': rows, 'fw': fw / L, 'fh': fh / L, 'gain': GAIN, 'paint': bool(C1),
           'cx': (mn.x + mx.x) / 2 / L, 'cz': -(mn.y + mx.y) / 2 / L, 'h': H / L, 'L': L}, open(out + '.json', 'w'))
print('HECHO', out, FW, FH, cols, rows, 'L', L, 'W', W, 'H', H)
