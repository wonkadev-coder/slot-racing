# Fondo y luz del parque cerrado y el podio a partir de la foto 360° «Skidpan» de Poly Haven (dominio público).
# Uso: python paddock.py skidpan_4k.hdr skidpan_1k.hdr <m3d/tex>
import sys,numpy as np
from PIL import Image
def lee(f):
    b=open(f,'rb').read();i=b.index(b'\n\n')+2;j=b.index(b'\n',i);h,w=[int(x) for x in b[i:j].split()[1::2]];p=j+1;O=np.zeros((h,w,4),'u1');d=np.frombuffer(b,'u1')
    for y in range(h):
        p+=4
        for c in range(4):
            x=0
            while x<w:
                n=int(d[p]);p+=1
                if n>128:O[y,x:x+n-128,c]=d[p];p+=1;x+=n-128
                else:O[y,x:x+n,c]=d[p:p+n];p+=n;x+=n
    return O[:,:,:3].astype('f4')*np.exp2(O[:,:,3:].astype('f4')-136)
a,l,o=sys.argv[1:];e=lee(l);k=0.42/np.median(e[:e.shape[0]//2]);a=lee(a)*k;e=e*k
h=a.shape[0];c=a[:int(h*102/180)];y=c/(1+0.5*c)/1.7;y=np.clip(y,0,1);s=np.where(y<=0.0031308,y*12.92,1.055*y**(1/2.4)-0.055);Image.fromarray((s*255+0.5).astype('u1')).save(o+'/paddock.webp',quality=80,method=6)
H,W=e.shape[:2];q=e.reshape(H//4,4,W//4,4,3).mean((1,3));m=np.maximum(q.max(2),1e-6);x=np.ceil(np.log2(m));r=np.clip(q/np.exp2(x)[:,:,None]*255+.5,0,255);g=np.repeat((x+128)[:,:,None],3,2);Image.fromarray(np.concatenate([r,g],1).astype('u1')).save(o+'/paddock-luz.png',optimize=True)
i=np.unravel_index(q.max(2).argmax(),m.shape);print('sol: azimut',i[1]/q.shape[1]*360,'altura',90-i[0]/q.shape[0]*180,'máx',q.max())
