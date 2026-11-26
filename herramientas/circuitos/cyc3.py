import xml.etree.ElementTree as ET,math,json,sys,time,re
sys.setrecursionlimit(10000)
TG={'bathurst':6213,'sarthe':13626}
ROAD={'bathurst','sarthe'}   # circuitos que usan carreteras abiertas: se admiten también vías normales
BAD=re.compile(r'pit ?lane|^stand$|boxengasse|kart|rally|glisse|driving|tout-terrain|quartermile|mugellino|kurzanbindung|kleiner',re.I)
out={}
for nm,target in TG.items():
    r=ET.parse(nm+'.osm').getroot();N={n.get('id'):(float(n.get('lat')),float(n.get('lon'))) for n in r.findall('node')}
    lat0=sum(v[0] for v in N.values())/len(N);lon0=sum(v[1] for v in N.values())/len(N);kx=111320*math.cos(math.radians(lat0))
    XY={i:((v[1]-lon0)*kx,-(v[0]-lat0)*110950) for i,v in N.items()}
    ways=[];race_nodes=set()
    for w in r.findall('way'):
        t={x.get('k'):x.get('v') for x in w.findall('tag')}
        hw=t.get('highway')
        nmw=t.get('name') or '';ref=t.get('ref') or ''
        if nm=='bathurst':
            if not re.search(r"Pit Straight|Mountain Straight|Cutting|Reid Park|Sulman Park|McPhillamy|Skyline|Esses|Dipper|Forrest|Conrod|Chase|Murray|Griffin|Hell Corner|Brock",nmw) and hw!='raceway':continue
            if hw not in ('raceway','primary','secondary','tertiary','unclassified','residential'):continue
        elif nm=='sarthe':
            if hw=='raceway':
                if t.get('sport')=='karting' or BAD.search(nmw) or re.search(r'Maison Blanche|Alain Prost|C\.I\.K',nmw):continue
            elif not ((ref in('D 338','D 140','D 140BIS','D 139','C 9') and not re.search(r'Tours|Mitterrand|Italiens|Laign|Golf',nmw)) or (hw=='unclassified' and not nmw and not ref)):continue
        elif hw!='raceway' or t.get('sport') not in ('motor',None,'motorsport','motor;motorcycle','motorcycle;motor','motor;karting') or BAD.search(t.get('name') or '') or re.search(r'Short Course|Club Course|Motorcycle|Pitlane',t.get('name') or ''):continue
        if hw=='raceway':race_nodes.update(x.get('ref') for x in w.findall('nd'))
        nd=[x.get('ref') for x in w.findall('nd') if x.get('ref') in XY]
        if len(nd)>1:ways.append((nd,t.get('oneway')=='yes'))
    use={}
    for nd,_ in ways:
        for k,i in enumerate(nd):use[i]=use.get(i,0)+(2 if k in(0,len(nd)-1) and False else 1)
    junc=set(i for i,c in use.items() if c>1)
    for nd,_ in ways:junc.add(nd[0]);junc.add(nd[-1])
    E=[];adj={}
    for nd,ow in ways:
        s=0
        for k in range(1,len(nd)):
            if nd[k] in junc:
                seg=nd[s:k+1];L=sum(math.dist(XY[a],XY[b]) for a,b in zip(seg,seg[1:]))
                if seg[0]!=seg[-1] or len(seg)>3:
                    e=len(E);E.append((seg,L,ow));adj.setdefault(seg[0],[]).append((e,seg[-1]));adj.setdefault(seg[-1],[]).append((e,seg[0]))
                s=k
    best=[1e9,None];t0=time.time();cnt=[0]
    def dfs(start,cur,used,path,L):
        if time.time()-t0>(40 if nm in ROAD else 12):return
        for e,nx in adj.get(cur,[]):
            if e in used:continue
            L2=L+E[e][1]
            if L2>target*1.06:continue
            if nx==start:
                cnt[0]+=1
                if abs(L2-target)<best[0] and L2>target*0.9:best[0]=abs(L2-target);best[1]=(path+[(e,cur)],L2)
                continue
            if nx in path_nodes:continue
            path_nodes.add(nx);used.add(e);dfs(start,nx,used,path+[(e,cur)],L2);used.discard(e);path_nodes.discard(nx)
    # empezar por los extremos del tramo más largo (seguro que es parte del circuito principal)
    cand=[e for e in range(len(E)) if nm!='sarthe' or E[e][0][1] in race_nodes]
    for e0 in sorted(cand,key=lambda e:-E[e][1])[:14]:
        start=E[e0][0][0];path_nodes={start};t0=time.time();dfs(start,start,set(),[],0)
        if best[0]<target*0.012:break
    dead=sum(1 for k,v in adj.items() if len(v)==1)
    if not best[1]:print(nm,'SIN CICLO; tramos',len(E),'extremos sueltos',dead,'total m %.0f'%sum(e[1] for e in E));continue
    path,L=best[1];ids=[];fw=0
    for e,frm in path:
        seg=E[e][0];d=seg if seg[0]==frm else seg[::-1];fw+=(1 if seg[0]==frm else -1)*(1 if E[e][2] else 0);ids+=d[:-1]
    if fw<0:ids=ids[::-1]
    out[nm]=[XY[i] for i in ids];print('%-8s objetivo %d m  encontrado %.0f m  (%d tramos de %d, %d ciclos, sentido %s)'%(nm,target,L,len(path),len(E),cnt[0],'mapa' if fw else 'desconocido'))
prev=json.load(open('tracksG.json'));prev.update(out);out=prev;json.dump(out,open('tracksG.json','w'))
from PIL import Image,ImageDraw
im=Image.new('RGB',(4*420,2*440),'white');d=ImageDraw.Draw(im)
for k,(nm,P) in enumerate(out.items()):
    xs=[p[0] for p in P];ys=[p[1] for p in P];s=380/max(max(xs)-min(xs),max(ys)-min(ys));ox=(k%4)*420+20;oy=(k//4)*440+40;Q=[(ox+(x-min(xs))*s,oy+(y-min(ys))*s) for x,y in P]
    d.line(Q+[Q[0]],fill='black',width=3);d.ellipse([Q[0][0]-6,Q[0][1]-6,Q[0][0]+6,Q[0][1]+6],fill='red');d.line([Q[0],Q[4]],fill='red',width=5);d.text((ox,oy-30),nm,fill='blue')
im.save('tracksG.png')
