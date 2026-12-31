import json,math
exec(open('an.py').read().split("for nm,P in T.items():")[0].replace("T=json.load(open('tracks.json'))","T=json.load(open('tracksF.json'))"))
g=json.load(open('ricard.geojson'))['features'][0]['geometry']['coordinates'][:-1]
lat0=sum(p[1] for p in g)/len(g);lon0=sum(p[0] for p in g)/len(g);kx=111320*math.cos(math.radians(lat0))
T['ricard']=[((lo-lon0)*kx,-(la-lat0)*110950) for lo,la in g]
# la horquilla real de Hockenheim tiene 11 m de radio, que a nuestra escala no admite tres carriles: se abre a 26 m
def fillet(P,ia,ib,R):
    n=len(P);u=lambda p,q:((q[0]-p[0])/math.dist(p,q),(q[1]-p[1])/math.dist(p,q))
    d1=u(P[(ia-1)%n],P[ia%n]);d2=u(P[ib%n],P[(ib+1)%n]);B=P[ia%n];C=P[ib%n]
    den=d1[0]*d2[1]-d1[1]*d2[0];t=((C[0]-B[0])*d2[1]-(C[1]-B[1])*d2[0])/den;X=(B[0]+d1[0]*t,B[1]+d1[1]*t)
    phi=math.acos(max(-1,min(1,d1[0]*d2[0]+d1[1]*d2[1])));tl=R*math.tan(phi/2);sg=1 if den>0 else -1
    T1=(X[0]-d1[0]*tl,X[1]-d1[1]*tl);T2=(X[0]+d2[0]*tl,X[1]+d2[1]*tl);c=(T1[0]-sg*d1[1]*R,T1[1]+sg*d1[0]*R)
    a0=math.atan2(T1[1]-c[1],T1[0]-c[0]);arc=[(c[0]+R*math.cos(a0+sg*phi*k/24),c[1]+R*math.sin(a0+sg*phi*k/24)) for k in range(25)]
    i=ia
    while ((P[i%n][0]-T1[0])*d1[0]+(P[i%n][1]-T1[1])*d1[1])>0:i-=1
    j=ib
    while ((P[j%n][0]-T2[0])*d2[0]+(P[j%n][1]-T2[1])*d2[1])<0:j+=1
    Q=[P[k%n] for k in range(j,i+n+1)]+arc      # de la salida de la curva, toda la vuelta, hasta la entrada; y el arco nuevo
    print('fillet: quita',(ia-i),'+',(j-ib),'puntos, tangente a %.0f m del vértice'%tl);return Q
H=T['hocken'];ix=max(range(len(H)),key=lambda i:H[i][0]);T['hocken']=fillet(H,ix-8,ix+5,26)
CFG=[('tormo','Circuito de Levante',-1),('algarve','Autódromo do Barlavento',1),('mugello','Autodromo Toscano',1),('brands','Kent Park',1),('ricard','Circuit du Mistral',1),('hocken','Badenring',1),('zolder','Circuit Kempen',1)]
SC=3.67
def wr(a):
    while a>math.pi:a-=2*math.pi
    while a<-math.pi:a+=2*math.pi
    return a
out=[]
for nm,name,cw in CFG:
    P=T[nm];area=sum(P[i][0]*P[(i+1)%len(P)][1]-P[(i+1)%len(P)][0]*P[i][1] for i in range(len(P)))
    if (area>0)!=(cw>0):P=P[::-1]          # en pantalla (y hacia abajo), área positiva = sentido horario
    Q,L=resample(P,2.0);Q=smooth(Q,4,3);n=len(Q)
    ang=[math.atan2(Q[(i+1)%n][1]-Q[i][1],Q[(i+1)%n][0]-Q[i][0]) for i in range(n)]
    k=[abs(wr(ang[(i+3)%n]-ang[(i-3)%n]))/12 for i in range(n)]
    run=0;bl=0;be=0
    for i in range(2*n):
        if k[i%n]<1/350:run+=1
        else:
            if run>bl:bl=run;be=i
            run=0
    i0=int(be-bl*0.25)%n;Q=Q[i0:]+Q[:i0]
    # sitio para tribuna y boxes: distancia de la recta de meta al resto del circuito
    st=[Q[i%n] for i in range(-int(bl*0.7),int(bl*0.2),4)];rest=[Q[i] for i in range(int(bl*0.25)+40,n-int(bl*0.75)-40,3)]
    clear=min(math.dist(a,b) for a in st for b in rest)*SC
    seps=[]
    for i in range(0,n,4):
        best=1e9
        for j in range(0,n,4):
            if min((j-i)%n,(i-j)%n)>90:best=min(best,math.dist(Q[i],Q[j]))
        seps.append(best)
    step=6;Pp=[Q[i] for i in range(0,n-step//2,step)];x0=min(p[0] for p in Pp);y0=min(p[1] for p in Pp)
    pts=[[round((x-x0)*SC),round((y-y0)*SC)] for x,y in Pp];nost=clear<250
    out.append(" // trazado real (OpenStreetMap), %d m\n {name:'%s',sc:1,sm:16,kr:480,gr:336,%spts:%s}"%(round(L),name,'noSt:1,' if nost else '',json.dumps(pts,separators=(',',':'))))
    print('%-8s %-24s %4.0f m -> %5.0f u  recta %3d m  sep mín %3.0f u  radio mín %2.0f u  hueco en meta %3.0f u %s'%(nm,name,L,L*SC,bl*2,min(seps)*SC,SC/max(k),clear,'(sin edificios)' if nost else ''))
open('tracks3.js','w').write(',\n'.join(out))
