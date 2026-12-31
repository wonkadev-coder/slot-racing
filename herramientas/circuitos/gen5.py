import json,math
exec(open('an.py').read().split("T=json.load")[0])
exec("def resample"+open('an.py').read().split("def resample")[1].split("for nm,P in T.items():")[0])
CFG=[('de-1927','Eifelring',1,3.67),('us-1956','Seneca Glen',1,3.67),('bathurst','Blue Mountain Circuit',-1,3.67),('laguna','Monterey Hills',-1,3.67),('daytona','Florida Speedway',-1,3.67),('sebring','Highlands Airfield',1,3.67),('atlanta','Georgia Road Course',1,3.67)]
G=json.load(open('tracksG.json'))
RMIN=64    # radio mínimo en unidades de juego para que el carril interior sea practicable
def wr(a):
    while a>math.pi:a-=2*math.pi
    while a<-math.pi:a+=2*math.pi
    return a
def curv(Q,h):
    n=len(Q);ang=[math.atan2(Q[(i+1)%n][1]-Q[i][1],Q[(i+1)%n][0]-Q[i][0]) for i in range(n)]
    return [abs(wr(ang[(i+h)%n]-ang[(i-h)%n]))/(2*h*math.dist(Q[i],Q[(i+1)%n])+1e-9) for i in range(n)]
out=[]
for fid,name,cw,SC in CFG:
    RMIN=46 if fid=='mc-1929' else 64      # Mónaco va con dos carriles: admite curvas más cerradas
    osm=fid in G
    if osm:P=G[fid];f={'properties':{'length':round(sum(math.dist(P[i],P[(i+1)%len(P)]) for i in range(len(P))))}}
    else:
        f=[x for x in json.load(open('f1all.geojson'))['features'] if x['properties']['id']==fid][0];g=f['geometry']['coordinates']
        if g[0]==g[-1]:g=g[:-1]
        lat0=sum(p[1] for p in g)/len(g);lon0=sum(p[0] for p in g)/len(g);kx=111320*math.cos(math.radians(lat0))
        P=[((lo-lon0)*kx,-(la-lat0)*110950) for lo,la in g]
    area=sum(P[i][0]*P[(i+1)%len(P)][1]-P[(i+1)%len(P)][0]*P[i][1] for i in range(len(P)))
    if cw and (area>0)!=(cw>0):P=[P[0]]+P[:0:-1]
    Q,L=resample(P,2.0);Q=smooth(Q,3,2);n=len(Q);rm=RMIN/SC
    if osm:      # sin línea de meta en el mapa: se pone al 75 % de la recta más larga
        k0=curv(Q,3);run=0;bl=0;be=0
        for i in range(2*n):
            if k0[i%n]<1/350:run+=1
            else:
                if run>bl:bl=run;be=i
                run=0
        i0=int(be-bl*0.25)%n;Q=Q[i0:]+Q[:i0]
    # abrir las curvas demasiado cerradas: suavizado local repetido solo donde el radio no llega al mínimo
    for it in range(4000):
        k=curv(Q,3);bad=[i for i in range(n) if k[i]>1/rm]
        if not bad:break
        mark=set()
        for i in bad:
            for d in range(-10,11):mark.add((i+d)%n)
        Q=[((Q[(i-1)%n][0]+Q[i][0]*2+Q[(i+1)%n][0])/4,(Q[(i-1)%n][1]+Q[i][1]*2+Q[(i+1)%n][1])/4) if i in mark else Q[i] for i in range(n)]
    L2=sum(math.dist(Q[i],Q[(i+1)%n]) for i in range(n));k=curv(Q,3)
    seps=[]
    for i in range(0,n,4):
        best=1e9
        for j in range(0,n,4):
            if min((j-i)%n,(i-j)%n)>90:best=min(best,math.dist(Q[i],Q[j]))
        seps.append(best)
    seps.sort()
    st=[Q[i%n] for i in range(-110,60,4)];rest=[Q[i] for i in range(110,n-170,3)];clear=min(math.dist(a,b) for a in st for b in rest)*SC
    kk=curv(Q,3);straight=all(kk[i%n]<1/380 for i in range(-95,50))
    nost=clear<250 or not straight
    step=6;Pp=[Q[i] for i in range(0,n-step//2,step)];x0=min(p[0] for p in Pp);y0=min(p[1] for p in Pp)
    pts=[[round((x-x0)*SC),round((y-y0)*SC)] for x,y in Pp]
    out.append(" // trazado real clásico de GT y resistencia, %d m\n {name:'%s',sc:1,sm:%s,kr:480,gr:336,%spts:%s}"%(f['properties']['length'],name,'8,nl:2' if fid=='mc-1929' else '14','noSt:1,' if nost else '',json.dumps(pts,separators=(',',':'))))
    print('%-8s %-22s real %d m  queda %4.0f m -> %5.0f u  iter %4d  radio mín %3.0f u  sep mín %3.0f / p5 %3.0f u  hueco meta %3.0f u %s'%(fid,name,f['properties']['length'],L2,L2*SC,it,SC/max(k),seps[0]*SC,seps[len(seps)//20]*SC,clear,'(sin edificios)' if nost else ''))
open('tracks5.js','w').write(',\n'.join(out))
