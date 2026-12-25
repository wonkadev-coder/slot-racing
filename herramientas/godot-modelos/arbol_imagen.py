# imagen de un árbol (vista lateral, fondo transparente) para usarla en planos cruzados dentro del juego
# Uso: python -I arbol_imagen.py arbol.glb salida.png  (usa el modelo original, sin simplificar)
import bpy,sys,math
from mathutils import Vector
src,out=sys.argv[-2],sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]
bb=[o.matrix_world@Vector(c) for c in o.bound_box]
mn=Vector([min(v[i] for v in bb) for i in range(3)]);mx=Vector([max(v[i] for v in bb) for i in range(3)])
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=48;sc.cycles.device='CPU'
H=mx.z-mn.z;Wd=max(mx.x-mn.x,mx.y-mn.y);S=max(H,Wd)
sc.render.resolution_x=int(1024*Wd/S/0.98);sc.render.resolution_y=int(1024*H/S/0.98);sc.render.film_transparent=True
sc.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;bg=w.node_tree.nodes['Background'];bg.inputs[0].default_value=(0.75,0.82,0.95,1);bg.inputs[1].default_value=0.9
l=bpy.data.lights.new('s','SUN');l.energy=2.2;l.angle=0.3;lo=bpy.data.objects.new('s',l);sc.collection.objects.link(lo);lo.rotation_euler=(0.6,0,-0.4)
cam=bpy.data.cameras.new('c');cam.type='ORTHO';cam.ortho_scale=max(H,Wd)/0.98;co=bpy.data.objects.new('c',cam);sc.collection.objects.link(co);sc.camera=co
c=(mn+mx)/2;co.location=(c.x,mn.y-5,c.z);co.rotation_euler=(math.pi/2,0,0)
sc.render.filepath=out;bpy.ops.render.render(write_still=True)
print('RES',out,'H',round(H,3),'W',round(Wd,3),sc.render.resolution_x,sc.render.resolution_y)
