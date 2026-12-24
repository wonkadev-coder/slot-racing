# Escritor mínimo de GLB: mallas con atributos a medida y deformaciones (sin esqueleto: los pesos van en _PESO y los reparte el juego).
import json,struct
import numpy as np
def escribe(f,mallas,extra=None):
    J={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':list(range(len(mallas))),'extras':extra or {}}],'nodes':[],'meshes':[],'accessors':[],'bufferViews':[],'buffers':[]};B=bytearray()
    def ac(a,t,ct,tg=None,mm=False):
        while len(B)%4:B.append(0)
        b=a.tobytes();J['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':len(b),**({'target':tg} if tg else {})});B.extend(b);q={'bufferView':len(J['bufferViews'])-1,'componentType':ct,'count':len(a) if t!='SCALAR' else a.size,'type':t}
        if mm:q['min']=a.min(0).tolist();q['max']=a.max(0).tolist()
        J['accessors'].append(q);return len(J['accessors'])-1
    f4=lambda a:np.asarray(a,'<f4')
    for i,m in enumerate(mallas):
        A={'POSITION':ac(f4(m['p']),'VEC3',5126,34962,True),'NORMAL':ac(f4(m['n']),'VEC3',5126,34962)}
        if 'uv' in m:A['TEXCOORD_0']=ac(f4(m['uv']),'VEC2',5126,34962)
        for k,v in m.get('at',{}).items():v=f4(v);A[k]=ac(v,{1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4'}[1 if v.ndim==1 else v.shape[1]],5126,34962)
        pr={'attributes':A,'indices':ac(np.asarray(m['i'],'<u4').reshape(-1),'SCALAR',5125,34963)};me={'name':m['nom'],'primitives':[pr]}
        if m.get('mor'):
            pr['targets']=[{'POSITION':ac(f4(d),'VEC3',5126,34962,True),'NORMAL':ac(f4(n),'VEC3',5126,34962)} for _,d,n in m['mor']];me['extras']={'targetNames':[k for k,_,_ in m['mor']]};me['weights']=[0]*len(m['mor'])
        J['meshes'].append(me);J['nodes'].append({'mesh':i,'name':m['nom']})
    while len(B)%4:B.append(0)
    J['buffers']=[{'byteLength':len(B)}];j=json.dumps(J).encode();j+=b' '*(-len(j)%4)
    open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(B))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(B),0x004E4942)+B)
def normales(P,T):
    n=np.zeros_like(P);T=np.asarray(T);c=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]])
    for k in range(3):np.add.at(n,T[:,k],c)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
# caras (vértices, coordenadas de textura) → triángulos con los vértices repetidos en las costuras
def suelda(F,nuv):
    ix={};T=[];S=[]
    for v,u in F:
        q=[]
        for a,b in zip(v,u):
            k=(a,b)
            if k not in ix:ix[k]=len(S);S.append(k)
            q.append(ix[k])
        for i in range(1,len(q)-1):
            if len({q[0],q[i],q[i+1]})==3 and len({v[0],v[i],v[i+1]})==3:T.append((q[0],q[i],q[i+1]))
    return np.array(S),np.array(T)
