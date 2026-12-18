# Árboles vistos desde arriba con su sombra, calculados con calidad de cine (Blender Cycles), para la vista del juego.
# El sol está en el mismo sitio que en el juego; cada árbol se renderiza girado 4 veces para que no se repitan.
# Uso: python -I arbol_cine.py cielo.hdr salida_sin_extension arbol.glb:9.5 pino.glb:15 pinonero.glb:13
import bpy, sys, math, json, os, tempfile
import numpy as np
from mathutils import Vector

a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
hdr, out, items = a[0], a[1], [x.rsplit(':', 1) for x in a[2:]]
PX, ROT, SPP, GAIN = 512, 4, 64, 5.0
ELEV = math.radians(47.9)
AZ = math.radians(90.0 - (0.595 - 0.5) * 360.0)    # rumbo del sol del juego, en los ejes de Blender
HDR_AZ = 2 * math.pi - (0.595 - 0.5) * 2 * math.pi
A = np.zeros((len(items) * PX, ROT * PX, 4), np.float32)
SH = np.zeros((len(items) * PX, ROT * PX), np.float32)
meta = []


def srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(x, 1 / 2.4) - 0.055)


for row, (src, hh) in enumerate(items):
    hh = float(hh)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    sc = bpy.context.scene
    ms = [o for o in sc.objects if o.type == 'MESH']
    pts = [o.matrix_world @ Vector(c) for o in ms for c in o.bound_box]
    mn = Vector([min(p[i] for p in pts) for i in range(3)]); mx = Vector([max(p[i] for p in pts) for i in range(3)])
    k = hh / (mx.z - mn.z)
    piv = bpy.data.objects.new('p', None); sc.collection.objects.link(piv)
    cx, cy = (mn.x + mx.x) / 2, (mn.y + mx.y) / 2
    for o in sc.objects:
        if o.parent is None and o is not piv:
            o.parent = piv
    piv.scale = (k, k, k); piv.location = (-cx * k, -cy * k, -mn.z * k)
    rot = bpy.data.objects.new('r', None); sc.collection.objects.link(rot); piv.parent = rot
    wd = max(mx.x - mn.x, mx.y - mn.y) * k * 1.12
    sh = hh / math.tan(ELEV)
    size = wd + sh
    off = Vector((-math.cos(AZ), -math.sin(AZ))) * sh * 0.5       # la sombra cae al lado contrario del sol
    bpy.ops.mesh.primitive_plane_add(size=300)
    pl = bpy.context.object; pl.is_shadow_catcher = True
    gm = bpy.data.materials.new('suelo'); gm.use_nodes = True
    gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.06, 0.12, 0.03, 1)
    pl.data.materials.append(gm)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    wn, wl = w.node_tree.nodes, w.node_tree.links
    env = wn.new('ShaderNodeTexEnvironment'); env.image = bpy.data.images.load(hdr)
    mp = wn.new('ShaderNodeMapping'); tcw = wn.new('ShaderNodeTexCoord')
    wl.new(tcw.outputs['Generated'], mp.inputs[0]); wl.new(mp.outputs[0], env.inputs[0]); wl.new(env.outputs[0], wn['Background'].inputs[0])
    wn['Background'].inputs[1].default_value = 0.8
    mp.inputs['Rotation'].default_value = (0, 0, -(AZ - HDR_AZ))
    sun = bpy.data.lights.new('sol', 'SUN'); sun.energy = 3.2 * math.pi; sun.color = (1.0, 0.94, 0.84); sun.angle = math.radians(1.2)
    so = bpy.data.objects.new('sol', sun); sc.collection.objects.link(so)
    d = Vector((math.cos(AZ) * math.cos(ELEV), math.sin(AZ) * math.cos(ELEV), math.sin(ELEV)))
    so.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = size
    co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
    co.location = (off.x, off.y, hh + 10)
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = SPP
    sc.cycles.use_denoising = False; sc.cycles.max_bounces = 4; sc.cycles.transparent_max_bounces = 16
    sc.render.resolution_x = PX; sc.render.resolution_y = PX; sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_mode = 'RGBA'
    tmp = os.path.join(tempfile.mkdtemp(), 'tmp.exr'); sc.render.filepath = tmp
    def shot():
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(tmp)
        px = np.array(im.pixels[:], dtype=np.float32).reshape(PX, PX, 4)[::-1].copy()
        bpy.data.images.remove(im)
        return px

    for r in range(ROT):
        rot.rotation_euler = (0, 0, r * math.pi / 2 + 0.4 * row)
        # 1) con el suelo recogiendo la sombra: la transparencia incluye la sombra
        pl.is_shadow_catcher = True; pl.visible_camera = True
        tot = shot()
        # 2) solo el árbol (el suelo sigue rebotando luz pero no se ve): su color y su silueta
        pl.is_shadow_catcher = False; pl.visible_camera = False
        tr = shot()
        ac = np.clip(tr[..., 3], 0, 1)
        ys, xs = slice(row * PX, (row + 1) * PX), slice(r * PX, (r + 1) * PX)
        A[ys, xs, :3] = srgb(tr[..., :3] / np.maximum(ac, 1e-3)[..., None] / GAIN)
        A[ys, xs, 3] = ac
        SH[ys, xs] = np.clip((np.clip(tot[..., 3], 0, 1) - ac) / np.maximum(1 - ac, 1e-3), 0, 1) * (ac < 0.98)
        print('ARBOL', row, r, flush=True)
    # tamaño del cuadro en metros y dónde queda el tronco dentro de él (en los ejes del juego: X igual, Z = -Y)
    meta.append({'size': size, 'ox': off.x, 'oz': -off.y, 'h': hh})

def save(arr, path, mode):
    h_, w_ = arr.shape[:2]
    full = np.ones((h_, w_, 4), np.float32)
    if arr.ndim == 2: full[..., :3] = arr[..., None]
    else: full[...] = arr
    im = bpy.data.images.new('o', w_, h_, alpha=True); im.colorspace_settings.name = 'Non-Color'
    im.pixels.foreach_set(full[::-1].ravel())
    s = bpy.data.scenes.new('s'); s.view_settings.view_transform = 'Raw'
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = mode
    im.save_render(path, scene=s)


save(A, out + '.png', 'RGBA')
save(SH, out + '_sombra.png', 'BW')
os.remove(tmp)
json.dump({'rot': ROT, 'gain': GAIN, 'kinds': meta}, open(out + '.json', 'w'))
print('HECHO', out)
