# Cabezas de los pilotos: caras con piel fotográfica, ojos, dientes, cejas, pestañas y pelo, y deformaciones para parpadear, sonreír y hablar.
# Uso: python cabezas.py <carpeta mpfb2> <assets de ara3d-data> <carpeta de salida> <qué cabezas: 0,1,2…>
import sys,json,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from mh import *
from glb import *
from PIL import Image,ImageEnhance
D,AS,OUT,CU=sys.argv[-4:];h=MH(AS);TX=AS+'/textures/'
W=json.load(open(D+'/rigs/standard/weights.game_engine.json'))['weights'];BO=['spine_03','neck_01','head'];w=np.zeros((len(h.P),3))
def suma(k):
    a=np.zeros(len(h.P))
    for b in W:
        if k(b):
            for v,x in W[b]:a[v]+=x
    return a
tot=np.maximum(suma(lambda b:True),1e-6);wh=suma(lambda b:b.startswith('head'))/tot;wn=suma(lambda b:b.startswith('neck'))/tot
G=[];g=None
for l in open(D+'/3dobjs/base.obj'):
    if l[0]=='g':g=l.split()[1]
    elif l[0]=='f':G.append(g)
G=np.array(G);body=np.nonzero(G=='body')[0]
P0=h.P+h.morf('macrodetails/caucasian-male-young')+h.morf('macrodetails/universal-male-young-averagemuscle-averageweight')
S0=min(P0[v][1] for f in body for v in h.F[f]);met=lambda P:np.stack([P[:,0],P[:,1]-S0+0.22,P[:,2]],1)/10      # metros, y arriba, mira a +z
G2=np.zeros(len(h.P));G2[np.unique(h.F[body])]=1
mk=np.clip(wh*1.0+wn*0.25,0,1)[:,None]
par=lambda n,k:[(a+n,k) for a in ('l-','r-')]
def cara(raza,ed,det,sem):
    d=np.zeros_like(P0)
    for r,k in raza.items():
        d+=k*((1-ed)*h.morf(f'macrodetails/{r}-male-young')+ed*h.morf(f'macrodetails/{r}-male-old'))
    d-=h.morf('macrodetails/caucasian-male-young')
    if ed:d+=ed*(h.morf('macrodetails/universal-male-old-averagemuscle-averageweight')-h.morf('macrodetails/universal-male-young-averagemuscle-averageweight'))
    nk=(wn>0.5)&(G2>0);d-=d[nk].mean(0);r=np.random.default_rng(sem)      # misma altura para todos: solo cambia la cara
    for n in h.T:       # rasgos propios de cada uno
        c,b=n.split('/')[0],n.split('/')[-1]
        if c in('nose','chin','mouth','forehead','head') and b.endswith('-incr') and 'scale' not in b and 'age' not in b and 'fat' not in b:
            q=r.normal()*0.16;d+=abs(q)*h.morf(n if q>0 else n[:-4]+'decr')
        if c in('cheek','eyes','ears') and b.startswith('l-') and b.endswith('-incr') and 'scale' not in b:
            q=r.normal()*0.14
            for s in 'lr':d+=abs(q)*h.morf((c+'/'+s+b[1:]) if q>0 else c+'/'+s+b[1:-4]+'decr')
    for n,k in det:d+=k*h.morf(n)
    return P0+d*mk
EX={'cierra':[('eye-left-closure',1),('eye-right-closure',1)],'sonrie':[('mouth-corner-puller',1.0),('mouth-elevation',0.35),('eye-left-slit',0.35),('eye-right-slit',0.35)],'abre':[('mouth-open',1.0)],'rie':[('mouth-corner-puller',0.8),('mouth-upward-retraction',0.7),('mouth-part-later',0.8),('eye-left-slit',0.6),('eye-right-slit',0.6),('nose-left-elevation',0.3),('nose-right-elevation',0.3)],'cejas':[('eyebrows-left-up',1),('eyebrows-right-up',1),('eyebrows-left-inner-up',0.5),('eyebrows-right-inner-up',0.5)],'junta':[('mouth-pursing',0.55),('mouth-protusion',0.4)]}
AW,AH=1536,1024;RM=(0.63,0.17,1.0,0.86);RH=(0.36,0.79,0.77,1.0)       # trozo de la piel que se usa: cabeza y manos (u0,v0,u1,v1 desde arriba)
HW,HH=1413,758;MW,MH_=554,264
def uvPiel(uv):         # cabeza girada 90° en la parte de arriba del atlas
    u,v=uv[:,0],1-uv[:,1];a=(u-RM[0])/(RM[2]-RM[0]);b=(v-RM[1])/(RM[3]-RM[1]);return np.stack([(1-b)*HW/AW,a*HH/AH],1)
def rect(uv,x,y,w,hh):return np.stack([(x+uv[:,0]*w)/AW,(y+(1-uv[:,1])*hh)/AH],1)
def atlas(piel,ojo,tono=(1,1,1),bar=0):
    im=Image.open(TX+'skin_'+piel+'.jpg').convert('RGB');s=im.size[0];A=Image.new('RGB',(AW,AH),im.getpixel((int(s*0.70),int(s*0.9)))if 0 else im.getpixel((int(s*.99),int(s*.02))))
    c=im.crop([int(q*s) for q in RM]);c=c.transpose(Image.ROTATE_270).resize((HW,HH),Image.LANCZOS);A.paste(c,(0,0));m=im.crop([int(q*s) for q in RH]).resize((MW,MH_),Image.LANCZOS);A.paste(m,(0,760))
    a=np.asarray(A).astype(float)*np.array(tono);A=Image.fromarray(np.clip(a,0,255).astype('uint8'))
    o=Image.open(TX+'eyes_'+ojo+'.png').convert('RGBA');b=Image.new('RGBA',o.size,(235,228,224,255));b.alpha_composite(o);b=ImageEnhance.Color(b).enhance(0.55);A.paste(b.convert('RGB').resize((256,256),Image.LANCZOS),(560,764));t=Image.open(TX+'teeth_teeth_base.png').convert('RGB').resize((256,256),Image.LANCZOS);A.paste(t,(824,764));return A
LW,LH=1024,512
def atlasPelo(pelo,ceja,pes):
    A=Image.new('RGBA',(LW,LH),(128,128,128,0));gris=lambda i,k:(lambda a:(a.__setitem__((slice(None),slice(None),slice(0,3)),np.clip(a[:,:,:3].mean(2,keepdims=True)*k,0,255)),Image.fromarray(a.astype('uint8')))[1])(np.asarray(i.convert('RGBA')).astype(float).copy())
    if pelo:
        i=Image.open(TX+'hair_'+pelo+'.png').convert('RGBA');q=np.asarray(i).astype(float);l=(q[:,:,:3].mean(2)*q[:,:,3]).sum()/q[:,:,3].sum();A.paste(gris(i,150/l).resize((512,512),Image.LANCZOS),(0,0))
    i=Image.open(TX+'eyebrows_'+ceja+'.png').convert('RGBA');A.paste(gris(i,1.2).resize((256,256),Image.LANCZOS),(516,0));i=Image.open(TX+'eyelashes_'+pes+'.png').convert('RGBA');A.paste((lambda q:(q.putalpha(q.getchannel('A').point(lambda x:int(x*0.6))),q)[1])(gris(i,0.3)).resize((248,248),Image.LANCZOS),(776,0));return A
rl=lambda uv,x,y,w,hh:np.stack([(x+(uv[:,0]%1.0001)*w)/LW,(y+(1-uv[:,1]%1.0001)*hh)/LH],1)
cab=[f for f in body if all(wh[v]+wn[v]>0.3 for v in h.F[f])];pes3=np.stack([suma(lambda b:b=='spine_03' or b.startswith('clav')),suma(lambda b:b=='neck_01'),suma(lambda b:b=='head')],1);pes3/=np.maximum(pes3.sum(1,keepdims=True),1e-6)
def pieza(F,UV,P,Q,W3):        # P: posiciones; Q: {deformación: posiciones}
    S,T=suelda(F,0);v,u=S[:,0],S[:,1];us,inv=np.unique(v,return_inverse=True);Tv=v[T]
    n=normales(P,Tv);mo=[(k,(q-P)[v],(normales(q,Tv)-n)[v]) for k,q in Q.items()];return dict(p=P[v],n=n[v],uv=UV[u],i=T,w=W3[v],mor=mo)
def une(L,nom,extra=None):
    o=0;r=dict(nom=nom,p=[],n=[],uv=[],i=[],w=[],z=[]);M={k:[[],[]] for k in EX}
    for j,(m,z) in enumerate(L):
        r['p'].append(m['p']);r['n'].append(m['n']);r['uv'].append(m['uv']);r['i'].append(m['i']+o);r['w'].append(m['w']);r['z'].append(np.full(len(m['p']),z,float));o+=len(m['p'])
        for k,d,n in m['mor']:M[k][0].append(d);M[k][1].append(n)
    c=np.concatenate;return dict(nom=nom,p=c(r['p']),n=c(r['n']),uv=c(r['uv']),i=c(r['i']),at={'_PESO':c(r['w']),'_PZ':c(r['z'])},mor=[(k,c(M[k][0]),c(M[k][1])) for k in EX])
CAB=[dict(raza={'caucasian':1},ed=0.0,piel='young_caucasian_male',ojo='blue',pelo='short02',ceja='eyebrow001',sem=3,det=[]),
 dict(raza={'caucasian':1},ed=0.12,piel='young_caucasian_male2',ojo='brown',pelo='short01',ceja='eyebrow010',sem=11,det=[('head/head-oval',0.4)]),
 dict(raza={'asian':1},ed=0.0,piel='young_asian_male',ojo='darkbrown',pelo='short02',ceja='eyebrow004',sem=21,det=[]),
 dict(raza={'african':1},ed=0.05,piel='young_african_male',ojo='blackbrown',pelo=None,ceja='eyebrow005',sem=5,det=[]),
 dict(raza={'caucasian':1},ed=0.38,piel='middleage_caucasian_male',ojo='grey',pelo='short04',ceja='eyebrow012',sem=17,det=[('head/head-rectangular',0.5)]),
 dict(raza={'caucasian':0.55,'african':0.25,'asian':0.2},ed=0.05,piel='young_caucasian_male2',ojo='brownlight',pelo='short01',ceja='eyebrow002',sem=29,det=[('head/head-diamond',0.3)],tono=(0.86,0.80,0.75))]
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True);tn=h.prenda('teeth_teeth_base');oj=h.prenda('eyes_low-poly')
    for k,c in enumerate(CAB):
        if str(k) not in CU.split(','):continue
        P=cara(c['raza'],c['ed'],c['det'],c['sem']);rz=max(c['raza'],key=c['raza'].get);Q={e:P+sum(x*h.morf('expression/units/'+rz+'/'+n) for n,x in L) for e,L in EX.items()};MP=met(P);MQ={e:met(q) for e,q in Q.items()}
        A=[(pieza([(h.F[f].tolist(),h.FU[f].tolist()) for f in cab],uvPiel(h.UV),MP,MQ,pes3),0)];C=[]
        def pr(nom,uvf,z,quieta=0):
            p=h.prenda(nom);F,uv=h.caras(p)
            if z==2 and nom.startswith('teeth'):q0=met(h.ajusta(p,P));c0=q0.mean(0)-[0,0,0.02];F=[f for f in F if np.dot(np.cross(q0[f[0][1]]-q0[f[0][0]],q0[f[0][2]]-q0[f[0][0]]),(q0[f[0]].mean(0)-c0)*[1,0.2,1])>0 and q0[f[0]].mean(0)[2]>c0[2]]      # solo la cara de fuera de los dientes
            W3=(pes3[p[1]['refs'].reshape(-1,3)]*p[1]['weights'].reshape(-1,3)[:,:,None]).sum(1);W3=np.clip(W3,0,None);W3/=np.maximum(W3.sum(1,keepdims=True),1e-6)
            if quieta:W3[:]=[0,0,1]
            return (pieza(F,uvf(uv),met(h.ajusta(p,P)),{e:met(h.ajusta(p,q)) if not (quieta==2) else met(h.ajusta(p,P)) for e,q in Q.items()},W3),z)
        A.append(pr('teeth_teeth_base',lambda u:rect(u,824,764,256,256),2,1));A.append(pr('eyes_low-poly',lambda u:rect(u,560,764,256,256),1,2))
        if c['pelo']:C.append(pr('hair_'+c['pelo'],lambda u:rl(u,0,0,512,512),0,2))
        C.append(pr('eyebrows_'+c['ceja'],lambda u:rl(u,516,0,256,256),1,1));C.append(pr('eyelashes_eyelashes01',lambda u:rl(u,776,0,248,248),2,1))
        o=A[-1][0]['p'];I=[o[o[:,0]>0].mean(0),o[o[:,0]<0].mean(0)];cen=[((o[s*o[:,0]>0].min(0)+o[s*o[:,0]>0].max(0))/2) for s in(1,-1)]
        r=(o[o[:,0]>0].max(0)-o[o[:,0]>0].min(0));cen=[[x[0],x[1],o[:,2].max()-r[0]/2] for x in cen]
        a,b=une(A,'cara'),une(C,'pelo');escribe(f'{OUT}/cab-{k}.glb',[a,b],{'ojos':[list(map(float,x)) for x in cen],'radio':float(r[0]/2)});atlas(c['piel'],c['ojo'],c.get('tono',(1,1,1))).save(f'{OUT}/cab-{k}.webp',quality=88,method=6);atlasPelo(c['pelo'],c['ceja'],'eyelashes01').save(f'{OUT}/cab-{k}-p.webp',quality=82,method=6)
        print(k,len(a['p']),len(a['i']),len(b['p']),len(b['i']),MP[[v for f in cab for v in h.F[f]]].max(0),cen,r)
