# Lectura de los datos libres (CC0) de MakeHuman que reparte el paquete npm «ara3d-data»: cuerpo base, deformaciones y prendas ajustables.
import gzip,struct,json,os
import numpy as np
TY={'Uint32Array':'<u4','Float32Array':'<f4','Uint8Array':'u1','Uint16Array':'<u2','Int32Array':'<i4','Int16Array':'<i2'}
def lee(f):
    d=gzip.decompress(open(f,'rb').read());n=struct.unpack('<I',d[4:8])[0];j=json.loads(d[8:8+n]);o=8+n;o+=(-o)%4
    A=j.get('arrays') or j['meta']['arrays'];r={a['name']:np.frombuffer(d,TY[a['type']],a['length'],o+a['offset']) for a in A};return j['meta'],r
class MH:
    def __init__(s,A):
        s.A=A;s.C={};s.m,b=lee(A+'/base.pack');s.P=b['positions'].reshape(-1,3).astype(float).copy();s.F=b['faceVerts'].reshape(-1,4);s.FU=b['faceUVs'].reshape(-1,4);s.UV=b['uvs'].reshape(-1,2);s.reg=b['regions'];s.b=b
        s.tm,t=lee(A+'/targets.pack');q=lambda a,b:(t[a].astype(np.uint16)|(t[b].astype(np.uint16)<<8)).astype(np.int16).astype(float);s.ti=t['idx'];s.tv=np.stack([q('xlo','xhi'),q('ylo','yhi'),q('zlo','zhi')],1);s.T=s.tm['targets']
    def morf(s,n):
        if n not in s.C:
            o,k,e=s.T[n];i=np.cumsum(s.ti[o:o+k].astype(np.int64)-(s.ti[o:o+k]>32767)*65536);d=np.zeros_like(s.P);d[i]=((np.cumsum(s.tv[o:o+k],0)+32768)%65536-32768)*e;s.C[n]=d      # guardado por diferencias
        return s.C[n]
    def prenda(s,n):
        m,r=lee(s.A+'/proxies/'+n+'.pack');return m,r
    def ajusta(s,pr,P):
        m,r=pr;R=r['refs'].reshape(-1,3);W=r['weights'].reshape(-1,3);O=r['offsets'].reshape(-1,3);e=[abs(P[a][i]-P[b][i])/c for i,(a,b,c) in enumerate(m['scale'])] if m.get('scale') else [1,1,1]
        return (P[R]*W[:,:,None]).sum(1)+O*np.array(e)
    def caras(s,pr):
        r=pr[1];fs=r['faceSizes'];i=0;F=[]
        for k in map(int,fs):F.append((r['faceVerts'][i:i+k].tolist(),r['faceUVs'][i:i+k].tolist()));i+=k
        return F,r['uvs'].reshape(-1,2)
