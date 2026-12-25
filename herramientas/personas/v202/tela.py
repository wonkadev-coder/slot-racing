# Mono ignífugo con pliegues de verdad: se simula la tela sobre el cuerpo (con algo de tela de más, sujeta en cuello, cintura, muñecas y tobillos) y se guarda en un .blend.
# Uso: python tela.py <carpeta mpfb2> <salida.blend>
import sys,os
A0=sys.argv[-2:];src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','persona.py')).read().split('# ---- mono')[0]
sys.argv=['x',A0[0],'x','0'];exec(src)
import time
mono=[f for f in body if all(wh[v]<0.5 and wm[v]<0.62 and wp[v]<0.6 for v in F[f][0]) and Z(f)[2]<1.565+0.25*(Z(f)[1]-0.02)]
# cuerpo que hace de tope
cu=malla('cuerpo',[f for f in body if not all(wm[v]>0.5 for v in F[f][0])]);aplica(cu,'SMOOTH',factor=0.5,iterations=6);m=cu.modifiers.new('c','COLLISION');cu.collision.thickness_outer=0.004;cu.collision.cloth_friction=8
o=malla('traje',mono);o.vertex_groups.clear();aplica(o,'SMOOTH',factor=0.5,iterations=14);me=o.data
g=o.vertex_groups.new(name='_t')
for v in me.vertices:
    if abs(v.co.x)<0.2 and 0.98<v.co.z<1.50:g.add([v.index],1.0,'REPLACE')
aplica(o,'SMOOTH',factor=0.5,iterations=50,vertex_group='_t');o.vertex_groups.clear()
aplica(o,'SUBSURF',levels=2)
nm={b:i for i,b in enumerate(nb)};J={b:Vector(junta(rig[b]['head'])) for b in nb}
N=[v.normal.copy() for v in me.vertices]
def cerca(c,k):return (c-J[k]).length
for i,v in enumerate(me.vertices):
    c=v.co;ax=abs(c.x);h=0.030 if c.z<0.9 else 0.026 if ax<0.22 else 0.024
    cin=math.exp(-((c.z-0.985)/0.035)**2)*(ax<0.25);h=h*(1-cin)+0.013*cin
    for s in 'lr':
        t=(c-J['hand_'+s]).length;q=math.exp(-(t/0.065)**2);h=h*(1-q)+0.007*q
        t=c.z-0.10;q=math.exp(-(t/0.05)**2);h=h*(1-q)+0.018*q
    q=math.exp(-((c.z-1.535)/0.03)**2)*(ax<0.12);h=h*(1-q)+0.009*q
    v.co=c+N[i]*h
pin=o.vertex_groups.new(name='sujeta')
borde=set();ec={}
for p in me.polygons:
    for e in p.edge_keys:ec[e]=ec.get(e,0)+1
for e,k in ec.items():
    if k==1:borde|=set(e)
BB=[me.vertices[i].co.copy() for i in borde]
from mathutils.kdtree import KDTree
kd=KDTree(len(BB))
for i,b in enumerate(BB):kd.insert(b,i)
kd.balance()
c0=lambda c:abs(c.x)>0.3
for v in me.vertices:
    d=kd.find(v.co)[2];r0=0.034 if c0(v.co) else 0.022;w=1.0 if d<r0 else max(0,1-(d-r0)/0.02);c=v.co;b=1.0 if abs(c.z-0.985)<0.018 and abs(c.x)<0.25 else 0;w=max(w,b)
    if w>0:pin.add([v.index],w,'REPLACE')
m=o.modifiers.new('tela','CLOTH');s=m.settings;s.quality=6;s.mass=0.32;s.tension_stiffness=12;s.compression_stiffness=8;s.shear_stiffness=4;s.bending_stiffness=0.35;s.tension_damping=6;s.compression_damping=6;s.shear_damping=5;s.bending_damping=0.6;s.air_damping=2.5;s.vertex_group_mass='sujeta';s.pin_stiffness=1;s.shrink_min=-0.055;s.shrink_max=-0.055;s.time_scale=0.8
m.collision_settings.use_collision=True;m.collision_settings.distance_min=0.004;m.collision_settings.collision_quality=3;m.collision_settings.use_self_collision=False
sc=bpy.context.scene;FR=40;sc.frame_start=1;sc.frame_end=FR;m.point_cache.frame_end=FR;t0=time.time()
for f in range(1,FR+1):
    sc.frame_set(f)
    if f%10==0:print('fotograma',f,round(time.time()-t0,1),flush=True)
dg=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dg);nu=bpy.data.meshes.new_from_object(ev);o.modifiers.clear();o.data=nu;aplica(o,'SMOOTH',factor=0.45,iterations=3);print('puntos',len(nu.vertices))
bpy.data.objects.remove(cu);bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(A0[1]))
