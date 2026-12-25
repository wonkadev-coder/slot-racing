import json,math
T=json.load(open('tracks.json'))
def resample(P,step):
    n=len(P);cum=[0]
    for i in range(n):cum.append(cum[-1]+math.dist(P[i],P[(i+1)%n]))
    L=cum[-1];m=int(L/step);out=[];j=0
    for k in range(m):
        s=k*L/m
        while cum[j+1]<s:j+=1
        f=(s-cum[j])/(cum[j+1]-cum[j]);a=P[j];b=P[(j+1)%n];out.append((a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f))
    return out,L
def smooth(P,it,w):
    n=len(P)
    for _ in range(it):P=[(sum(P[(i+d)%n][0] for d in range(-w,w+1))/(2*w+1),sum(P[(i+d)%n][1] for d in range(-w,w+1))/(2*w+1)) for i in range(n)]
    return P
for nm,P in T.items():
    Q,L=resample(P,1.0);Q=smooth(Q,3,2);n=len(Q)
    # radio mínimo y separación mínima entre tramos no contiguos (más de 45 m de pista entre ambos)
    ang=[math.atan2(Q[(i+1)%n][1]-Q[i][1],Q[(i+1)%n][0]-Q[i][0]) for i in range(n)]
    def wr(a):
        while a>math.pi:a-=2*math.pi
        while a<-math.pi:a+=2*math.pi
        return a
    k=[abs(wr(ang[(i+3)%n]-ang[(i-3)%n]))/6 for i in range(n)];rmin=1/max(k)
    seps=[]
    for i in range(0,n,2):
        best=1e9
        for j in range(0,n,2):
            d=min((j-i)%n,(i-j)%n)
            if d>45:best=min(best,math.dist(Q[i],Q[j]))
        seps.append(best)
    seps.sort()
    # recta más larga
    run=0;bl=0;be=0
    for i in range(2*n):
        if k[i%n]<1/120:run+=1
        else:
            if run>bl:bl=run;be=i
            run=0
    print('%-7s L=%4.0f m  radio mín %.1f m  sep mín %.1f / p2 %.1f / p10 %.1f m  recta %d m (acaba en %d)'%(nm,L,rmin,seps[0],seps[len(seps)//50],seps[len(seps)//10],bl,be%n))
