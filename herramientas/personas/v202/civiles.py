# Público, periodistas y equipo: seis personas vestidas (camiseta, camisa, traje, chaleco), con su piel, pelo y zapatos en una sola textura.
# Uso: python civiles.py <carpeta mpfb2> <assets de ara3d-data> <carpeta de salida> <cuáles: 0,1,…>
import sys,os
AQ=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,AQ);D,AS,OUT,CU=sys.argv[-4:]
import bpy,json,math,colorsys
from mathutils import Vector
from mh import *
from glb import suelda,normales
from PIL import Image,ImageDraw,ImageFilter,ImageEnhance
h=MH(AS);TX=AS+'/textures/';rig=json.load(open(D+'/rigs/standard/rig.game_engine.json'));WE=json.load(open(D+'/rigs/standard/weights.game_engine.json'))['weights'];nb=list(rig);PE=np.zeros((len(h.P),len(nb)))
for i,b in enumerate(nb):
    for v,w in WE.get(b,[]):PE[v,i]+=w
PE/=np.maximum(PE.sum(1,keepdims=True),1e-6);sm=lambda *k:PE[:,[i for i,b in enumerate(nb) if b.startswith(k)]].sum(1)
wh,wn,wm=sm('head'),sm('neck'),sm('hand','index','middle','ring','pinky','thumb')
G={};g=None;nf=0;JJ={}
for l in open(D+'/3dobjs/base.obj'):
    if l[0]=='g':g=l.split()[1]
    elif l[0]=='f':
        G.setdefault(g,[]).append(nf);nf+=1
        if g.startswith('joint'):JJ.setdefault(g,set()).update(int(x.split('/')[0])-1 for x in l.split()[1:])
JV={k:sorted(v) for k,v in JJ.items()}
AT=1024;R=dict(ropa=(0,0,640,640),piel=(640,0,343,640),manos=(0,640,500,256),zap=(500,640,256,256),pelo=(756,640,268,268),ojos=(0,896,128,128),ceja=(128,896,128,128))
RM=(0.63,0.17,1.0,0.86);RH=(0.36,0.79,0.77,1.0)
def ruv(uv,k,c=(0,0,1,1)):
    x,y,w,a=R[k];u=(uv[:,0]-c[0])/(c[2]-c[0]);v=((1-uv[:,1])-c[1])/(c[3]-c[1]);return np.stack([(x+np.clip(u,0.002,.998)*w)/AT,(y+np.clip(v,.002,.998)*a)/AT],1)
CIV=[dict(s='male',raza={'caucasian':1},ed=.05,piel='young_caucasian_male',ropa='male_casualsuit04',zap='shoes02',pelo='short02',cp='#5a3a1c',tinte=1,logo=[(218,62,30)]),
 dict(s='male',raza={'african':1},ed=.1,piel='young_african_male',ropa='male_casualsuit03',zap='shoes03',pelo=None,cp='#0c0806',tinte=1,logo=[]),
 dict(s='female',raza={'caucasian':1},ed=.05,tono=(.90,.80,.73),piel='young_caucasian_female',ropa='female_casualsuit01',zap='shoes02',pelo='long01',cp='#7a5230',tinte=1,logo=[(297,87,32)]),
 dict(s='male',raza={'asian':1},ed=.35,piel='middleage_asian_male',ropa='toigo_male_double-breasted_suit',zap='shoes03',pelo='short04',cp='#15100d',tinte=0,logo=[]),
 dict(s='female',raza={'african':.4,'caucasian':.6},ed=.1,piel='young_caucasian_female2',ropa='toigo_female_double-breasted_suit',zap='shoes03',pelo='bob02',cp='#1a100a',tinte=0,logo=[],tono=(.84,.76,.70)),
 dict(s='male',raza={'caucasian':1},ed=.62,piel='old_caucasian_male',ropa='male_casualsuit05',zap='shoes01',pelo='short01',cp='#8d8a86',tinte=1,logo=[])]
TRI=dict(cara=950,manos=420,ropa=1350,zap=200,pelo=640,ojos=60,ceja=48)
def haz(k,c):
    bpy.ops.wm.read_factory_settings(use_empty=True);s=c['s'];P=h.P.copy()
    for r,q in c['raza'].items():
        for e,x in (('young',1-c['ed']),('old',c['ed'])):P+=q*x*h.morf(f'macrodetails/{r}-{s}-{e}')
    for e,x in (('young',1-c['ed']),('old',c['ed'])):
        for w,y in (('averageweight',.75),('maxweight',.25)) if k in(3,5) else (('averageweight',1),):P+=x*y*h.morf(f'macrodetails/universal-{s}-{e}-averagemuscle-{w}')
        n=f'breast/{s}-{e}-averagemuscle-averageweight-averagecup-averagefirmness'
        if s=='female' and n in h.T:P+=x*h.morf(n)
    pz=h.prenda('shoes_'+c['zap']);ro=h.prenda('outfit_'+c['ropa']);suelo=min(h.ajusta(pz,P)[:,1].min(),h.ajusta(ro,P)[:,1].min());V=lambda q:np.stack([q[:,0],-q[:,2],q[:,1]-suelo],1)/10
    VP=V(P);junta=lambda e:VP[JV[e['cube_name']]].mean(0) if e['strategy']=='CUBE' else VP[e['vertex_indices']].mean(0)
    ob=[]
    def mete(nom,F,UV,X,W,tri):
        S,T=suelda(F,0);vs,ix=np.unique(S[:,0],return_inverse=True);me=bpy.data.meshes.new(nom);me.from_pydata(X[vs].tolist(),[],ix[T].tolist());me.update();u=me.uv_layers.new(name='UV');u.data.foreach_set('uv',np.stack([UV[S[T.reshape(-1),1]][:,0],1-UV[S[T.reshape(-1),1]][:,1]],1).reshape(-1))
        o=bpy.data.objects.new(nom,me);bpy.context.collection.objects.link(o);Wv=W[vs]
        for i,b in enumerate(nb):
            q=np.nonzero(Wv[:,i]>.01)[0]
            if len(q):
                vg=o.vertex_groups.new(name=b)
                for v in q:vg.add([int(v)],float(Wv[v,i]),'REPLACE')
        if len(T)>tri:
            m=o.modifiers.new('d','DECIMATE');m.ratio=tri/len(T);m.use_collapse_triangulate=True;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='d')
        ob.append(o);return o
    def pr(p,nom,k2,tri,filtro=None,corte=(0,0,1,1)):
        F,uv=h.caras(p);X=V(h.ajusta(p,P));W=np.clip((PE[p[1]['refs'].reshape(-1,3)]*p[1]['weights'].reshape(-1,3)[:,:,None]).sum(1),0,None);W/=np.maximum(W.sum(1,keepdims=True),1e-6)
        if filtro:F=[f for f in F if filtro(X[f[0]].mean(0))]
        uv=uv%1.00001;return F,mete(nom,F,ruv(uv,k2,corte),X,W,tri)
    quita=set(pz[1]['deleteVerts'].tolist())|set(ro[1]['deleteVerts'].tolist());piel=[f for f in G['body'] if not all(int(v) in quita for v in h.F[f])]
    cab=[f for f in piel if h.UV[h.FU[f]][:,0].min()>RM[0]-.01 and h.UV[h.FU[f]][:,1].min()>1-RM[3]-.01 and VP[h.F[f]].mean(0)[2]>1.2];sc_=set(cab);man=[f for f in piel if all(wm[v]>.3 for v in h.F[f])];sm_=set(man);bra=[f for f in piel if f not in sc_ and f not in sm_ and VP[h.F[f]].mean(0)[2]>.25]
    FF=lambda L:[(h.F[f].tolist(),h.FU[f].tolist()) for f in L]
    # dentro de la boca y de los ojos no hace falta nada
    mete('civpiel_a',FF(cab),ruv(h.UV,'piel',RM),VP,PE,TRI['cara']);mete('civpiel_b',FF(man),ruv(h.UV,'manos',RH),VP,PE,TRI['manos'])
    if len(bra)>20:      # antebrazos y cuello: color de piel liso
        uv=h.UV.copy();uv[:]=[(256+32)/AT,(896+32)/AT];mete('civpiel_c',FF(bra),uv,VP,PE,260)
    cin=VP[JV['joint-pelvis']].mean(0)[2]+0.055;print('cintura',cin,len(cab),len(man),len(bra))
    F,uv=h.caras(ro);X=V(h.ajusta(ro,P));isl=islas(F);zi={}
    for f,i in zip(F,isl):zi.setdefault(i,[]).append(X[f[0]].mean(0)[2])
    zi={i:np.mean(z) for i,z in zi.items()};arr=[f for f,i in zip(F,isl) if zi[i]>cin];aba=[f for f,i in zip(F,isl) if zi[i]<=cin];W=np.clip((PE[ro[1]['refs'].reshape(-1,3)]*ro[1]['weights'].reshape(-1,3)[:,:,None]).sum(1),0,None);W/=np.maximum(W.sum(1,keepdims=True),1e-6);nt=TRI['ropa']
    if c['tinte'] and arr:mete('civtinte',arr,ruv(uv%1.00001,'ropa'),X,W,int(nt*.58))
    else:aba=arr+aba;arr=[]
    if aba:mete('civropa',aba,ruv(uv%1.00001,'ropa'),X,W,nt-(int(nt*.58) if arr else 0))
    pr(pz,'civropa_z','zap',TRI['zap'])
    if c['pelo']:pr(h.prenda('hair_'+c['pelo']),'civpelo','pelo',TRI['pelo'])
    pr(h.prenda('eyes_low-poly'),'civojos','ojos',TRI['ojos']);pr(h.prenda('eyebrows_eyebrow00'+('1' if s=='male' else '6')),'civpelo_c','ceja',TRI['ceja'])
    # textura
    A=Image.new('RGBA',(AT,AT),(120,100,90,255));ab=lambda n:Image.open(TX+n)
    im=ab('outfit_'+c['ropa']+'.jpg').convert('RGB').resize((1024,1024),Image.LANCZOS)
    if arr:
        dy=ab('outfit_'+c['ropa']+'_dye.jpg').convert('RGB').resize((1024,1024),Image.LANCZOS)
        for x,y,r in c['logo']:
            e=1024/378;x,y,r=x*e,y*e,r*e;pa=dy.crop([int(x-r),int(y+r*.9),int(x+r),int(y+r*1.9)]);pa=pa.resize((int(2*r),int(2*r)));mk=Image.new('L',pa.size,0);ImageDraw.Draw(mk).ellipse([4,4,pa.size[0]-4,pa.size[1]-4],fill=255);dy.paste(pa.filter(ImageFilter.GaussianBlur(1)),(int(x-r),int(y-r)),mk.filter(ImageFilter.GaussianBlur(5)))
        a=np.asarray(dy).astype(float);m=Image.new('L',(1024,1024),0);d=ImageDraw.Draw(m)
        for f in arr:d.polygon([(float(uv[t][0]%1.00001)*1024,(1-float(uv[t][1]%1.00001))*1024) for t in f[1]],fill=255)
        m=m.filter(ImageFilter.MaxFilter(9));q=a[np.asarray(m)>0];dy=Image.fromarray(np.clip(a*(205/np.median(q)),0,255).astype('uint8'));im.paste(dy,(0,0),m)
    # los huecos entre piezas se rellenan con el color de al lado, para que no asomen en las costuras
    m=Image.new('L',(1024,1024),0);d=ImageDraw.Draw(m)
    for f in F:d.polygon([(float(uv[t][0]%1.00001)*1024,(1-float(uv[t][1]%1.00001))*1024) for t in f[1]],fill=255)
    m=np.asarray(m.filter(ImageFilter.MinFilter(3))).astype(float)/255;a=np.asarray(im).astype(float);r=a*m[:,:,None];w=m.copy();out=r.copy();ok=m>0
    for rad in (3,8,20,60,200):
        b=np.stack([np.asarray(Image.fromarray(r[:,:,i].astype('float32')).filter(ImageFilter.BoxBlur(rad)) if 0 else caja(r[:,:,i],rad)) for i in range(3)],2);bw=caja(w,rad);n_=(~ok)&(bw>1e-4);out[n_]=(b/np.maximum(bw,1e-6)[:,:,None])[n_];ok|=n_
    im=Image.fromarray(np.clip(out,0,255).astype('uint8'))
    x,y,w,a=R['ropa'];A.paste(im.resize((w,a),Image.LANCZOS),(x,y))
    sk=ab('skin_'+c['piel']+'.jpg').convert('RGB');sk=Image.fromarray(np.clip(np.asarray(sk).astype(float)*np.array(c.get('tono',(1,1,1))),0,255).astype('uint8'));n=sk.size[0]
    for kk,cr in (('piel',RM),('manos',RH)):
        x,y,w,a=R[kk];A.paste(sk.crop([int(q*n) for q in cr]).resize((w,a),Image.LANCZOS),(x,y))
    A.paste(Image.new('RGB',(64,64),tuple(int(v) for v in np.asarray(sk.crop([int(.10*n),int(.17*n),int(.14*n),int(.19*n)])).reshape(-1,3).mean(0))),(256,896))
    x,y,w,a=R['zap'];A.paste(ab('outfit_'+c['zap']+'.jpg').convert('RGB').resize((w,a),Image.LANCZOS),(x,y))
    t=np.array([int(c['cp'][i:i+2],16) for i in(1,3,5)])
    def pelo(n,kk,g):
        i=np.asarray(ab(n).convert('RGBA')).astype(float).copy();l=i[:,:,:3].mean(2);m=(l*i[:,:,3]).sum()/max(1,i[:,:,3].sum());l=l/max(m,8);i[:,:,:3]=np.clip(l[:,:,None]*t*g,0,255);x,y,w,a=R[kk];o=Image.fromarray(i.astype('uint8'));al=o.getchannel('A').filter(ImageFilter.MaxFilter(9));o=o.resize((w,a),Image.LANCZOS);o.putalpha(al.resize((w,a),Image.LANCZOS));A.paste(o,(x,y))
    if c['pelo']:pelo('hair_'+c['pelo']+'.png','pelo',1)
    pelo('eyebrows_eyebrow00'+('1' if s=='male' else '6')+'.png','ceja',.7)
    o=ab('eyes_'+['brown','blackbrown','green','darkbrown','brown','blue'][k]+'.png').convert('RGBA');b=Image.new('RGBA',o.size,(225,216,210,255));b.alpha_composite(o);x,y,w,a=R['ojos'];A.paste(ImageEnhance.Color(b).enhance(.6).resize((w,a),Image.LANCZOS),(x,y));A.save(f'{OUT}/civ-{k}.webp',quality=82,method=6,exact=True)
    # esqueleto y salida
    ar=bpy.data.armatures.new('esq');ao=bpy.data.objects.new('esq',ar);bpy.context.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;bpy.ops.object.mode_set(mode='EDIT')
    for b in nb:e=ar.edit_bones.new(b);e.head=junta(rig[b]['head']);e.tail=junta(rig[b]['tail']);e.roll=0
    for b in nb:
        if rig[b]['parent']:ar.edit_bones[b].parent=ar.edit_bones[rig[b]['parent']]
    bpy.ops.object.mode_set(mode='OBJECT');tot=0
    for q in ob:
        bpy.ops.object.select_all(action='DESELECT');q.select_set(True);bpy.context.view_layer.objects.active=q;bpy.ops.object.shade_smooth();m=bpy.data.materials.new(q.name);q.data.materials.append(m);q.parent=ao;q.modifiers.new('a','ARMATURE').object=ao;tot+=len(q.data.polygons)
    print('CIV',k,tot,'altura',max(v[2] for v in VP[h.F[cab].reshape(-1)]));bpy.ops.object.select_all(action='SELECT');bpy.ops.export_scene.gltf(filepath=f'{OUT}/civ-{k}.glb',export_format='GLB',export_animations=False,export_skins=True,export_yup=True,export_morph=False,export_materials='EXPORT')
def caja(a,r):
    for ax in (0,1):
        p=np.pad(a,[(r+1,r) if i==ax else (0,0) for i in (0,1)],mode='edge');c=np.cumsum(p,ax);n=2*r+1;a=((c[n:]-c[:-n]) if ax==0 else (c[:,n:]-c[:,:-n]))/n
    return a
def islas(F):
    pa={}
    def fi(a):
        while pa[a]!=a:pa[a]=pa[pa[a]];a=pa[a]
        return a
    for v,_ in F:
        for a in v:pa.setdefault(a,a)
        for a in v[1:]:pa[fi(a)]=fi(v[0])
    return [fi(v[0]) for v,_ in F]
os.makedirs(OUT,exist_ok=True)
for k in map(int,CU.split(',')):haz(k,CIV[k])
