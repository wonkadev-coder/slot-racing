import json,math,sys
sys.path.insert(0,'.')
exec(open('an.py').read().split("for nm,P in T.items():")[0])
CFG={'lonato':('Karting Riva Sud',7.5),'genk':('Karting Limburgo',7.5),'sarno':('Kartódromo Vesubio',6.5),'lemans':('Karting La Sarthe',7.0),'pfi':('Karting Lincoln',9.0)}
def wr(a):
    while a>math.pi:a-=2*math.pi
    while a<-math.pi:a+=2*math.pi
    return a
out=[]
for nm,(name,sc) in CFG.items():
    Q,L=resample(T[nm],1.0);Q=smooth(Q,3,2);n=len(Q)
    ang=[math.atan2(Q[(i+1)%n][1]-Q[i][1],Q[(i+1)%n][0]-Q[i][0]) for i in range(n)]
    k=[abs(wr(ang[(i+3)%n]-ang[(i-3)%n]))/6 for i in range(n)]
    run=0;bl=0;be=0
    for i in range(2*n):
        if k[i%n]<1/120:run+=1
        else:
            if run>bl:bl=run;be=i
            run=0
    i0=int(be-bl*0.22)%n            # meta al 78 % de la recta más larga
    Q=Q[i0:]+Q[:i0];step=9;P=[Q[i] for i in range(0,n-step//2,step)]
    x0=min(p[0] for p in P);y0=min(p[1] for p in P)
    pts=[[round((x-x0)*sc),round((y-y0)*sc)] for x,y in P]
    out.append(" // trazado real de karting (OpenStreetMap), %d m, a %.1f u/m\n {name:'%s',sc:1,sm:12,kr:120,gr:80,noSt:1,pts:%s}"%(round(L),sc,name,json.dumps(pts,separators=(',',':'))))
    print(nm,name,len(pts),'pts','long %d u'%(L*sc))
open('tracks.js','w').write(',\n'.join(out))
