import numpy as np,sys
from PIL import Image
S='/home/user/slot-racing/';A=S+'godot/assets/';O=S+'m3d/'
import glob,os
for t,sz in [('asfalto',1024),('hierba',1024),('grava',1024),('escapatoria',1024),('hormigon',1024)]:
    for k,s,q in [('color',sz,80),('normal',sz,80),('arm',512,70)]:
        Image.open(f'{A}tex/{t}_{k}.jpg').convert('RGB').resize((s,s),Image.LANCZOS).save(f'{O}tex/{t}-{k[0]}.webp',quality=q,method=6)
os.makedirs(O+'deco',exist_ok=True)
for f in glob.glob(A+'decoraciones/*.png'): Image.open(f).convert('RGB').save(O+'deco/'+os.path.basename(f)[:-4]+'.webp',quality=84,method=6)
for n in ['arbol','pino','pinonero']:
    im=Image.open(f'{A}entorno/{n}.png');print(n,im.size,im.mode)
    im=im.convert('RGBA');im.thumbnail((640,768),Image.LANCZOS)
    im.save(f'{O}entorno/{n}.webp',quality=82,alpha_quality=90,method=6)
# cielo
b=open(A+'cielo/cielo_dia_4k.hdr','rb').read();i=b.index(b'\n\n')+2;j=b.index(b'\n',i);print(b[i:j]);h,w=2048,4096
d=np.frombuffer(b[j+1:],np.uint8);out=np.zeros((h,w,4),np.uint8);p=0
for y in range(h):
    assert d[p]==2 and d[p+1]==2;p+=4
    for c in range(4):
        x=0
        while x<w:
            n=int(d[p]);p+=1
            if n>128: n-=128;out[y,x:x+n,c]=d[p];p+=1
            else: out[y,x:x+n,c]=d[p:p+n];p+=n
            x+=n
f=out[...,:3].astype(np.float32)*np.exp2(out[...,3:].astype(np.float32)-136)
np.save(O+'../m3d_sky.npy',f[::1]) if False else None
print('max',f.max(),'media',f.mean(),'horizonte',f[1000:1024].mean((0,1)),'cenit',f[:200].mean((0,1)))
L=f.mean(2);y,x=np.unravel_index(L.argmax(),L.shape);print('sol uv',x/w,y/h)
# iluminación: el sol se recorta (lo pone la luz direccional) y se guarda en RGBE 512x256
g=np.minimum(f,12).reshape(256,8,512,8,3).mean((1,3));m=g.max(2);e=np.ceil(np.log2(np.maximum(m,1e-6)));r=np.concatenate([np.clip(g/np.exp2(e)[...,None]*255,0,255),(e+128)[...,None]],2).astype(np.uint8)
Image.fromarray(r[...,:3]).save(O+'tex/cielo-luz.png');Image.fromarray(r[...,3]).save(O+'tex/cielo-exp.png')
# fondo visible: lineal con hombro suave, gamma sRGB; se guarda la mitad superior y un poco bajo el horizonte
v=f*0.9;v=v/(1+v*0.28)*1.0;v=np.clip(v,0,1);s=np.where(v<=.0031308,v*12.92,1.055*v**(1/2.4)-.055)
Image.fromarray((s[:1152]*255).astype(np.uint8)).save(O+'tex/cielo.webp',quality=86,method=6)
