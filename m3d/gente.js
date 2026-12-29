// Personas: pilotos, mecánicos y público. Un cuerpo con mono, botas, guantes, casco o gorra; se coloca por objetivos (dónde van manos, pies y cadera) y no hueso a hueso.
// Hay dos formas de dibujarlo: con esqueleto (los pilotos de las escenas de llegada) y en grupo, con las posturas ya calculadas en una textura (mecánicos y público: una sola orden de dibujo).
import {T,BASE,RUIDO,RU,lim,mez,suave,textura} from './util.js';
import {cara,caraDe,pielDe} from './cara.js';
import {arte,arteTraje,pliegues,matPiloto} from './mono.js';
import {refina,ejeMano,casco,aplauso} from './ropa.js';
export {agarraTrofeo,agarraBotella,palma,aplauso} from './ropa.js';
const GORRA=1.70;       // altura a la que empieza la gorra: el pelo de encima no se dibuja
const V3=T.Vector3,Q4=T.Quaternion,gl=new T.GLTFLoader();gl.setMeshoptDecoder(T.MeshoptDecoder);
export const PIE={traje:0,bota_l:1,bota_r:1,manos:2,cabeza:3,pelo:4,ojos:5,gorra:6,visera_gorra:7,casco:8,visera:9,cuello:10,civpiel_a:11,civpiel_b:11,civpiel_c:11,civtinte:12,civropa:13,civropa_z:13,civpelo:14,civpelo_c:14,civojos:15,cinturon:16,punos:17,hans:18,faldon:19};
const cache={};
// deja el modelo en una sola malla por nivel: posiciones en metros en la postura de partida, a qué hueso va cada punto y qué pieza es
// el modelo venía con los brazos cortos para su altura: se alargan en la postura de partida (el brazo 4,6 cm y el antebrazo 1,2)
function largo(c){const {ix,H,nb,pa,P,SI,SW}=c,n=P.length/3,v=new V3();for(const s of ['l','r']){const a=ix.get('upperarm_'+s),b=ix.get('lowerarm_'+s),m=ix.get('hand_'+s),A=H[a].clone(),B=H[b].clone(),M=H[m].clone(),e1=B.clone().sub(A),e2=M.clone().sub(B),l1=e1.length(),l2=e2.length();e1.normalize();e2.normalize();const D=e1.clone().multiplyScalar(0.046),D2=D.clone().addScaledVector(e2,0.012),man=new Set([m]);for(let k=0;k<nb.length;k++)for(let j=pa[k];j>=0;j=pa[j])if(j===m){man.add(k);break;}
    for(let k=0;k<n;k++){let x=0,y=0,z=0;for(let j=0;j<4;j++){const w=SW[k*4+j],h=SI[k*4+j];if(!w)continue;if(h===a){const t=w*0.046*lim(v.set(P[k*3],P[k*3+1],P[k*3+2]).sub(A).dot(e1)/l1,0,1);x+=e1.x*t;y+=e1.y*t;z+=e1.z*t;}else if(h===b){const t=0.012*lim(v.set(P[k*3],P[k*3+1],P[k*3+2]).sub(B).dot(e2)/l2,0,1);x+=w*(D.x+e2.x*t);y+=w*(D.y+e2.y*t);z+=w*(D.z+e2.z*t);}else if(man.has(h)){x+=w*D2.x;y+=w*D2.y;z+=w*D2.z;}}P[k*3]+=x;P[k*3+1]+=y;P[k*3+2]+=z;}
    H[b].add(D);for(const k of man)H[k].add(D2);}}
// la gorra del modelo parecía un casco de obra: el frontal sube recto, la copa se aplana y la visera sale más y se curva hacia los lados
function gorra(c){const {P,PZ}=c;for(let k=0;k<PZ.length;k++){const z=PZ[k];if(z!==6&&z!==7)continue;const i=k*3,x=P[i],y=P[i+1],w=P[i+2];if(z===6){const h=lim((y-1.70)/0.097,0,1),f=suave((w-0.02)/0.12);P[i+1]=y+0.010*f*h-0.006*h*h*(1-f);P[i+2]=w+0.006*f*Math.sin(h*PI);}else{const u=lim((w-0.105)/0.131,0,1);P[i+2]=w+u*0.020;P[i+1]=y+0.004*u-0.012*u*u-(x/0.087)**2*0.020*suave(u*1.6);P[i]=x*(1-0.05*u);}}}
// el brazo gira por dentro: a lo largo del brazo y del antebrazo hay huesos de reparto, para que el hombro no se retuerza al doblar el codo ni la muñeca al volver la palma
const REPA=[['upperarm','bra1','bra2',0,0.5,1],['lowerarm','ant1','ant2',1,0.5,1]];
function brazos(c){const {ix,H,nb,pa,P,SI,SW}=c;for(const s of ['l','r'])for(const [h,a,b] of REPA)for(const k of [a,b]){const j=ix.get(h+'_'+s);ix.set(k+'_'+s,nb.length);nb.push(k+'_'+s);H.push(H[j].clone());pa.push(j);}
  const n=P.length/3,v=new V3(),L=[];for(const s of ['l','r'])for(const [h,a,b] of REPA){const i=k=>ix.get(k+'_'+s),o=H[i(h)],e=new V3().subVectors(H[i(h==='upperarm'?'lowerarm':'hand')],o),l=e.length();e.normalize();L[i(h)]={o,e,l,q:h==='upperarm'?[i(a),i(b),i(h)]:[i(h),i(a),i(b)]};}
  for(let k=0;k<n;k++){let hay=0;for(let j=0;j<4;j++)if(SW[k*4+j]>0&&L[SI[k*4+j]])hay=1;if(!hay)continue;const W=new Map(),m=(b,w)=>{if(w>0)W.set(b,(W.get(b)||0)+w);};
    for(let j=0;j<4;j++){const b=SI[k*4+j],w=SW[k*4+j],q=L[b];if(!w)continue;if(!q){m(b,w);continue;}const t=lim(v.set(P[k*3],P[k*3+1],P[k*3+2]).sub(q.o).dot(q.e)/q.l,0,1)*2;m(q.q[0],w*Math.max(0,1-t));m(q.q[1],w*(1-Math.abs(t-1)));m(q.q[2],w*Math.max(0,t-1));}
    const r=[...W].sort((a,b)=>b[1]-a[1]).slice(0,4),z=r.reduce((a,e)=>a+e[1],0)||1;for(let j=0;j<4;j++){SI[k*4+j]=r[j]?r[j][0]:0;SW[k*4+j]=r[j]?r[j][1]/z:0;}}
  c.bis={};for(const s of ['l','r']){const h=k=>H[ix.get(k+'_'+s)],a=h('lowerarm').clone().sub(h('upperarm')).normalize(),b=h('hand').clone().sub(h('lowerarm')).normalize(),e=a.clone().cross(b).normalize();c.bis[s]={ua:base(new T.Matrix4(),a,e).transpose(),la:base(new T.Matrix4(),b,e).transpose()};}}
const base=(M,d,h)=>M.makeBasis(d,h,_e.crossVectors(d,h)),_e=new V3(),PO=Array.from({length:13},(_,i)=>(i-6)/6*1.15);
export const cuerpo=niv=>cache[niv]||(cache[niv]=gl.loadAsync(BASE+'gente/'+(isNaN(niv)?niv:'piloto-'+niv)+'.glb').then(g=>{g.scene.updateMatrixWorld(true);const ms=[];g.scene.traverse(o=>{if(o.isSkinnedMesh)ms.push(o);});
  const nb=[],ix=new Map(),b0=ms[0].skeleton.bones;for(const b of b0){ix.set(b.name,nb.length);nb.push(b.name);}
  const H=b0.map(b=>new V3().setFromMatrixPosition(b.matrixWorld)),pa=b0.map(b=>b.parent&&ix.has(b.parent.name)?ix.get(b.parent.name):-1),P=[],N=[],U=[],SI=[],SW=[],PZ=[],I=[],v=new V3(),n=new V3(),mm=new T.Matrix4(),mt=new T.Matrix4();
  for(const m of ms){const a=m.geometry.attributes,o=P.length/3,q=m.name.replace(/\d+$/,'').replace(/_$/,''),pz=PIE[q]??PIE[m.name]??0,mapa=m.skeleton.bones.map(b=>ix.get(b.name));
    for(let i=0;i<a.position.count;i++){v.fromBufferAttribute(a.position,i);m.applyBoneTransform(i,v);v.applyMatrix4(m.matrixWorld);P.push(v.x,v.y,v.z);
      n.fromBufferAttribute(a.normal,i);let w0=-1,b=0;for(let k=0;k<4;k++){const w=a.skinWeight.getComponent(i,k);SI.push(mapa[a.skinIndex.getComponent(i,k)]);SW.push(w);if(w>w0){w0=w;b=a.skinIndex.getComponent(i,k);}}
      const s=m.skeleton;mt.multiplyMatrices(s.bones[b].matrixWorld,s.boneInverses[b]).multiply(m.bindMatrix);n.transformDirection(mt);N.push(n.x,n.y,n.z);U.push(a.uv?a.uv.getX(i):0,a.uv?a.uv.getY(i):0);PZ.push(pz);}
    const id=m.geometry.index;for(let i=0;i<id.count;i++)I.push(o+id.getX(i));}
  const c={nb,ix,H,pa,P,N,U,SI,SW,PZ,I};largo(c);if(niv===0){gorra(c);refina(c);}else c.mano={l:ejeMano(c,'l'),r:ejeMano(c,'r')};brazos(c);return c;}));
export function geoDe(c,quita){const g=new T.BufferGeometry(),fuera=new Set(quita.map(k=>PIE[k])),I=[];for(let i=0;i<c.I.length;i+=3)if(!fuera.has(c.PZ[c.I[i]]))I.push(c.I[i],c.I[i+1],c.I[i+2]);
  const m=new Map(),J=I.map(k=>{if(!m.has(k))m.set(k,m.size);return m.get(k);}),K=[...m.keys()],f=(A,n)=>{const r=new Float32Array(K.length*n);K.forEach((k,i)=>{for(let j=0;j<n;j++)r[i*n+j]=A[k*n+j];});return new T.BufferAttribute(r,n);};
  g.setAttribute('position',f(c.P,3));g.setAttribute('normal',f(c.N,3));g.setAttribute('uv',f(c.U,2));g.setAttribute('aPz',f(c.PZ,1));g.setAttribute('skinIndex',new T.BufferAttribute(new Uint16Array(f(c.SI,4).array),4));g.setAttribute('skinWeight',f(c.SW,4));g.setIndex(J);return g;}

// ---- posturas: la cadera, hacia dónde va la espalda, manos y pies en metros (x: su izquierda, y: arriba, z: hacia delante) ----
const LADO=[['l',1],['r',-1]],_a=new V3(),_b=new V3(),_c=new V3(),_d=new V3(),_q=new Q4(),_q2=new Q4(),_m1=new T.Matrix4(),_m2=new T.Matrix4(),PI=Math.PI;
// dos huesos que llegan a un punto doblando hacia un lado
function alcanza(o,t,l1,l2,polo,m,f){_a.subVectors(t,o);const d=lim(_a.length(),Math.abs(l1-l2)+0.01,l1+l2-0.004);_a.normalize();const x=(l1*l1-l2*l2+d*d)/(2*d),h=Math.sqrt(Math.max(0,l1*l1-x*x));_b.copy(polo).addScaledVector(_a,-polo.dot(_a)).normalize();m.copy(o).addScaledVector(_a,x).addScaledVector(_b,h);f.copy(o).addScaledVector(_a,d);}
export const REP={cad:[0,0.95,0],rol:0,esp:[0,1,0.03],giro:0,cab:[0,0,1],mi:[0.3,0.88,0.1],md:[-0.3,0.88,0.1],pi:[0.12,0.09,-0.02],pd:[-0.12,0.09,-0.02],ci:[0.6,-0.3,-0.75],cd:[-0.6,-0.3,-0.75],ri:[0.18,0,1],rd:[-0.18,0,1],puno:0.35,plano:0,fi:0,fd:0,pui:null,pud:null,ini:0,ind:0,oi:[0,0,0,0,0,0,0],od:[0,0,0,0,0,0,0]};
// pui y pud: puño de cada mano si no es el mismo; ini e ind: índice estirado; oi y od: mano orientada [dedos xyz, palma xyz, cuánto manda]
export const mezcla=(A,B,t)=>{const r={},pu=k=>k==='pui'||k==='pud';for(const k in REP){const a=A[k]??(pu(k)?A.puno:null)??REP[k]??REP.puno,b=B[k]??(pu(k)?B.puno:null)??REP[k]??REP.puno;r[k]=Array.isArray(a)?a.map((v,i)=>v+(b[i]-v)*t):a+(b-a)*t;}return r;};
// movimiento con posturas clave: K=[[segundo, postura]…] → t => postura. Las curvas pasan por cada clave sin pararse en ella, las manos van en arco alrededor del hombro
// (no en línea recta) y cada parte del cuerpo llega un poco después que la anterior: primero la cadera, luego la espalda, la cabeza, los brazos y al final las muñecas
const RET={cad:0,rol:0,pi:0,pd:0,ri:0,rd:0,esp:0.02,giro:0.02,cab:0.05,mi:0.05,md:0.05,ci:0.05,cd:0.05,oi:0.09,od:0.09},hom=(c,e,z)=>{const l=Math.hypot(...e)||1;return [c[0]+e[0]/l*0.49+z*0.20,c[1]+e[1]/l*0.49,c[2]+e[2]/l*0.49+0.02];};
export function pista(K){const n=K.length,T0=K.map(k=>k[0]),C=[],nom=Object.keys(REP),pu=k=>k==='pui'||k==='pud',Q=K.map(([,p])=>{const o={};for(const k of nom)o[k]=p[k]??(pu(k)?p.puno:null)??REP[k]??REP.puno;return o;});
  for(const k of ['oi','od'])Q.forEach((q,i)=>{if(q[k][6]>0)return;let m=null;for(let d=1;d<n&&!m;d++)for(const j of [i-d,i+d])if(Q[j]&&Q[j][k][6]>0){m=Q[j][k];break;}if(m)q[k]=[...m.slice(0,6),0];});
  for(const [k,z] of [['mi',1],['md',-1]])for(const q of Q){const h=hom(q.cad,q.esp,z),d=q[k].map((v,i)=>v-h[i]);q['_'+k]=[...d,Math.hypot(...d)];}
  const mete=(k,j,L)=>{const m=L.map((v,i)=>{const a=i?(v-L[i-1])/(T0[i]-T0[i-1]):0,b=i<n-1?(L[i+1]-v)/(T0[i+1]-T0[i]):0;if(!i||i===n-1)return 0;const c=(a+b)/2;return a*b<=0?c*0.35:Math.sign(c)*Math.min(Math.abs(c),3*Math.min(Math.abs(a),Math.abs(b)));});C.push([k,j,L,m]);};
  for(const k of nom){const kk=k==='mi'||k==='md'?'_'+k:k;if(Array.isArray(Q[0][kk]))for(let j=0;j<Q[0][kk].length;j++)mete(kk,j,Q.map(q=>q[kk][j]));else mete(kk,-1,Q.map(q=>q[kk]));}
  return t=>{const o={},busca=u=>{let i=0;while(i<n-2&&u>=T0[i+1])i++;const h=T0[i+1]-T0[i]||1;return [i,h,lim((u-T0[i])/h,0,1)];},me={};
    for(const [k,j,L,m] of C){const re=RET[k.replace('_','')]||0,[i,h,x]=me[re]||(me[re]=busca(t-re)),x2=x*x,x3=x2*x,v=n<2?L[0]:(2*x3-3*x2+1)*L[i]+(x3-2*x2+x)*h*m[i]+(3*x2-2*x3)*L[i+1]+(x3-x2)*h*m[i+1];if(j<0)o[k]=v;else (o[k]||(o[k]=[]))[j]=v;}
    for(const [k,z] of [['mi',1],['md',-1]]){const h=hom(o.cad,o.esp,z),d=o['_'+k],l=Math.hypot(d[0],d[1],d[2])||1;o[k]=h.map((v,i)=>v+d[i]/l*d[3]);delete o['_'+k];}return o;};}
// andar: s son los metros recorridos y k (0–1) cuánto se anda; los pies se clavan en el suelo mientras apoyan, primero el talón, y al final se despegan rodando sobre la punta
export function anda(s,k=1,paso=0.64){const C=2*paso,AP=0.62,pie=f=>{f-=Math.floor(f);if(f<AP){const u=f/AP,z=paso*0.52-f*C,ta=lim(1-u/0.16,0,1),pu=suave((u-0.62)/0.38);return [z*k,0.09+(0.012*ta+0.085*pu*pu)*k,(-0.30*ta+0.72*pu)*k];}
    const u=(f-AP)/(1-AP),e=suave(u),z0=paso*0.52-AP*C;return [mez(z0,paso*0.52,e)*k,0.09+(mez(0.085,0.012,u)+0.055*Math.sin(u*PI))*k,(mez(0.72,-0.30,suave(u*1.15))+0.10*Math.sin(u*PI))*k];};
  const f=s/C,i=pie(f),d=pie(f+0.5),w=2*PI*f,b=Math.cos(w-0.5),o={...REP};o.cad=[Math.sin(w-0.05)*0.022*k,0.95-0.030*k-Math.cos(2*w-0.35)*0.013*k,0];o.esp=[-Math.sin(w-0.05)*0.018*k,1,0.03+0.025*k];o.giro=b*-0.10*k;o.cab=[b*0.03*k,-0.01,1];o.pi=[0.085+0.03*(1-k),i[1],i[0]];o.pd=[-0.085-0.03*(1-k),d[1],d[0]];o.fi=i[2];o.fd=d[2];o.ri=[0.10,0,1];o.rd=[-0.10,0,1];
  o.mi=[0.275,0.87+0.035*Math.max(0,-b)*k,0.045-0.18*b*k];o.md=[-0.275,0.87+0.035*Math.max(0,b)*k,0.045+0.18*b*k];o.ci=[0.35,-0.1,-1];o.cd=[-0.35,-0.1,-1];o.puno=0.34;return o;}
// correr: ciclo de dos zancadas (ZAN metros); el pie pisa por delante, empuja atrás, sube el talón y vuelve; los brazos van al contrario, doblados
export const ZAN=2.1;
export function corre(f){const AP=0.36,pie=f=>{f-=Math.floor(f);if(f<AP){const u=f/AP;return [mez(0.36,0.36-ZAN*AP,u),0.09+0.10*suave((u-0.6)/0.4),0.75*suave((u-0.55)/0.45)-0.18*(1-u)*(1-u)];}const u=(f-AP)/(1-AP),e=suave(u);return [mez(0.36-ZAN*AP,0.36,e),mez(0.19,0.10,u)+0.30*Math.sin(Math.min(1,u*1.15)*PI)**1.3,mez(0.95,-0.18,suave(u*1.1))];},i=pie(f),d=pie(f+0.5),b=Math.cos(2*PI*f-0.2),v=-Math.cos(4*PI*(f-0.18)),o={...REP};
  o.cad=[0,0.905+0.030*v,0];o.esp=[0,1,0.17];o.giro=b*-0.20;o.cab=[0,-0.02,1];o.pi=[0.09,i[1],i[0]];o.pd=[-0.09,d[1],d[0]];o.fi=i[2];o.fd=d[2];o.ri=[0.06,0.1,1];o.rd=[-0.06,0.1,1];o.mi=[0.26-0.05*Math.max(0,-b),1.08-0.12*b,0.12-0.25*b];o.md=[-0.26+0.05*Math.max(0,b),1.08+0.12*b,0.12+0.25*b];o.ci=[0.35,-0.5,-1];o.cd=[-0.35,-0.5,-1];o.puno=0.7;return o;}
// las ocho fases para la gente que va por texturas: zancada(metros corridos, primera fase) → [postura, siguiente, mezcla]
export const FASES=Object.fromEntries(Array.from({length:8},(_,i)=>['cor'+i,corre(i/8)]));
export const zancada=(s,k0)=>{const f=(s/ZAN-Math.floor(s/ZAN))*8,i=Math.floor(f)%8;return [k0+i,k0+(i+1)%8,f-Math.floor(f)];};
// nadie se queda quieto del todo: respira, cambia el peso de pierna y las manos nunca están clavadas en el aire
export function vivo(p,t,s=0,k=1){const o={...p},n=(a,b)=>Math.sin(t*a+s*b)*0.6+Math.sin(t*a*1.73+s*b*2.1+1)*0.4,c=p.cad||REP.cad,e=p.esp||REP.esp,h=p.cab||REP.cab,pe=n(0.62,3),w=Math.sign(pe)*suave(Math.abs(pe)*1.5)*k,c0=w*0.028,r1=Math.sin(t*1.9+s),re=r1*0.003,m=(q,b)=>[q[0]+n(1.3,b)*0.010*k+c0*0.8,q[1]+n(1.1,b+2)*0.008*k+re,q[2]+n(0.9,b+4)*0.010*k],pi=p.pi||REP.pi,pd=p.pd||REP.pd;
  o.cad=[c[0]+c0,c[1]-(1-Math.abs(w))*0.004*k-0.002,c[2]+n(0.4,5)*0.006*k];o.rol=(p.rol||0)+w*0.055;o.esp=[e[0]-c0*0.75+n(0.7,7)*0.008*k,e[1],e[2]+r1*0.006];o.giro=(p.giro||0)+n(0.47,9)*0.035*k;o.cab=[h[0]+n(0.8,11)*0.07*k,h[1]+n(0.9,13)*0.025*k,h[2]];o.mi=m(p.mi||REP.mi,17);o.md=m(p.md||REP.md,19);
  // la pierna sin peso se dobla y la rodilla cae hacia fuera
  const ri=p.ri||REP.ri,rd=p.rd||REP.rd;o.ri=[ri[0]+Math.max(0,-w)*0.16,ri[1],ri[2]];o.rd=[rd[0]-Math.max(0,w)*0.16,rd[1],rd[2]];return o;}
// matrices de cada hueso (respecto a la postura de partida) para una postura
export function calcula(c,p,S){const {H,ix,pa,nb}=c,n=nb.length,R=S.R,P=S.P,i=k=>ix.get(k),g=k=>p[k]??REP[k];
  const hijo=k=>H[i(k)],dir0=(a,b)=>new V3().subVectors(hijo(b),hijo(a)).normalize(),lon=(a,b)=>hijo(a).distanceTo(hijo(b)),hecho=S.hecho;hecho.fill(0);
  const pon=(k,q,pos)=>{const j=i(k);R[j].copy(q);P[j].copy(pos);hecho[j]=1;},hereda=(k,q)=>{const j=i(k),a=pa[j];P[j].subVectors(H[j],H[a]).applyQuaternion(R[a]).add(P[a]);R[j].copy(q||R[a]);hecho[j]=1;};
  const yaw=new Q4().setFromAxisAngle(_c.set(0,1,0),g('giro')),up=new V3(...g('esp')).normalize(),incl=new Q4().setFromUnitVectors(_c.set(0,1,0),up),tor=incl.clone().multiply(yaw),cad=new V3(...g('cad')),me=new Q4().slerp(tor,0.45);if(p.rol)me.premultiply(new Q4().setFromAxisAngle(_d.set(0,0,1),p.rol));
  pon('Root',new Q4(),H[i('Root')]);{const j=i('pelvis');P[j].copy(cad).add(_c.set(0,H[j].y-0.95,H[j].z).applyQuaternion(me));R[j].copy(me);hecho[j]=1;}
  hereda('spine_01',new Q4().copy(me).slerp(tor,0.4));hereda('spine_02',new Q4().copy(me).slerp(tor,0.8));hereda('spine_03',tor);
  const mira=new V3(...g('cab')).normalize(),qc=new Q4().setFromUnitVectors(_c.set(0,0,1),new V3(mira.x,0,mira.z).normalize()).multiply(new Q4().setFromAxisAngle(_d.set(1,0,0),-Math.asin(lim(mira.y,-1,1))));hereda('neck_01',new Q4().copy(tor).slerp(qc,0.5));hereda('head',qc);
  const gira=(de,a,b,ref)=>new Q4().setFromUnitVectors(_c.copy(dir0(a,b)).applyQuaternion(ref),de).multiply(ref);
  for(const [s,z] of LADO){hereda('clavicle_'+s);const ua='upperarm_'+s,la='lowerarm_'+s,ma='hand_'+s,t=new V3(...g(z>0?'mi':'md')),m=new V3(),f=new V3();hereda(ua);
      // la clavícula acompaña al brazo: sube con él y se adelanta cuando cruza el pecho
      {const d=_c.subVectors(t,P[i(ua)]),l=d.length()||1;d.applyQuaternion(_q.copy(tor).invert());const su=lim((d.y/l+0.05)*0.62,-0.06,0.56),ad=lim(d.z/l*0.30-z*d.x/l*0.12,-0.12,0.34);R[i('clavicle_'+s)].copy(tor).multiply(_q.setFromEuler(new T.Euler(0,-z*ad,z*su)));hereda(ua);}
      const o=P[i(ua)].clone(),l1=lon(ua,la),l2=lon(la,ma),polo=new V3(...g(z>0?'ci':'cd')),E=c.mano[s],OR=g(z>0?'oi':'od'),hay=OR[6]>0.001,B=c.bis[s];alcanza(o,t,l1,l2,polo,m,f);
      const eje=_a.subVectors(f,o).normalize().clone(),sal=_b.clone(),lar=f.distanceTo(o),x=(l1*l1-l2*l2+lar*lar)/(2*lar),al=Math.sqrt(Math.max(0,l1*l1-x*x)),QH=new Q4(),dU=new V3(),dL=new V3(),no=new V3(),bb=new V3(),qU=new Q4(),qL=new Q4(),qS=new Q4();
      if(hay){const F=new V3(OR[0],OR[1],OR[2]).normalize(),Pa=new V3(OR[3],OR[4],OR[5]);Pa.addScaledVector(F,-Pa.dot(F)).normalize();const M1=_m1.makeBasis(E.F,E.P,_c.crossVectors(E.F,E.P)),M2=_m2.makeBasis(F,Pa,_d.crossVectors(F,Pa));QH.setFromRotationMatrix(M2.multiply(M1.transpose()));}
      // el codo parte de hacia dónde se pide y se acomoda: ni el hombro ni el antebrazo giran más de lo que gira un brazo
      const giro=(q,r,ax)=>{const e=_q.copy(q).multiply(_q2.copy(r).invert()),w=2*Math.atan2(e.x*ax.x+e.y*ax.y+e.z*ax.z,e.w);return w>PI?w-2*PI:w<-PI?w+2*PI:w;},
       arma=an=>{bb.copy(sal).applyAxisAngle(eje,an);m.copy(o).addScaledVector(eje,x).addScaledVector(bb,al);dU.subVectors(m,o).normalize();dL.subVectors(f,m).normalize();no.crossVectors(bb,eje).normalize();qU.setFromRotationMatrix(base(_m1,dU,no).multiply(B.ua));qL.setFromRotationMatrix(base(_m1,dL,no).multiply(B.la));qS.copy(gira(dU,ua,la,tor));};
      let sa=0,sw=0;for(const an of PO){arma(an);const gu=giro(qU,qS,dU),gl=hay?giro(QH,qL,dL):0,co=an*an*1.1+Math.max(0,Math.abs(gu)-0.7)**2*2.2+gu*gu*0.12+Math.max(0,Math.abs(gl)-0.9)**2*2.6*OR[6]+gl*gl*0.15*OR[6]+(Math.max(0,dU.dot(_c.set(-z,0,0).applyQuaternion(tor))-0.25)**2)*6,w=Math.exp(-co/0.10);sa+=an*w;sw+=w;}
      arma(sa/(sw||1));{const gu=giro(qU,qS,dU),k=j=>_q.setFromAxisAngle(dU,gu*j).multiply(qS);R[i(ua)].copy(qU);R[i('bra1_'+s)].copy(k(0.12));R[i('bra2_'+s)].copy(k(0.56));for(const b of ['bra1_','bra2_']){P[i(b+s)].copy(P[i(ua)]);hecho[i(b+s)]=1;}}
      hereda(la);R[i(la)].copy(qL);hereda(ma);const q=qL.clone();let gl=0;if(hay){q.slerp(QH,Math.min(1,OR[6]));gl=giro(q,qL,dL);R[i(ma)].copy(q);}
      for(const [b,j] of [['ant1_',0.5],['ant2_',0.95]]){R[i(b+s)].setFromAxisAngle(dL,gl*j).multiply(qL);P[i(b+s)].copy(P[i(la)]);hecho[i(b+s)]=1;}
      // dedos: cierran hacia la palma; el pulgar cruza por delante
      const pl=g('plano'),pu=p[z>0?'pui':'pud']??g('puno'),es=g(z>0?'ini':'ind'),RM=R[i(ma)],cu=_a.crossVectors(E.F,E.P).normalize(),pul=[[0.80,0.62,-0.05],[0.52,0.42,0.74],[0.10,-0.02,1]];
      for(const d of ['index','middle','ring','pinky','thumb'])for(const e of [1,2,3]){const y=d==='thumb',k=d+'_0'+e+'_'+s,v=pu*(d==='index'?1-es:1)*[0,1.42,3.05,4.15][e];if(y||pl){const u=y?(pl?[[0.74,-0.12,-0.66],[0.88,0.0,-0.47],[0.94,0.02,-0.34]]:pul)[e-1]:[1,-0.02,d==='index'?-0.10:d==='pinky'?0.14:d==='ring'?0.04:0],de=_d.subVectors(hijo(d+'_0'+Math.min(3,e+1)+'_'+s),hijo(d+'_0'+Math.min(2,e)+'_'+s)).normalize(),ha=_c.set(0,0,0).addScaledVector(E.F,u[0]).addScaledVector(E.P,u[1]).addScaledVector(E.lado,u[2]).normalize();hereda(k,RM.clone().multiply(new Q4().slerp(_q.setFromUnitVectors(de,ha),lim(y&&!pl?pu:pl,0,1))));}else{// al cerrar el puño los dedos se juntan: primero se ponen paralelos y luego se enrollan
          const de=_d.subVectors(hijo(d+'_0'+Math.min(3,e+1)+'_'+s),hijo(d+'_0'+Math.min(2,e)+'_'+s)).normalize(),ha=_c.copy(E.F).addScaledVector(E.lado,{index:-0.04,middle:0,ring:0.03,pinky:0.07}[d]).normalize();hereda(k,RM.clone().multiply(new Q4().setFromAxisAngle(cu,v)).multiply(new Q4().slerp(_q.setFromUnitVectors(de,ha),lim(pu*(d==='index'?1-es:1)*1.3,0,1))));}}
    const th='thigh_'+s,ca='calf_'+s,fo='foot_'+s;hereda(th);const o2=P[i(th)].clone(),t2=new V3(...g(z>0?'pi':'pd')),rd=new V3(...g(z>0?'ri':'rd'));t2.y=Math.max(t2.y,0.09);alcanza(o2,t2,lon(th,ca),lon(ca,fo),rd,m,f);
      R[i(th)].copy(gira(new V3().subVectors(m,o2).normalize(),th,ca,me));hereda(ca);R[i(ca)].copy(gira(new V3().subVectors(f,m).normalize(),ca,fo,R[i(th)]));
      const gp=Math.atan2(rd.x,Math.max(0.05,rd.z))*0.7,fp=g(z>0?'fi':'fd'),pie=new Q4().setFromAxisAngle(_c.set(0,1,0),gp);if(fp)pie.multiply(new Q4().setFromAxisAngle(_d.set(1,0,0),fp));else if(t2.y>0.12)pie.multiply(new Q4().setFromAxisAngle(_d.set(1,0,0),lim((t2.y-0.09)*4,0,1.2)));hereda(fo,pie);hereda('ball_'+s,fp>0?new Q4().setFromAxisAngle(_c.set(0,1,0),gp).multiply(new Q4().setFromAxisAngle(_d.set(1,0,0),fp*0.18)):!fp&&t2.y>0.12?new Q4().setFromAxisAngle(_c.set(0,1,0),0):pie);}
  for(let j=0;j<n;j++)if(!hecho[j])hereda(nb[j]);
  for(let j=0;j<n;j++){const M=S.M[j];M.makeRotationFromQuaternion(R[j]);_c.copy(H[j]).applyMatrix4(M);M.setPosition(P[j].x-_c.x,P[j].y-_c.y,P[j].z-_c.z);}return S;}
export const estado=c=>({R:c.nb.map(()=>new Q4()),P:c.nb.map(()=>new V3()),M:c.nb.map(()=>new T.Matrix4()),hecho:new Uint8Array(c.nb.length)});

// ---- mono, casco y piel: el color sale de la pieza y de dónde cae en el cuerpo (el mismo sombreador para los dos modos) ----
const PINTA=`
vec3 mono(vec3 p,vec3 c1,vec3 c2,float pz,out float ru,out float cap){ru=0.78;cap=0.0;float ax=abs(p.x);
if(pz<0.5){vec3 c=c1;float n=vz(p.xy*vec2(150.0,150.0)+p.z*90.0);
 c=mix(c,c2,step(1.36+0.10*smoothstep(0.17,0.05,ax),p.y)*step(ax,0.30));                                  // hombros
 c=mix(c,c2,step(abs(p.z+0.02),0.018)*step(p.y,1.30)*step(0.12,ax)*step(ax,0.4));                                   // costados
 c=mix(c,c2*0.7,step(abs(p.y-0.985),0.021)*step(ax,0.23));c=mix(c,vec3(0.7),step(abs(p.y-0.985),0.016)*step(ax,0.024)*step(0.0,p.z));           // cinturón y hebilla
 c=mix(c,c*0.45,smoothstep(0.0035,0.0015,ax)*step(1.0,p.y)*step(0.0,p.z));                                                                       // cremallera
 c=mix(c,c2,step(1.462,p.y)*step(ax,0.10));                                                                                                     // cuello
 return c*(0.86+0.2*n);}
if(pz<1.5){ru=0.6;return p.y<0.022?vec3(0.5):mix(vec3(0.02),c2*0.5,step(abs(p.y-0.155),0.012));}
if(pz<2.5){ru=0.85;return vec3(0.025);}
if(pz<3.5){ru=0.55;return vec3(0.0);}
if(pz<4.5){ru=0.7;return vec3(0.03,0.018,0.011)*(0.6+0.8*vz(p.xz*vec2(260.0,60.0)));}
if(pz<5.5){ru=0.08;return vec3(0.75);}
if(pz<6.5){ru=0.82;return mix(c1,c1*0.6,smoothstep(0.004,0.001,abs(fract(atan(p.x,p.z+0.055)*0.9549+0.5)-0.5)/0.9549*0.09))*(0.9+0.15*vz(p.xy*300.0));}
if(pz<7.5){ru=0.82;return c2*0.9;}
if(pz<8.5){ru=0.22;cap=1.0;float a=atan(p.x,p.z+0.05);vec3 c=mix(c1,c2,step(abs(ax-0.036),0.012)*step(1.66,p.y));c=mix(c,c2,step(p.y,1.600));c=mix(c,vec3(0.9),step(abs(p.y-1.604),0.004));return c;}
ru=0.06;cap=1.0;return vec3(0.012,0.014,0.02);}
`;
// retrato y rótulos (solo en el modelo con detalle): se proyectan de frente y de espaldas sobre el mono
export function matPersona(o={}){const m=new T.MeshPhysicalMaterial({roughness:0.7,clearcoat:o.basico?0:1,clearcoatRoughness:0.06});const u={uC1:{value:new T.Color(o.c1||'#c00')},uC2:{value:new T.Color(o.c2||'#fff')},uPi:{value:new T.Color(o.piel||'#c68863')},uPe:{value:new T.Color(o.pelo||'#1c120b')},uK1:{value:new T.Color(o.k1||o.c1||'#c00')},uK2:{value:new T.Color(o.k2||o.c2||'#fff')},uRo:{value:o.rotulo||null},uTe:{value:o.tex||null},uTi:{value:0},uCa:{value:o.casco||null}};m.userData.u=u;
  m.onBeforeCompile=s=>{Object.assign(s.uniforms,u,{uRu:RU});const V=o.tex;
    s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float aPz;varying vec3 vRe;varying vec3 vNr;varying float vPz;'+(V?'uniform sampler2D uTe;attribute vec4 aPo;attribute vec3 aC1,aC2;varying vec3 vC1,vC2;vec3 lee(float p,int n){return texelFetch(uTe,ivec2(gl_VertexID%'+V.image.width+',int(p)*'+V.userData.alto+'*2+n*'+V.userData.alto+'+gl_VertexID/'+V.image.width+'),0).xyz;}':''))
      .replace('#include <beginnormal_vertex>',V?'vec3 objectNormal=normalize(mix(lee(aPo.x,1),lee(aPo.y,1),aPo.z));':'#include <beginnormal_vertex>')
      .replace('#include <begin_vertex>',(V?'vec3 transformed=mix(lee(aPo.x,0),lee(aPo.y,0),aPo.z);vC1=aC1;vC2=aC2;':'#include <begin_vertex>')+'\nvRe=position;vNr=normal;vPz=aPz;');
    s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vRe;varying vec3 vNr;varying float vPz;uniform vec3 uC1,uC2,uPi,uPe,uK1,uK2;'+(V?'varying vec3 vC1,vC2;':'')+(o.rotulo?'uniform sampler2D uRo;':'')+RUIDO+PINTA)
      .replace('#include <color_fragment>',`float ruP,caP;float pz=floor(vPz+0.5);vec3 k1=${V?'vC1':'uC1'},k2=${V?'vC2':'uC2'};${V?'':'if(pz==8.0){k1=uK1;k2=uK2;}'}diffuseColor.rgb=mono(vRe,k1,k2,pz,ruP,caP);${V?'':'if(pz==4.0)diffuseColor.rgb=uPe*(0.55+0.9*vz(vRe.xz*vec2(260.0,60.0)));'}
${o.civil?`float hP=fract(dot(k1+k2*1.7,vec3(12.98,78.23,37.71))*43.7);vec3 tP=mix(vec3(1.12,1.10,1.06),vec3(0.42,0.33,0.28),smoothstep(0.55,1.0,hP));
if(pz<0.5){float ax=abs(vRe.x),fr=step(0.0,vNr.z),n=vz(vRe.xy*vec2(150.0,150.0)+vRe.z*90.0),to=max(step(0.965,vRe.y),step(0.27,ax));vec3 pn=mix(vec3(0.022,0.026,0.036),vec3(0.05,0.045,0.04),step(0.5,fract(hP*7.0)));vec3 cc=mix(pn,k1,to);float ch=step(0.38,fract(hP*5.0)),v=step(ax,0.018+0.055*smoothstep(1.14,1.44,vRe.y))*step(1.14,vRe.y)*fr;cc=mix(cc,k2,v*ch*to);cc=mix(cc,cc*0.45,smoothstep(0.004,0.002,abs(ax-0.018-0.055*smoothstep(1.14,1.44,vRe.y)))*ch*fr*step(1.0,vRe.y)*step(ax,0.09));
 cc=mix(cc,k2,smoothstep(1.482,1.486,vRe.y+0.02*fr-ax*0.12)*step(ax,0.12));cc=mix(cc,vec3(0.02,0.16,0.55),step(abs(ax-0.045*smoothstep(1.20,1.42,vRe.y)),0.006)*step(1.20,vRe.y)*step(vRe.y,1.44)*fr);cc=mix(cc,vec3(0.86),step(ax,0.034)*step(1.10,vRe.y)*step(vRe.y,1.20)*fr);cc=mix(cc,vec3(0.75,0.03,0.02),step(ax,0.034)*step(1.175,vRe.y)*step(vRe.y,1.20)*fr);
 diffuseColor.rgb=cc*(0.84+0.24*n);ruP=0.88;}
if(pz==1.0)diffuseColor.rgb=vec3(0.018,0.015,0.013);
if(pz==2.0)diffuseColor.rgb=uPi*tP*0.95;`:''}if(pz==3.0){float c=vz(vRe.xy*70.0)*0.6+vz(vRe.xy*190.0)*0.4;vec3 p=uPi*${o.civil?'tP*':''}(0.88+0.2*c);float cara=step(0.0,vRe.z);p=mix(p,p*vec3(1.05,0.62,0.55),cara*smoothstep(0.034,0.010,abs(vRe.x))*smoothstep(0.0075,0.003,abs(vRe.y-1.5955)));p*=1.0-0.28*cara*smoothstep(0.075,0.05,length(vec2(vRe.x*0.9,vRe.y-1.575)))*vz(vRe.xy*520.0);diffuseColor.rgb=p;}
${o.manos?'if(pz==2.0)diffuseColor.rgb=uPi*0.95;':''}${o.civil&&V?'if(pz==4.0)diffuseColor.rgb=mix(mix(vec3(0.012,0.009,0.007),vec3(0.10,0.055,0.022),fract(hP*11.0)),vec3(0.32,0.31,0.30),step(0.86,fract(hP*17.0)))*(0.55+0.9*vz(vRe.xz*vec2(260.0,60.0)));':''}
if(pz==5.0){vec2 q=vec2(abs(vRe.x)-0.0296,vRe.y-1.6622);float r=length(q);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.10,0.055,0.03),smoothstep(0.0066,0.0058,r));diffuseColor.rgb*=smoothstep(0.0024,0.0031,r);}
${o.rotulo?`if(pz<0.5&&abs(vNr.z)>0.25){float fr=step(0.0,vNr.z);vec2 q=vec2((vRe.x*(fr*2.0-1.0)+0.17)/0.34,(vRe.y-1.04)/0.34);if(q.x>0.0&&q.x<1.0&&q.y>0.0&&q.y<1.0){vec4 t=texture2D(uRo,vec2(q.x*0.5+(1.0-fr)*0.5,q.y));diffuseColor.rgb=mix(diffuseColor.rgb,t.rgb,t.a);}}`:''}`)
      .replace('#include <roughnessmap_fragment>','float roughnessFactor=ruP;');
    if(!o.basico)s.fragmentShader=s.fragmentShader.replace('#include <normal_fragment_maps>','#include <normal_fragment_maps>\nif(pz<0.5){vec3 g=vec3(0.0);float e=0.004;vec3 q=vRe*vec3(22.0,34.0,22.0);float h0=fz(q.xy+q.z),hx=fz(q.xy+q.z+vec2(0.12,0.0)),hy=fz(q.xy+q.z+vec2(0.0,0.12));normal=normalize(normal+vec3(h0-hx,h0-hy,0.0)*1.5);}')
      .replace('#include <clearcoat_normal_fragment_maps>','#include <clearcoat_normal_fragment_maps>\nmaterial_cc=caP;').replace('void main() {','float material_cc=0.0;\nvoid main() {').replace('#include <lights_physical_fragment>','#include <lights_physical_fragment>\nmaterial.clearcoat*=material_cc;');};
  m.customProgramCacheKey=()=>'pers'+(o.tex?'v'+o.tex.userData.alto:'')+(o.rotulo?'r':'')+(o.basico?'b':'')+(o.civil?'c':'')+(o.manos?'m':'');return m;}

// gente de calle (periodistas, público, equipo): ropa, piel y pelo salen de una sola imagen por persona; la prenda de arriba coge el color que se le dé
function matCivil(tex,piel){const m=new T.MeshStandardMaterial({map:piel,roughness:0.8,alphaTest:0.5,side:T.DoubleSide}),A=tex.image.width,al=tex.userData.alto;m.onBeforeCompile=s=>{s.uniforms.uTe={value:tex};s.uniforms.uRu=RU;
  s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float aPz;varying vec3 vRe;varying vec3 vNr;varying float vPz;uniform sampler2D uTe;attribute vec4 aPo;attribute vec3 aC1,aC2;varying vec3 vC1,vC2;vec3 lee(float p,int n){return texelFetch(uTe,ivec2(gl_VertexID%'+A+',int(p)*'+al+'*2+n*'+al+'+gl_VertexID/'+A+'),0).xyz;}')
   .replace('#include <beginnormal_vertex>','vec3 objectNormal=normalize(mix(lee(aPo.x,1),lee(aPo.y,1),aPo.z));').replace('#include <begin_vertex>','vec3 transformed=mix(lee(aPo.x,0),lee(aPo.y,0),aPo.z);vC1=aC1;vC2=aC2;vRe=position;vNr=normal;vPz=aPz;');
  s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vRe;varying vec3 vNr;varying float vPz;varying vec3 vC1,vC2;'+RUIDO).replace('#include <map_fragment>',`#include <map_fragment>
float pz=floor(vPz+0.5),fr=step(0.0,vNr.z),ax=abs(vRe.x);if(pz<13.5)diffuseColor.a=1.0;if(pz==14.0)diffuseColor.a*=1.5;if(pz==11.0)diffuseColor.rgb*=vec3(0.92,0.83,0.77);if(pz==15.0)diffuseColor.rgb*=0.75;
if(pz==12.0){diffuseColor.rgb*=vC1*1.35;}
if(vC2.g>0.9&&vC2.r<0.1&&pz!=11.0&&pz<13.5&&vRe.y<1.02&&ax<0.33)diffuseColor.rgb=vec3(0.012,0.013,0.017)+dot(diffuseColor.rgb,vec3(0.33))*0.10;
if(pz==12.0||pz==13.0){float z=vC2.r;if(z>0.5&&fr>0.5){float w=0.045*smoothstep(1.17,1.42,vRe.y);float d=abs(ax-w);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.02,0.13,0.5),(1.0-smoothstep(0.004,0.0055,d))*step(1.17,vRe.y)*step(vRe.y,1.43));vec2 q=vec2(ax/0.036,(vRe.y-1.115)/0.058);if(max(q.x,abs(q.y))<1.0){vec3 k=vec3(0.86);k=mix(k,vec3(0.75,0.03,0.02),step(0.55,q.y));k=mix(k,vec3(0.25),step(0.5,fract(q.y*4.0))*step(q.y,-0.1)*step(ax,0.024));diffuseColor.rgb=k;}}}`)
   .replace('#include <roughnessmap_fragment>','float roughnessFactor=pz<11.5?0.55:pz>14.5?0.12:pz>13.5?0.5:0.85;');};m.customProgramCacheKey=()=>'civil'+al;return m;}
// ---- grupo: posturas en textura ----
export async function grupo(n,posturas,quita,o={}){const c=await cuerpo(o.niv??1),g=geoDe(c,quita),S=estado(c),nv=g.attributes.position.count,A=256,al=Math.ceil(nv/A),k=posturas.length,D=new Float32Array(A*al*2*k*4),p=g.attributes.position,no=g.attributes.normal,si=g.attributes.skinIndex,sw=g.attributes.skinWeight,v=new V3(),w=new V3(),r=new V3();
  posturas.forEach((q,j)=>{calcula(c,q.ap?aplauso(c,q):q,S);for(let i=0;i<nv;i++)for(let f=0;f<2;f++){v.fromBufferAttribute(f?no:p,i);r.set(0,0,0);for(let h=0;h<4;h++){const x=sw.getComponent(i,h);if(!x)continue;w.copy(v);f?w.applyQuaternion(S.R[si.getComponent(i,h)]):w.applyMatrix4(S.M[si.getComponent(i,h)]);r.addScaledVector(w,x);}const e=((j*2+f)*al*A+i)*4;D[e]=r.x;D[e+1]=r.y;D[e+2]=r.z;}});
  const t=new T.DataTexture(D,A,al*2*k,T.RGBAFormat,T.FloatType);t.magFilter=t.minFilter=T.NearestFilter;t.generateMipmaps=false;t.userData.alto=al;t.needsUpdate=true;g.deleteAttribute('skinIndex');g.deleteAttribute('skinWeight');
  const at=(q,m)=>{const a=new T.InstancedBufferAttribute(new Float32Array(n*m),m);a.setUsage(T.DynamicDrawUsage);g.setAttribute(q,a);return a;},po=at('aPo',4),c1=at('aC1',3),c2=at('aC2',3),mat=o.mapa?matCivil(t,o.mapa):matPersona({tex:t,basico:1,piel:o.piel,civil:o.civil}),q=new T.InstancedMesh(g,mat,n);
  q.customDepthMaterial=new T.MeshDepthMaterial({depthPacking:T.RGBADepthPacking});q.customDepthMaterial.onBeforeCompile=s=>{s.uniforms.uTe={value:t};s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nuniform sampler2D uTe;attribute vec4 aPo;vec3 lee(float p){return texelFetch(uTe,ivec2(gl_VertexID%'+A+',int(p)*'+al*2+'+gl_VertexID/'+A+'),0).xyz;}').replace('#include <begin_vertex>','vec3 transformed=mix(lee(aPo.x),lee(aPo.y),aPo.z);');};
  q.frustumCulled=false;q.castShadow=true;q.receiveShadow=true;q.count=0;q.instanceMatrix.setUsage(T.DynamicDrawUsage);const m4=new T.Matrix4(),e=new V3(),qq=new Q4(),s1=new V3(1,1,1),Y=new V3(0,1,0),cc=new T.Color();
  // pon(i, x, z, giro, postura A, postura B, mezcla, color 1, color 2)
  q.userData.pon=(i,x,z,r,a,b,t,k1,k2,y=0,s=1)=>{m4.compose(e.set(x,y,z),qq.setFromAxisAngle(Y,r),s1.set(s,s,s));q.setMatrixAt(i,m4);po.setXYZW(i,a,b,t,0);if(k1!=null){cc.set(k1);c1.setXYZ(i,cc.r,cc.g,cc.b);cc.set(k2);c2.setXYZ(i,cc.r,cc.g,cc.b);}};
  q.userData.sube=k=>{q.count=k;q.instanceMatrix.needsUpdate=po.needsUpdate=c1.needsUpdate=c2.needsUpdate=true;};q.userData.tira=()=>{t.dispose();g.dispose();mat.dispose();q.dispose();};return q;}

// varias personas distintas repartidas en grupos: se colocan por orden y cada una coge siempre el mismo cuerpo
export async function multitud(n,posturas,o={}){const V=o.variantes||[0,1,2,3,4,5],k=V.length,N=V.map((_,i)=>Math.ceil((n-i)/k)),tx=await Promise.all(V.map(v=>textura('gente/civ-'+v+'.webp',{srgb:1}))),q=await Promise.all(V.map((v,i)=>grupo(Math.max(1,N[i]),posturas,[],{niv:'civ-'+v,mapa:tx[i]}))),G=new T.Group();q.forEach(a=>G.add(a));
  G.userData={max:n,pon:(i,...a)=>q[i%k].userData.pon((i/k)|0,...a),sube:m=>q.forEach((a,i)=>a.userData.sube(Math.max(0,Math.ceil((m-i)/k)))),tira(){q.forEach(a=>a.userData.tira());tx.forEach(t=>t.dispose());}};return G;}

// muelles de la tela: tronco, mangas y perneras; u.uTl guarda cuánto se ha quedado atrás cada zona y u.uFx cuánto se doblan codos y rodillas
function tela(c,S,u){const Z=['spine_03','lowerarm_l','lowerarm_r','calf_l','calf_r'].map(n=>c.ix.get(n)),E=Z.map(()=>({p:new V3(),v:new V3(),d:new V3(),w:new V3()})),L=[['upperarm_l','lowerarm_l'],['upperarm_r','lowerarm_r'],['thigh_l','calf_l'],['thigh_r','calf_r']].map(q=>q.map(n=>c.ix.get(n))),x=new V3(),a=new V3(),q=new Q4();let t0=null;
  return (t,g)=>{const dt=t0==null?0:t-t0;if(t0!=null&&dt<=0)return;t0=t;g.updateMatrixWorld(true);Z.forEach((j,i)=>{const e=E[i];x.copy(S.P[j]).applyMatrix4(g.matrixWorld);if(dt<=0||dt>0.12||x.distanceToSquared(e.p)>0.5){e.p.copy(x);e.v.set(0,0,0);e.d.set(0,0,0);e.w.set(0,0,0);return;}
      a.copy(x).sub(e.p).divideScalar(dt);e.p.copy(x);const ax=a.clone().sub(e.v);e.v.copy(a);const l=ax.length();if(l>2.5)ax.multiplyScalar(2.5/l);
      e.w.sub(ax.multiplyScalar(0.55));for(let k=0,h=dt/4;k<4;k++){e.w.addScaledVector(e.d,-190*h).multiplyScalar(Math.exp(-9*h));e.d.addScaledVector(e.w,h);}const m=e.d.length();if(m>0.05)e.d.multiplyScalar(0.05/m);
      u.uTl.value[i].copy(e.d).applyQuaternion(q.copy(S.R[j]).invert().multiply(g.getWorldQuaternion(new Q4()).invert()));});
    u.uTt.value=t;L.forEach(([a1,b1],i)=>u.uFx.value.setComponent(i,lim(S.R[a1].angleTo(S.R[b1])/1.6,0,1)));};}

// ---- piloto con esqueleto: mono con pliegues, y cara de verdad cuando no lleva casco ----
// o: {traje: color de la tela (americana, camisa y corbata del color c1, sin gorra), c1,c2,k1,k2,equipo,num,nombre,piel,pelo,casco,gorra(1),manos(1: sin guantes),dentro(1: solo el cuerpo, visto desde la cabeza)}
export async function piloto(o){const k=caraDe(o.piel,o.nombre),[c,pt,at]=await Promise.all([cuerpo(0),pliegues(),o.manos?pielDe(k):null]),S=estado(c),go=o.traje?0:o.gorra??1,kc=o.casco?await casco({dib:o.dib,k1:o.k1,k2:o.k2,hans:o.hans}):null,g=geoDe(c,o.casco?['gorra','visera_gorra','casco','visera'].concat(o.hans?[]:['hans'],'faldon'):['casco','visera','hans'].concat(go&&!o.dentro?[]:['gorra','visera_gorra'],o.traje?'cinturon':'faldon')),huesos=c.nb.map(()=>{const b=new T.Bone();b.matrixAutoUpdate=false;return b;}),ar=o.traje?arteTraje(o):arte(o),mat=matPiloto({...o,manos:at&&at.a,tono:at&&at.tono},ar,pt),q=new T.SkinnedMesh(g,mat),raiz=new T.Group();
  const sk=new T.Skeleton(huesos,c.nb.map(()=>new T.Matrix4()));for(const b of huesos)raiz.add(b);raiz.add(q);q.bind(sk,new T.Matrix4());q.bindMode='detached';q.frustumCulled=false;q.castShadow=q.receiveShadow=true;
  const ca=o.casco||o.dentro?null:await cara(c.ix,sk,{cara:k,pelo:o.pelo,gorra:go?GORRA:0});if(ca)raiz.add(ca);if(kc)raiz.add(kc.cab);
  const te=tela(c,S,mat.userData.u);raiz.userData={malla:q,mat,S,c,cara:ca&&ca.userData,postura:(p,t)=>{calcula(c,p,S);for(let j=0;j<huesos.length;j++)huesos[j].matrix.copy(S.M[j]);if(kc)kc.mueve(S,c);if(t!=null)te(t,raiz);},mano:(s,v)=>v.copy(S.P[c.ix.get('hand_'+s)]),tira(){g.dispose();mat.dispose();ar.dispose();sk.dispose();if(ca)ca.userData.tira();if(kc)kc.tira();}};
  // los huesos viven en el sistema del propio piloto: la malla se dibuja con la matriz del grupo
  q.bindMatrixInverse.identity();sk.update=function(){for(let i=0;i<huesos.length;i++)huesos[i].matrix.toArray(this.boneMatrices,i*16);if(this.boneTexture)this.boneTexture.needsUpdate=true;};return raiz;}
