# Piloto con detalle (m3d/gente/piloto-0.glb): mono simulado con su mapa de pliegues, cuello, botas, manos, gorra de seis paneles y casco.
# Uso: python piloto.py <carpeta mpfb2> <tela.blend> <salida.glb> <mapa de pliegues.png>
import sys,os
a=sys.argv[-4:];AQ=os.path.dirname(os.path.abspath(__file__));full=open(os.path.join(AQ,'..','persona.py')).read();src=full.split('# ---- mono')[0]
sys.argv=['x',a[0],a[2],'0'];exec(src);OUTP=a[2];MAPA=a[3]
import time;t0=time.time()
with bpy.data.libraries.load(a[1]) as (de,ha):ha.objects=['traje']
hi=ha.objects[0];bpy.context.collection.objects.link(hi);hi.name='alto'
import bmesh
# cuello: se corta la tela por un plano inclinado (más alto detrás) y se cose una tirilla
ZC=lambda y:1.526+0.25*(y-0.02)
def corta(o):
    bm=bmesh.new();bm.from_mesh(o.data);n=Vector((0,-0.25,1)).normalized();bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=Vector((0,0.02,1.538)),plane_no=n,clear_outer=True);bm.to_mesh(o.data);bm.free()
corta(hi)
lo=hi.copy();lo.data=hi.data.copy();lo.name='traje';bpy.context.collection.objects.link(lo);aplica(lo,'DECIMATE',ratio=9500/max(1,sum(len(p.vertices)-2 for p in lo.data.polygons)))
pesaCerca(lo,k=8)
# coordenadas de textura y horneado de pliegues y sombra de contacto
bpy.ops.object.select_all(action='DESELECT');lo.select_set(True);bpy.context.view_layer.objects.active=lo;bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=0.006);bpy.ops.object.mode_set(mode='OBJECT')
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.device='CPU';sc.cycles.samples=24;NT=1024
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.shade_smooth();bpy.ops.object.select_all(action='DESELECT')
def horno(tipo,nom):
    im=bpy.data.images.new(nom,NT,NT,float_buffer=False);im.colorspace_settings.name='Non-Color';mt=bpy.data.materials.new(nom);mt.use_nodes=True;nd=mt.node_tree.nodes.new('ShaderNodeTexImage');nd.image=im;mt.node_tree.nodes.active=nd;lo.data.materials.clear();lo.data.materials.append(mt)
    hi.select_set(True);lo.select_set(True);bpy.context.view_layer.objects.active=lo;k=dict(type=tipo,use_selected_to_active=True,cage_extrusion=0.012,max_ray_distance=0.03,margin=8)
    if tipo=='NORMAL':k['normal_space']='TANGENT'
    bpy.ops.object.bake(**k);return np.array(im.pixels[:]).reshape(NT,NT,4)[::-1]
n=horno('NORMAL','n');print('normales',round(time.time()-t0));ao=horno('AO','ao');print('sombra',round(time.time()-t0))
from PIL import Image
q=np.stack([n[:,:,0],n[:,:,1],ao[:,:,0]],2);Image.fromarray((np.clip(q,0,1)*255).astype('uint8')).save(MAPA)
lo.data.materials.clear();bpy.data.objects.remove(hi)
# el resto sale del constructor de siempre: botas, manos, cabeza (solo para medir) y casco
NIV=0;resto=full.split('# ---- botas')[1].split('# ---- simplifica')[0];nm={b:i for i,b in enumerate(nb)};exec('# ---- botas'+resto)
for k in ('gorra','visera_gorra','pelo','ojos'):bpy.data.objects.remove(bpy.data.objects[k])
cabo=bpy.data.objects['cabeza']
# tirilla del cuello, pegada a la piel
from mathutils.bvhtree import BVHTree
dg=bpy.context.evaluated_depsgraph_get();bv=BVHTree.FromObject(cabo,dg);nu=56;R=[]
ej=lambda z:Vector((0,0.022-0.10*(z-1.52),z))
for i in range(nu):
    an=i/nu*2*math.pi;d=Vector((math.cos(an),math.sin(an),0));fila=[]
    for dz,ex in ((-0.018,0.014),(-0.006,0.0195),(0.010,0.0180),(0.026,0.0150),(0.0295,0.0125),(0.028,0.0085),(0.004,0.0065)):
        y=0.02+d.y*0.07;z=ZC(y)+dz+0.012*max(0,-d.y)*-1;p=ej(z);h=bv.ray_cast(p+d*0.30,-d,0.32);r=(h[0]-p).length if h[0] else 0.06;fila.append(p+d*(min(r,0.105)+ex))
    R.append(fila)
for j in range(7):        # contorno suave
    for _ in range(6):
        L=[(R[i][j]-ej(R[i][j].z)).length for i in range(nu)];L=[(L[i-1]+2*L[i]+L[(i+1)%nu])/4 for i in range(nu)]
        for i in range(nu):
            c=ej(R[i][j].z);R[i][j]=c+(R[i][j]-c).normalized()*L[i]
# el borde de abajo se posa sobre la tela, por fuera, para que la costura quede limpia
bt=BVHTree.FromObject(lo,dg)
for _ in range(3):
    for j,al in ((0,0.0022),(1,0.0048),(2,0.0050)):
        for i in range(nu):
            h=bt.find_nearest(R[i][j],0.06)
            if h[0] is None or (j==2 and h[0].z-ZC(h[0].y)>0.011):continue
            n=h[1];s_=(R[i][j]-h[0]).dot(n)
            if j==0 or s_<al:R[i][j]=h[0]+n*al
        L=[R[i][j].copy() for i in range(nu)]
        for i in range(nu):R[i][j]=(L[i-1]+2*L[i]+L[(i+1)%nu])/4
P=[p for f in R for p in f];FF=[]
for i in range(nu):
    for j in range(6):q=(i+1)%nu;FF.append((i*7+j,q*7+j,q*7+j+1,i*7+j+1))
cu=deNP('cuello',P,FF);pesaCerca(cu,k=6)
# gorra de seis paneles con la frontal alta y visera curva
A=anc+0.0045;B=lar+0.006;zr=cen.z+0.026;nu,nv=48,14;P=[];FF=[]
for j in range(nv+1):
    t=j/nv
    for i in range(nu):
        an=i/nu*2*math.pi;fr=max(0,-math.sin(an));ph=j/nv*math.pi/2;r=max(0,math.cos(ph))**0.66 if j<nv else 0;t=math.sin(ph)**1.08;H=0.090+0.006*fr
        rib=1-0.010*math.exp(-((((an/(math.pi/3)+0.5)%1)-0.5)/0.05)**2)*math.sin(min(1,t*1.4)*math.pi)
        z=zr+0.006*fr-0.020*max(0,math.sin(an))+t*H*(1 if j<nv else 1);P.append((cen.x+math.cos(an)*A*r*rib,cen.y+0.004+(math.sin(an)*B*r-0.010*fr*math.sin(t*math.pi)*0.8)*rib+0.012*t*t,z if j<nv else zr+0.0925))
for j in range(nv):
    for i in range(nu):q=(i+1)%nu;FF.append((j*nu+i,j*nu+q,(j+1)*nu+q,(j+1)*nu+i))
# dobladillo por dentro
b0=len(P)
for i in range(nu):x,y,z=P[i];P.append((cen.x+(x-cen.x)*0.955,cen.y+(y-cen.y)*0.955,z+0.004))
for i in range(nu):q=(i+1)%nu;FF.append((b0+i,b0+q,q,i))
go=deNP('gorra',P,FF);bm=bmesh.new();bm.from_mesh(go.data);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=0.0004);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(go.data);bm.free()
bt=bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=6,radius=0.008,location=(cen.x,cen.y+0.016,zr+0.0925));bo=bpy.context.object;bo.scale=(1,1,0.55);bpy.ops.object.transform_apply(scale=True,location=True);bpy.ops.object.select_all(action='DESELECT');bo.select_set(True);go.select_set(True);bpy.context.view_layer.objects.active=go;bpy.ops.object.join();rigida(go)
P=[];FF=[];mu,mv=26,9
for j in range(mv+1):
    for i in range(mu+1):
        u=(i/mu-0.5)*2;an=math.pi*1.5+u*1.12;k=j/mv;bx=cen.x+math.cos(an)*A;by=cen.y+0.004+math.sin(an)*B-0.0;lg=0.076*(1-abs(u)**2.6)**0.5;zf=zr+0.006*max(0,-math.sin(an))+0.003
        P.append((bx*(1+0.03*k*(1-abs(u))),by-lg*k,zf-0.002*k-0.008*k*k-0.012*abs(u)**2*k**0.8))
for j in range(mv):
    for i in range(mu):c=j*(mu+1)+i;FF.append((c,c+mu+1,c+mu+2,c+1))
vi=deNP('visera_gorra',P,FF);aplica(vi,'SOLIDIFY',thickness=0.0034,offset=1);rigida(vi)
bpy.data.objects.remove(cabo)
for q in list(bpy.data.objects):
    if q.type=='MESH':print(q.name,len(q.data.polygons),[round(x,3) for x in q.dimensions])
for n,k in {'manos':0.8,'casco':0.8}.items():aplica(bpy.data.objects[n],'DECIMATE',ratio=k)
exec('# ---- esqueleto'+full.split('# ---- esqueleto')[1].replace('filepath=OUT','filepath=OUTP'))
print('listo',round(time.time()-t0))
