# Piloto y mecánico del juego a partir del cuerpo libre (CC0) de MakeHuman (mpfb2): mono ignífugo con pliegues, botas, manos, cabeza, pelo, gorra, gafas y casco.
# Uso: python persona.py <carpeta mpfb2> <salida.glb> <nivel 0|1>
import bpy,sys,json,gzip,math,os
import numpy as np
from mathutils import Vector,Matrix,noise
D,OUT,NIV=sys.argv[-3],sys.argv[-2],int(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
V=[];UV=[];F=[];G={};g=None
for l in open(D+'/3dobjs/base.obj'):
    p=l.split()
    if not p:continue
    if p[0]=='v':V.append([float(x) for x in p[1:4]])
    elif p[0]=='vt':UV.append([float(p[1]),float(p[2])])
    elif p[0]=='g':g=p[1];G.setdefault(g,[])
    elif p[0]=='f':
        q=[x.split('/') for x in p[1:]];F.append(([int(x[0])-1 for x in q],[int(x[1])-1 for x in q]));G[g].append(len(F)-1)
V=np.array(V)
def morf(n,k=1.0):
    for l in gzip.open(D+'/targets/macrodetails/'+n+'.target.gz','rt'):
        p=l.split()
        if len(p)==4 and p[0][0]!='#':V[int(p[0])]+=k*np.array([float(x) for x in p[1:]])
morf('caucasian-male-young');morf('universal-male-young-averagemuscle-averageweight')
V=np.stack([V[:,0],-V[:,2],V[:,1]],1)/10     # metros, z arriba, mira a -y
rig=json.load(open(D+'/rigs/standard/rig.game_engine.json'));W=json.load(open(D+'/rigs/standard/weights.game_engine.json'))['weights']
JV={k:sorted({v for f in G[k] for v in F[f][0]}) for k in G if k.startswith('joint')}
def junta(e):
    if e['strategy']=='CUBE':return V[JV[e['cube_name']]].mean(0)
    return V[e['vertex_indices']].mean(0)
suelo=min(V[v][2] for f in G['body'] for v in F[f][0]);V[:,2]-=suelo-0.022
nb=list(rig);pes=np.zeros((len(V),len(nb)))
for i,b in enumerate(nb):
    for v,w in W.get(b,[]):pes[v,i]+=w
pes/=np.maximum(pes.sum(1,keepdims=True),1e-6)
dom=pes.argmax(1);es=lambda *k:[i for i,b in enumerate(nb) if any(b.startswith(x) for x in k)]
H=es('head');NK=es('neck');MA=es('hand','index','middle','ring','pinky','thumb');PI_=es('foot','ball')
body=[f for f in G['body']]
suma=lambda I:pes[:,I].sum(1)
wh,wn,wm,wp=suma(H),suma(NK),suma(MA),suma(PI_)
Z=lambda f:np.mean([V[v] for v in F[f][0]],0)
def malla(nom,fs,desp=None,V2=None,uv=False):
    vs=sorted({v for f in fs for v in F[f][0]});ix={v:i for i,v in enumerate(vs)};me=bpy.data.meshes.new(nom);P=(V if V2 is None else V2)[vs]
    me.from_pydata(P.tolist(),[],[[ix[v] for v in F[f][0]] for f in fs]);me.update();o=bpy.data.objects.new(nom,me);bpy.context.collection.objects.link(o)
    if uv:
        u=me.uv_layers.new(name='UV');k=0
        for f in fs:
            for t in F[f][1]:u.data[k].uv=UV[t];k+=1
    pesar(o,pes[vs]);return o
def pesar(o,P):
    for i,b in enumerate(nb):
        q=np.nonzero(P[:,i]>0.004)[0]
        if len(q):
            vg=o.vertex_groups.get(b) or o.vertex_groups.new(name=b)
            for v in q:vg.add([int(v)],float(P[v,i]),'REPLACE')
def pesaCerca(o,k=6,solo=None):
    from mathutils.kdtree import KDTree
    I=[v for v in sorted({v for f in body for v in F[f][0]}) if solo is None or solo[v]];t=KDTree(len(I))
    for i,v in enumerate(I):t.insert(V[v],i)
    t.balance();P=np.zeros((len(o.data.vertices),len(nb)))
    for i,v in enumerate(o.data.vertices):
        s=0
        for c,j,d in t.find_n(v.co,k):q=1/(d+0.004);P[i]+=pes[I[j]]*q;s+=q
        P[i]/=s
    pesar(o,P)
def aplica(o,tipo,**k):
    m=o.modifiers.new('m',tipo)
    for a,b in k.items():setattr(m,a,b)
    bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='m')
# ---- mono: el cuerpo sin cabeza, manos ni pies, alisado y con holgura
mono=[f for f in body if all(wh[v]<0.5 and wn[v]<0.75 and wm[v]<0.62 and wp[v]<0.6 for v in F[f][0])]
o=malla('traje',mono);me=o.data
aplica(o,'SMOOTH',factor=0.5,iterations=10)
g=o.vertex_groups.new(name='_tronco')      # el pecho y la espalda, sin músculos marcados: es tela
for v in me.vertices:
    if abs(v.co.x)<0.2 and 0.98<v.co.z<1.46:g.add([v.index],1.0,'REPLACE')
aplica(o,'SMOOTH',factor=0.5,iterations=45,vertex_group='_tronco');o.vertex_groups.remove(o.vertex_groups['_tronco'])
vs=me.vertices;N=[v.normal.copy() for v in vs]
nm={b:i for i,b in enumerate(nb)};vsm=sorted({v for f in mono for v in F[f][0]})
artic=[junta(rig[b]['head']) for b in ('lowerarm_l','lowerarm_r','calf_l','calf_r','foot_l','foot_r','hand_l','hand_r')]
if NIV==0:
    sub=o.modifiers.new('s','SUBSURF');sub.levels=1;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='s');vs=me.vertices;N=[v.normal.copy() for v in vs]
for i,v in enumerate(vs):
    c=v.co;h=0.024 if c.z<0.9 else 0.022 if abs(c.x)<0.22 else 0.017
    if abs(c.x)<0.16 and 0.93<c.z<1.02:h=0.012          # cinturón
    # pliegues: ondas cruzadas, más fuertes en codos, rodillas, tobillos y cintura
    k=max([math.exp(-((c-Vector(a)).length/0.10)**2) for a in artic]+[0.7*math.exp(-((c.z-1.04)/0.06)**2),0.22])
    f=noise.noise(Vector((c.x*9,c.y*9,c.z*26)))*0.6+math.sin(c.z*95+noise.noise(c*7)*5+math.atan2(c.y,c.x)*2)*0.4
    v.co=c+N[i]*(h+0.017*k*f)
aplica(o,'SMOOTH',factor=0.4,iterations=1)
# ---- botas: envolvente de cada pie
for s in 'lr':
    I=[v for v in range(len(V)) if (pes[v,nm['foot_'+s]]+pes[v,nm['ball_'+s]])>0.5 and any(True for _ in [0]) and v in BV] if 'BV' in globals() else None
    if I is None:
        BV={v for f in body for v in F[f][0]};I=[v for v in BV if (pes[v,nm['foot_'+s]]+pes[v,nm['ball_'+s]])>0.5]
    import bmesh
    bm=bmesh.new();tb=junta(rig['foot_'+s]['head']);P=[Vector(V[v]) for v in I]
    alto=[p for p in P if p.z>0.075];
    # caña
    for z in (0.10,0.15,0.20):
        for a in range(12):P.append(Vector((tb[0]+math.cos(a*math.pi/6)*0.05,tb[1]+0.008+math.sin(a*math.pi/6)*0.062,z)))
    ob=[]
    def hull(Q,nom):
        b=bmesh.new()
        for p in Q:b.verts.new(p)
        r=bmesh.ops.convex_hull(b,input=b.verts);bmesh.ops.delete(b,geom=[e for e in r['geom_interior'] if isinstance(e,bmesh.types.BMVert)],context='VERTS')
        m=bpy.data.meshes.new(nom);b.to_mesh(m);b.free();q=bpy.data.objects.new(nom,m);bpy.context.collection.objects.link(q);return q
    a=hull([p for p in P if p.z<0.105],'b1');b=hull([p for p in P if p.z>0.05 and p.y>tb[1]-0.085],'b2')
    bpy.ops.object.select_all(action='DESELECT');a.select_set(True);b.select_set(True);bpy.context.view_layer.objects.active=a;bpy.ops.object.join()
    a.data.remesh_voxel_size=0.009;bpy.ops.object.voxel_remesh();aplica(a,'SMOOTH',factor=0.5,iterations=5);a.name='bota_'+s
    for v in a.data.vertices:v.co+=v.normal*0.006;v.co.z=max(v.co.z,0.0)
    aplica(a,'DECIMATE',ratio=0.16 if NIV==0 else 0.03);pesaCerca(a,solo=(wp>0.3))
# ---- manos
man=malla('manos',[f for f in body if all(wm[v]>0.35 for v in F[f][0])],uv=True)
# ---- cabeza y cuello
cab=[f for f in body if all((wh[v]+wn[v])>0.3 for v in F[f][0])];cb=malla('cabeza',cab,uv=True)
hc=junta(rig['head']['head']);hv=np.array([V[v] for f in cab for v in F[f][0] if wh[v]>0.9]);top=hv[:,2].max();cen=Vector((0,(hv[hv[:,2]>top-0.12][:,1].min()+hv[hv[:,2]>top-0.12][:,1].max())/2,top-0.10))
anc=hv[hv[:,2]>top-0.12][:,0].max();lar=(hv[hv[:,2]>top-0.12][:,1].max()-hv[hv[:,2]>top-0.12][:,1].min())/2
print('cabeza',top,cen,anc,lar,hv[:,1].min())
def rigida(o,b='head'):
    P=np.zeros((len(o.data.vertices),len(nb)));P[:,nm[b]]=1;pesar(o,P)
def deNP(nom,P,FF):
    m=bpy.data.meshes.new(nom);m.from_pydata(P,[],FF);m.update();q=bpy.data.objects.new(nom,m);bpy.context.collection.objects.link(q);return q
if NIV==0:
    # ojos
    ojos=[f for k in G if k in('helper-l-eye','helper-r-eye') for f in G[k]];ej=malla('ojos',ojos,uv=True);ej.vertex_groups.clear();rigida(ej)
    # pelo: el cuero cabelludo por debajo de la gorra, con algo de grosor
    def cuero(f):
        c=Z(f);return c[2]>top-0.155 and (c[1]>cen.y+0.012 or c[2]>top-0.075) and not(c[2]<top-0.10 and c[1]<cen.y+0.02)
    pe=malla('pelo',[f for f in cab if cuero(f)])
    for v in pe.data.vertices:v.co+=v.normal*(0.007+0.003*noise.noise(v.co*60))
# gorra: casquete, costuras y visera
P=[];FF=[];nu,nv=(28,9) if NIV==0 else (10,3);A,B,C=anc+0.008,lar+0.008,0.098
for j in range(nv+1):
    t=j/nv*math.pi/2
    for i in range(nu):
        a=i/nu*2*math.pi;r=math.cos(t)**0.72 if j<nv else 0;P.append((cen.x+math.cos(a)*A*r,cen.y+math.sin(a)*B*r,cen.z+0.018+math.sin(t)**0.9*C*0.92-0.012*(math.sin(a)<0)*0))
for j in range(nv):
    for i in range(nu):q=(i+1)%nu;FF.append((j*nu+i,j*nu+q,(j+1)*nu+q,(j+1)*nu+i))
go=deNP('gorra',P,FF);rigida(go)
P=[];FF=[];mu,mv=(14,5) if NIV==0 else (6,2)
for j in range(mv+1):
    for i in range(mu+1):
        a=math.pi*(1.17+0.66*i/mu);k=j/mv;u=(i/mu-0.5)*2;P.append((cen.x+math.cos(a)*(A*(1-0.02*k)),cen.y+math.sin(a)*B-(0.085*k*(1-u*u*0.6)),cen.z+0.021-0.014*k-0.026*u*u*k))
for j in range(mv):
    for i in range(mu):a=j*(mu+1)+i;FF.append((a,a+mu+1,a+mu+2,a+1))
vi=deNP('visera_gorra',P,FF);aplica(vi,'SOLIDIFY',thickness=0.004);rigida(vi)
# casco integral: superelipsoide con mentonera; la visera es una banda aparte
def casco(R,z0,z1,nom,nu=36,nv=20,cond=None):
    P=[];FF=[];cc=Vector((0,cen.y-0.008,cen.z-0.022))
    for j in range(nv+1):
        t=-0.98+j/nv*1.96;ph=t*math.pi/2
        for i in range(nu):
            a=i/nu*2*math.pi;x,y,z=math.cos(a)*math.cos(ph),math.sin(a)*math.cos(ph),math.sin(ph)
            q=1.0+(0.085*max(0,-y)*max(0,-z*1.6+0.1) if y<0 else 0)-(0.05*max(0,-z-0.35));bx=1+0.05*(1-abs(x))*0;P.append((cc.x+math.copysign(abs(x)**0.9,x)*0.121*R*(1-0.10*max(0,-z)),cc.y+(y*0.150*R*q if y>0 else y*0.150*R*(1+0.13*math.exp(-((z+0.5)/0.28)**2)-0.03*max(0,z))),cc.z+(z*0.133*R if z>0 else z*0.138*R)))
    for j in range(nv):
        for i in range(nu):
            q=(i+1)%nu;f=(j*nu+i,j*nu+q,(j+1)*nu+q,(j+1)*nu+i);m=np.mean([P[k] for k in f],0)-np.array(cc)
            if cond is None or cond(m):FF.append(f)
    o=deNP(nom,P,FF);bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS');bm.to_mesh(o.data);bm.free();rigida(o);return o
vis=lambda m:m[1]<-0.045 and -0.030<m[2]<0.046
n0,n1=(56,30) if NIV==0 else (12,7)
casco(1.0,0,0,'casco',n0,n1);casco(1.012,0,0,'visera',n0,n1,vis)
# ---- simplifica
RA={'traje':0.5,'manos':0.55,'cabeza':0.62,'pelo':0.6,'ojos':0.5} if NIV==0 else {'traje':0.045,'manos':0.05,'cabeza':0.03}
for n,k in RA.items():
    q=bpy.data.objects.get(n)
    if q:aplica(q,'DECIMATE',ratio=k)
# ---- esqueleto
ar=bpy.data.armatures.new('esq');ao=bpy.data.objects.new('esq',ar);bpy.context.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;bpy.ops.object.mode_set(mode='EDIT')
dedos=NIV==1
for b in nb:e=ar.edit_bones.new(b);e.head=junta(rig[b]['head']);e.tail=junta(rig[b]['tail']);e.roll=0
for b in nb:
    if rig[b]['parent']:ar.edit_bones[b].parent=ar.edit_bones[rig[b]['parent']]
bpy.ops.object.mode_set(mode='OBJECT');tot=0
for q in list(bpy.data.objects):
    if q.type!='MESH':continue
    bpy.ops.object.select_all(action='DESELECT');q.select_set(True);bpy.context.view_layer.objects.active=q;bpy.ops.object.shade_smooth()
    m=bpy.data.materials.new(q.name);q.data.materials.clear();q.data.materials.append(m);q.parent=ao;x=q.modifiers.new('a','ARMATURE');x.object=ao;q.data.calc_loop_triangles();t=len(q.data.loop_triangles);tot+=t;print(q.name,t)
print('total',tot);bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_animations=False,export_skins=True,export_yup=True,export_morph=False,export_materials='EXPORT')
