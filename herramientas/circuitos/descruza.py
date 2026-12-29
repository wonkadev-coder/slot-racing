# Deshace los cruces de un circuito y separa los tramos que quedan demasiado juntos, tocando lo menos posible el resto.
# Uso: python3 herramientas/circuitos/descruza.py index.html «Nombre»:sep[:meta] …   (sep: distancia mínima entre centros, en anchos de pista; meta: la distancia junto a la recta de meta)
# Reescribe pts en index.html. El punto 0 (la meta) no se mueve. Después hay que regenerar servidor/pistas.json.
import re,sys
import numpy as np
H=12.
def remu(P,h):
    Q=np.vstack([P,P[:1]]);c=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))];n=int(round(c[-1]/h));s=np.arange(n)*c[-1]/n
    return np.c_[np.interp(s,c,Q[:,0]),np.interp(s,c,Q[:,1])]
def cruces(P):
    n=len(P);A=P;B=np.roll(P,-1,0);r=B-A;o=[]
    for i in range(n):
        q=np.arange(i+2,n-(i==0));d=A[q]-A[i];s=r[q];k=r[i,0]*s[:,1]-r[i,1]*s[:,0]
        with np.errstate(all='ignore'): t=(d[:,0]*s[:,1]-d[:,1]*s[:,0])/k;u=(d[:,0]*r[i,1]-d[:,1]*r[i,0])/k
        o+=[(i,int(j)) for j in q[(t>=0)&(t<1)&(u>=0)&(u<1)]]
    return o
def suave(U,sg):
    n=len(U);f=np.fft.fftfreq(n);g=np.exp(-2*(np.pi*f*sg)**2);return np.fft.ifft(np.fft.fft(U,axis=0)*g[:,None],axis=0).real
def radio(P):
    a,b=np.roll(P,3,0),np.roll(P,-3,0);u=P-a;v=b-P;an=np.abs(np.arctan2(u[:,0]*v[:,1]-u[:,1]*v[:,0],(u*v).sum(1)));return (np.hypot(*u.T)+np.hypot(*v.T))/2/np.maximum(an,1e-9)
def pares(P,D,W,meta):
    n=len(P);L=n*H;out=[];ar=np.arange(n)*H
    for i in range(0,n,2):
        e=np.abs(ar-ar[i]);e=np.minimum(e,L-e);d=np.hypot(P[:,0]-P[i,0],P[:,1]-P[i,1]);m=min(i,n-i)*H;mj=np.minimum(ar,L-ar)
        lim=np.where(((m<650)|(mj<650))&(e>1100),meta,D);k=np.where((e>2.5*W)&(e>1.75*d)&(d<lim))[0]
        out+=[(i,int(j),d[j],lim[j]) for j in k if j>i]
    return out
def arregla(P,W,D,meta,Rm):
    P=remu(P,H)
    while True:
        c=cruces(P)
        if not c: break
        i,j=c[0];r=int(W*0.9/H);print('   cruce',round(i/len(P),3),round(j/len(P),3));P=remu(np.vstack([P[:i-r],P[i+r:j-r][::-1],P[j+r:]]),H)
    P0=P[0].copy()
    for it in range(500):
        n=len(P);m=np.minimum(np.arange(n),n-np.arange(n))*H;fijo=np.clip((m-420)/250,0,1);U=np.zeros((n,2));q=pares(P,D,W,meta)
        for i,j,d,l in q:
            v=(P[j]-P[i])/max(d,1e-6)*(l-d)*0.5;a,b=fijo[i],fijo[j];s=max(a+b,.2);U[i]-=v*2*a/s;U[j]+=v*2*b/s
        if q:
            t=suave(U,110/H);mx=np.hypot(*t.T).max();P=P+t*fijo[:,None]*min(1,5/max(mx,1e-9))
        R=radio(P);w=np.clip((Rm-R)/Rm*2,0,1)*np.clip(m/60,0,1)
        if w.max()>0:
            w=suave(np.c_[w,w],40/H)[:,0]*2;w=np.clip(w,0,1);P=P+(suave(P,36/H)-P)*w[:,None]
        P=remu(P,H)
        if not q and R.min()>=Rm*0.97: break
    print('   vueltas',it,'pares',len(q),'radio',round(R.min()/W,2),'largo',round(len(P)*H),'meta movida',np.round(P[0]-P0,1));return P
if __name__=='__main__':
    f=sys.argv[1];S=open(f,encoding='utf8').read()
    for a in sys.argv[2:]:
        nm,*z=a.split(':');D=float(z[0]);M=float(z[1]) if len(z)>1 else D
        m=re.search(r"(\{name:'"+re.escape(nm)+r"'[^\[]*pts:)(\[\[.*?\]\])",S);X=np.array(eval(m[2]),float);W=56. if 'nl:2' in m[1] else 74.
        print(nm,len(X),'puntos');P=arregla(X,W,D*W,M*W,W*0.95)
        paso=max(1,round(44/H));K=P[::paso]
        S=S[:m.start(2)]+'['+','.join('[%d,%d]'%(round(x),round(y)) for x,y in K)+']'+S[m.end(2):]
    open(f,'w',encoding='utf8').write(S)
