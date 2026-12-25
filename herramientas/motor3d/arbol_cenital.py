# Árboles vistos desde arriba para el motor de la carrera: color con sombra propia, relieve (normales) y altura de la copa.
# Uso: python -I arbol_cenital.py modelo.glb salida_sin_extension   → salida.npz (color, alfa, normal, altura); los junta copas.py
import bpy, sys, os, tempfile, math
import numpy as np
from mathutils import Vector
src, out = sys.argv[-2:]
PX = 640
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
ms = [o for o in sc.objects if o.type == 'MESH']
pts = [o.matrix_world @ Vector(c) for o in ms for c in o.bound_box]
mn = [min(p[i] for p in pts) for i in range(3)]; mx = [max(p[i] for p in pts) for i in range(3)]
H = mx[2] - mn[2]; wd = max(mx[0] - mn[0], mx[1] - mn[1]) * 1.02
emis = []
for m in {s.material for o in ms for s in o.material_slots if s.material}:
    m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links
    p = next(x for x in n if x.type == 'BSDF_PRINCIPLED'); o = next(x for x in n if x.type == 'OUTPUT_MATERIAL')
    em = n.new('ShaderNodeEmission'); tr = n.new('ShaderNodeBsdfTransparent'); mi = n.new('ShaderNodeMixShader')
    a = p.inputs['Alpha']
    if a.is_linked: l.new(a.links[0].from_socket, mi.inputs[0])
    else: mi.inputs[0].default_value = a.default_value
    l.new(tr.outputs[0], mi.inputs[1]); l.new(em.outputs[0], mi.inputs[2]); l.new(mi.outputs[0], o.inputs['Surface'])
    ao = n.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = H * 0.16; ao.samples = 4
    b = p.inputs['Base Color']
    if b.is_linked: l.new(b.links[0].from_socket, ao.inputs['Color'])
    else: ao.inputs['Color'].default_value = b.default_value
    g = n.new('ShaderNodeNewGeometry')
    v = n.new('ShaderNodeVectorMath'); v.operation = 'MULTIPLY_ADD'; v.inputs[1].default_value = v.inputs[2].default_value = (.5, .5, .5)
    l.new(g.outputs['Normal'], v.inputs[0])
    q = n.new('ShaderNodeVectorMath'); q.operation = 'MULTIPLY_ADD'
    q.inputs[1].default_value = (0, 0, 1 / H); q.inputs[2].default_value = (0, 0, -mn[2] / H); l.new(g.outputs['Position'], q.inputs[0])
    emis.append((l, em, ao.outputs['Color'], v.outputs[0], q.outputs[0], b.links[0].from_socket if b.is_linked else None))
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = wd; cam.clip_end = H * 4
co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
co.location = ((mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2, mx[2] + H * .5)
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 0; sc.cycles.transparent_max_bounces = 24
sc.render.resolution_x = sc.render.resolution_y = PX; sc.render.film_transparent = True
sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_mode = 'RGBA'
res = {}
for k, i, spp in [('luz', 2, 48), ('normal', 3, 24), ('alt', 4, 16), ('color', 5, 24)]:
    for e in emis:
        if e[i] is not None: e[0].new(e[i], e[1].inputs['Color'])
    t = os.path.join(tempfile.mkdtemp(), 't.exr'); sc.render.filepath = t; sc.cycles.samples = spp
    bpy.ops.render.render(write_still=True); im = bpy.data.images.load(t)
    res[k] = np.array(im.pixels[:], np.float32).reshape(PX, PX, 4)[::-1].copy()
np.savez_compressed(out + '.npz', H=H, W=wd, **res); print('LISTO', src, H, wd, flush=True)
