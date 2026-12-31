// Remates del piloto: hombros que no se rasgan al subir los brazos, puños y cinturón que tapan las juntas, y el casco de verdad (el mismo modelo y el mismo dibujo del menú) con su sotocasco y su HANS.
import {T,BASE,lim} from './util.js';
const V3=T.Vector3,PI=Math.PI,CN=16,PU=17,HA=18,FA=19;   // piezas nuevas: cinturón, puños, HANS y faldón de la americana
const sua=(a,b,x)=>{x=lim((x-a)/(b-a),0,1);return x*x*(3-2*x);};
export function refina(c){const {P,N,U,SI,SW,PZ,I,H,ix}=c,n=P.length/3,B=c.nb.length,h=k=>H[ix.get(k)];
  // ---- pesos: se reparten entre vecinos alrededor del hombro (y un poco en codo, cintura e ingles) para que la tela acompañe ----
  const ide=new Map(),w=new Int32Array(n).fill(-1),L=[];for(let i=0;i<n;i++){if(PZ[i]!==0)continue;const k=Math.round(P[i*3]*4e3)+'|'+Math.round(P[i*3+1]*4e3)+'|'+Math.round(P[i*3+2]*4e3);let q=ide.get(k);if(q==null){q=L.length;ide.set(k,q);L.push(i);}w[i]=q;}
  const m=L.length,ve=L.map(()=>new Set());for(let i=0;i<I.length;i+=3){const a=w[I[i]],b=w[I[i+1]],d=w[I[i+2]];if(a<0||b<0||d<0)continue;ve[a].add(b).add(d);ve[b].add(a).add(d);ve[d].add(a).add(b);}
  const zo=[['upperarm_l',0.10,0.27,1],['upperarm_r',0.10,0.27,1],['lowerarm_l',0.05,0.11,0.6],['lowerarm_r',0.05,0.11,0.6],['spine_01',0.10,0.2,0.5]].map(([k,a,b,f])=>[h(k),a,b,f]),mu=new Float32Array(m),v=new V3();
  let W=new Float32Array(m*B),W2=new Float32Array(m*B);L.forEach((i,q)=>{for(let k=0;k<4;k++)W[q*B+SI[i*4+k]]+=SW[i*4+k];v.set(P[i*3],P[i*3+1],P[i*3+2]);for(const [o,a,b,f] of zo)mu[q]=Math.max(mu[q],f*(1-sua(a,b,v.distanceTo(o))));});
  for(let it=0;it<26;it++){W2.set(W);for(let q=0;q<m;q++){const f=mu[q]*0.72;if(f<0.01||!ve[q].size)continue;const s=f/ve[q].size;for(let b=0;b<B;b++){let x=0;for(const e of ve[q])x+=W[e*B+b];W2[q*B+b]=W[q*B+b]*(1-f)+x*s;}}[W,W2]=[W2,W];}
  for(let i=0;i<n;i++){const q=w[i];if(q<0||mu[q]<0.01)continue;const r=[];for(let b=0;b<B;b++)if(W[q*B+b]>0.002)r.push([W[q*B+b],b]);r.sort((a,b)=>b[0]-a[0]);const t=r.slice(0,4).reduce((a,e)=>a+e[0],0)||1;for(let k=0;k<4;k++){SI[i*4+k]=r[k]?r[k][1]:0;SW[i*4+k]=r[k]?r[k][0]/t:0;}}
  // ---- bandas: un aro alrededor de un eje, por fuera de todo lo que haya debajo ----
  const cerca=(p,pz)=>{let b=-1,d=9;for(let i=0;i<n;i++){if(PZ[i]!==pz)continue;const e=(P[i*3]-p.x)**2+(P[i*3+1]-p.y)**2+(P[i*3+2]-p.z)**2;if(e<d){d=e;b=i;}}return b;};
  // o: eje, u y v perpendiculares; secc: [distancia por el eje, holgura]; pesos(t) → [[hueso,peso]…] o nada (los del punto de tela más cercano)
  const banda=(o,e,u,vv,secc,nu,pz,piezas,rmax,pesos)=>{const R=[],b0=P.length/3;const pts=[];for(let i=0;i<n;i++)if(piezas.includes(PZ[i])){v.set(P[i*3],P[i*3+1],P[i*3+2]).sub(o);const t=v.dot(e),x=v.dot(u),y=v.dot(vv),r=Math.hypot(x,y);if(r<rmax)pts.push([t,Math.atan2(y,x),r]);}
    for(const [t,g,an] of secc){let q=[];for(let j=0;j<nu;j++){const a=j/nu*2*PI-PI;let r=0;for(const p of pts)if(Math.abs(p[0]-t)<(an||0.014)){let da=Math.abs(p[1]-a);if(da>PI)da=2*PI-da;if(da<2*PI/nu*1.3)r=Math.max(r,p[2]);}q.push(r);}
      for(let j=0;j<nu;j++)if(!q[j]){let a=1;while(!q[(j+a)%nu]&&a<nu)a++;let b=1;while(!q[(j-b+nu*2)%nu]&&b<nu)b++;q[j]=(q[(j+a)%nu]+q[(j-b+nu*2)%nu])/2||0.03;}
      {const md=[...q].sort((a,b)=>a-b)[nu>>1];if(pz!==FA)q=q.map(x=>Math.min(x,md*1.24));}for(let k=0;k<(pz===PU?6:3);k++)q=q.map((x,j)=>Math.max(x*0.5+(q[(j+1)%nu]+q[(j+nu-1)%nu])*0.25,x*0.0));R.push(q.map(r=>r+g));}
    secc.forEach(([t],s)=>{for(let j=0;j<=nu;j++){const a=j/nu*2*PI-PI,r=R[s][j%nu];v.copy(o).addScaledVector(e,t).addScaledVector(u,Math.cos(a)*r).addScaledVector(vv,Math.sin(a)*r);P.push(v.x,v.y,v.z);N.push(0,0,0);U.push(j/nu,s/(secc.length-1));PZ.push(pz);let ws=pesos&&pesos(t);if(!ws){const i=cerca(v,0);ws=[0,1,2,3].map(k=>[SI[i*4+k],SW[i*4+k]]);}for(let k=0;k<4;k++){SI.push(ws[k]?ws[k][0]:0);SW.push(ws[k]?ws[k][1]:0);}}});
    const F=[];for(let s=0;s<secc.length-1;s++)for(let j=0;j<nu;j++){const a=b0+s*(nu+1)+j,b=a+1,d=a+nu+1,f=d+1;F.push(a,b,d,b,f,d);}
    // hacia fuera: si salió del revés se le da la vuelta
    const A=k=>new V3(P[k*3],P[k*3+1],P[k*3+2]),q0=F.slice(((secc.length>>1)-0)*nu*6-6),a=A(q0[0]),n0=A(q0[1]).sub(a).cross(A(q0[2]).sub(a)),ra=a.clone().sub(o);ra.addScaledVector(e,-ra.dot(e));if(n0.dot(ra)<0)for(let i=0;i<F.length;i+=3)[F[i+1],F[i+2]]=[F[i+2],F[i+1]];
    const na=new Map();for(let i=0;i<F.length;i+=3){const p=A(F[i]),x=A(F[i+1]).sub(p).cross(A(F[i+2]).sub(p));for(let k=0;k<3;k++){const z=F[i+k];(na.get(z)||na.set(z,new V3()).get(z)).add(x);}}for(let s=0;s<secc.length;s++){const a=b0+s*(nu+1),b=a+nu,x=na.get(a).clone().add(na.get(b));na.get(a).copy(x);na.get(b).copy(x);}for(const [z,x] of na){x.normalize();x.toArray(N,z*3);}I.push(...F);};
  // cinturón: tapa la costura entre blusa y pantalón
  banda(new V3(0,0.985,h('pelvis').z),new V3(0,1,0),new V3(1,0,0),new V3(0,0,1),[[-0.026,-0.006],[-0.024,0.0020],[-0.020,0.0040],[0,0.0044],[0.020,0.0040],[0.024,0.0020],[0.026,-0.006]].map(q=>[...q,0.034]),56,CN,[0],0.235);
  // faldón de la americana (solo lo llevan los trajes de gala): cae desde la cintura por encima de las caderas
  banda(new V3(0,0.985,h('pelvis').z),new V3(0,1,0),new V3(1,0,0),new V3(0,0,1),[[0.075,-0.004],[0.050,0.004],[0.020,0.008],[-0.020,0.012],[-0.060,0.014],[-0.100,0.017],[-0.140,0.021],[-0.176,0.026],[-0.178,0.020],[-0.130,0.006]].map(q=>[...q,0.022]),64,FA,[0],0.27);
  // puños: del final de la manga al arranque de la mano
  for(const s of ['l','r']){const a=h('lowerarm_'+s),b=h('hand_'+s),e=b.clone().sub(a),l=e.length();e.normalize();const u=new V3(0,1,0).addScaledVector(e,-e.y).normalize(),vv=e.clone().cross(u),bl=ix.get('lowerarm_'+s),bh=ix.get('hand_'+s),D=[[-0.046,-0.010],[-0.034,-0.005],[-0.022,0.0016],[-0.012,0.0030],[0.000,0.0034],[0.014,0.0030],[0.027,0.0026],[0.031,0.0005]].map(([t,g])=>[t,g,0.016]);
    banda(b,e,u,vv,D,28,PU,[0,2],0.075,t=>{const k=sua(-0.022,0.028,t);return [[bl,1-k],[bh,k]];});}
  // yugo del HANS: apoya en los hombros, rodea la nuca y baja por delante en dos patas; se posa sobre la tela y se mueve con ella
  {const pl=[[0.070,1.285,0.170],[0.074,1.355,0.158],[0.080,1.415,0.122],[0.090,1.462,0.072],[0.098,1.485,0.020],[0.094,1.502,-0.036],[0.066,1.520,-0.074],[0,1.530,-0.090]],cu=new T.CatmullRomCurve3([...pl,...pl.slice(0,-1).reverse().map(([x,y,z])=>[-x,y,z])].map(q=>new V3(...q))),nS=80,A=cu.getSpacedPoints(nS),NT=[],b0=P.length/3,tg=new V3(),no=new V3(),bi=new V3(),K=12;
   A.forEach((q,i)=>{const j=cerca(q,0),x=new V3(N[j*3],N[j*3+1],N[j*3+2]),f=new V3(P[j*3],P[j*3+1],P[j*3+2]),d=v.subVectors(q,f).dot(x);if(d<0.013)q.addScaledVector(x,0.013-d);else if(q.z>0.03&&d>0.018)q.addScaledVector(x,0.018-d);NT.push([x,j]);});
   for(let k=0;k<6;k++){const Q=A.map(q=>q.clone());for(let i=1;i<nS;i++)A[i].copy(Q[i]).multiplyScalar(0.5).addScaledVector(Q[i-1],0.25).addScaledVector(Q[i+1],0.25);}
   A.forEach((q,i)=>{const t=i/nS,m=Math.min(t,1-t);tg.subVectors(A[Math.min(nS,i+1)],A[Math.max(0,i-1)]).normalize();const nuca=sua(0.26,0.44,m);no.set(0,0,0);for(let k=-4;k<=4;k++){const e=NT[lim(i+k,0,nS)];no.add(e[0]);}no.normalize().lerp(v.set(0,1,-0.2).normalize(),nuca*0.8);no.addScaledVector(tg,-no.dot(tg)).normalize();bi.crossVectors(tg,no).normalize();const an=0.023-0.004*nuca,al=0.0075+0.014*nuca,pu=Math.min(1,Math.sqrt(m*30)+0.35),j=cerca(q,0);
     for(let k=0;k<=K;k++){const a=k/K*2*PI,p=x=>Math.sign(x)*Math.pow(Math.abs(x),0.5),cx=p(Math.cos(a))*an*pu,cy=p(Math.sin(a))*al*Math.min(1,pu+0.2);v.copy(q).addScaledVector(bi,cx).addScaledVector(no,cy);P.push(v.x,v.y,v.z);v.set(0,0,0).addScaledVector(bi,Math.cos(a)*al).addScaledVector(no,Math.sin(a)*an).normalize();N.push(v.x,v.y,v.z);U.push(t,k/K);PZ.push(HA);for(let e=0;e<4;e++){SI.push(SI[j*4+e]);SW.push(SW[j*4+e]);}}});
   for(let i=0;i<nS;i++)for(let k=0;k<K;k++){const a=b0+i*(K+1)+k;I.push(a,a+K+1,a+1,a+1,a+K+1,a+K+2);}for(const [b,f] of [[b0,0],[b0+nS*(K+1),1]])for(let k=1;k<K-1;k++)f?I.push(b,b+k+1,b+k):I.push(b,b+k,b+k+1);}
  // ---- mano: hacia dónde miran dedos y palma en la postura de partida, y cuánto sobresale la palma del hueso ----
  c.mano={};for(const s of ['l','r'])c.mano[s]=ejeMano(c,s);return c;}
export function ejeMano(c,s){const h=k=>c.H[c.ix.get(k+'_'+s)],o=h('hand'),f=h('middle_01').clone().sub(o),i=h('index_01').clone().sub(o),p=h('pinky_01').clone().sub(o),pal=i.clone().cross(p).normalize();if(s==='l')pal.negate();const F=f.clone().normalize();pal.addScaledVector(F,-pal.dot(F)).normalize();
  const la=f.length(),cen=o.clone().addScaledVector(F,la*0.86),v=new V3();let d=0.012;for(let k=0;k<c.PZ.length;k++){if(c.PZ[k]!==2&&c.PZ[k]!==11)continue;v.set(c.P[k*3],c.P[k*3+1],c.P[k*3+2]).sub(cen);const a=v.dot(pal);v.addScaledVector(pal,-a);if(v.length()<0.030)d=Math.max(d,a);}
  return {F,P:pal,largo:la*0.86,fondo:d,lado:p.clone().sub(i).normalize()};}

// ---- agarres: la mano se coloca por la palma, no por la muñeca, así nada atraviesa lo que se sujeta ----
// c: cuerpo; s: 'l' o 'r'; pu: punto de contacto; pa: hacia dónde mira la palma; de: hacia dónde van los dedos (todo en el sistema del piloto)
export function palma(c,s,o,pu,pa,de,puno=0){const E=c.mano[s],F=de.clone().normalize(),A=pa.clone();A.addScaledVector(F,-A.dot(F)).normalize();const m=pu.clone().addScaledVector(F,-E.largo).addScaledVector(A,-E.fondo-0.003),z=s==='l';o[z?'mi':'md']=[m.x,m.y,m.z];o[z?'oi':'od']=[F.x,F.y,F.z,A.x,A.y,A.z,1];o[z?'pui':'pud']=puno;return o;}
// aplauso: q.ap=[separación entre palmas, altura, delante]. Las palmas se miran y se tocan justo por la piel; una mano va algo girada y más alta que la otra,
// como al aplaudir de verdad, y los dedos quedan rectos para que no se metan en la mano contraria
export function aplauso(c,q){const o={...q},[ab,y,z]=q.ap,h=(c.civil??=c.PZ.includes(11))?-0.0025:0.0005;delete o.ap;for(const [s,k] of [['l',1],['r',-1]])palma(c,s,o,new V3(k*(ab/2+h),y+k*0.012+ab*0.10,z-ab*0.12),new V3(-k,0,-0.10*ab),new V3(-k*0.02,k>0?0.86:0.62,k>0?0.50:0.78),0.02);o.plano=1;o.ci=[1,-0.75,-0.1];o.cd=[-1,-0.75,-0.1];return o;}
// trofeo por los dos lados de la peana; an: cuánto se inclinan los dedos hacia delante (0 = hacia arriba)
export function agarraTrofeo(po,q,tr,an=0.4,asa){const o={...po},c=q.userData.c,inv=new T.Matrix4().copy(q.matrixWorld).invert().multiply(tr.matrixWorld),r=new T.Matrix3().setFromMatrix4(inv),{ancho=0.131,alto=0.034}=asa||tr.userData.asa||{};for(const [s,z] of [['l',1],['r',-1]]){const p=new V3(z*ancho,alto,0).applyMatrix4(inv),a=new V3(-z,0,0).applyMatrix3(r).normalize(),d=new V3(0,Math.cos(an),Math.sin(an)).applyMatrix3(r);palma(c,s,o,p,a,d,0.02);}return o;}
// botella: la derecha abraza el cuerpo y la izquierda el cuello
export function agarraBotella(po,q,b){const o={...po},c=q.userData.c,inv=new T.Matrix4().copy(q.matrixWorld).invert().multiply(b.matrixWorld),r=new T.Matrix3().setFromMatrix4(inv),e=new V3(0,1,0).applyMatrix3(r).normalize();for(const [s,z,y,R,pu] of [['r',-1,0.075,0.055,0.50],['l',1,0.300,0.024,0.86]]){const n=new V3(z,0,-0.25);n.addScaledVector(e,-n.dot(e)).normalize();const p=new V3(0,y,0).applyMatrix4(inv).addScaledVector(n,R),d=new V3().crossVectors(e,n);if(d.z<0)d.negate();palma(c,s,o,p,n.clone().negate(),d,pu);}return o;}

// ================= casco =================
let gc=null;const gl=new T.GLTFLoader();gl.setMeshoptDecoder(T.MeshoptDecoder);
const modelo=()=>gc||(gc=gl.loadAsync(BASE+'gente/casco.glb').then(g=>{let r=null;g.scene.updateMatrixWorld(true);g.scene.traverse(o=>{if(o.isMesh)r=o;});const q=r.geometry.clone(),p=q.attributes.position,n=p.count,P=new Float32Array(n*3),v=new V3();for(let i=0;i<n;i++){v.fromBufferAttribute(p,i).applyMatrix4(r.matrixWorld);v.toArray(P,i*3);}q.setAttribute('position',new T.BufferAttribute(P,3));return q;}));
// contorno de la visera visto de lado (z adelante, y arriba), el mismo que usa el menú
const HVP=[[0.90,0.35],[0.171,0.32],[0.06,0.39],[-0.06,0.43],[-0.17,0.41],[-0.21,0.33],[-0.15,0.21],[-0.08,0.09],[-0.05,0],[-0.10,-0.12],[-0.07,-0.19],[0,-0.195],[0.09,-0.17],[0.90,-0.355]],HSC=[[0.03,0.28,0.035],[-0.048,0.233,0.028],[-0.126,0.342,0.05],[0.068,-0.048,0.035],[-0.205,-0.11,0.035]];
const v2=(q,k=4)=>'vec2('+q.slice(0,2).map(x=>x.toFixed(k)).join(',')+')';
function matCasco(o){const tex=new T.CanvasTexture(o.lienzo);tex.colorSpace=T.SRGBColorSpace;tex.anisotropy=8;const m=new T.MeshPhysicalMaterial({roughness:0.3,clearcoat:1,clearcoatRoughness:0.03}),u={uDi:{value:tex},uVt:{value:new T.Color(o.vt||'#11141a')},uVh:{value:new T.Color(o.vh||'#3b4250')},uDe:{value:new T.Color(o.c||'#f3f4f6')}};
  m.onBeforeCompile=s=>{Object.assign(s.uniforms,u);s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float _ao;varying vec3 vRe;varying float vAo;').replace('#include <begin_vertex>','#include <begin_vertex>\nvRe=position;vAo=_ao;');
    s.fragmentShader=s.fragmentShader.replace('#include <common>',`#include <common>
varying vec3 vRe;varying float vAo;uniform sampler2D uDi;uniform vec3 uVt,uVh,uDe;float ruC=0.3,ccC=1.0,meC=0.0,aoC=1.0,esV=0.0;
float dVis(vec2 p){vec2 v[${HVP.length}];${HVP.map((q,i)=>'v['+i+']='+v2(q)+';').join('')}float d=dot(p-v[0],p-v[0]),s=1.0;for(int i=0,j=${HVP.length-1};i<${HVP.length};j=i,i++){vec2 e=v[j]-v[i],w=p-v[i],b=w-e*clamp(dot(w,e)/dot(e,e),0.0,1.0);d=min(d,dot(b,b));bvec3 c=bvec3(p.y>=v[i].y,p.y<v[j].y,e.x*w.y>e.y*w.x);if(all(c)||all(not(c)))s=-s;}return s*sqrt(d);}`)
     .replace('#include <color_fragment>',`vec3 p=vRe;vec2 l=vec2(p.z*0.9664-p.y*0.2571,p.y*0.9664+p.z*0.2571);float a0=clamp(vAo,0.0,1.0),dv=dVis(vec2(min(p.z,0.88),p.y)),w=fwidth(dv)+0.0005,vi=1.0-smoothstep(-w,w,dv),bi=vi*(1.0-smoothstep(0.155,0.170,p.z)),sc=0.0;
${HSC.map(q=>`sc=max(sc,1.0-smoothstep(${(q[2]-0.006).toFixed(3)},${(q[2]+0.004).toFixed(3)},length(p.zy-${v2(q)})));`).join('')}
sc*=step(0.45,abs(p.x));vec2 q=vec2((8.0+(l.x+0.95)/1.9*51.0)/64.0,1.0-(47.0-(l.y+0.6)/1.55*41.0)/54.0);q=clamp(q,0.004,0.996);q.y=q.y*0.5+(p.x>0.0?0.0:0.5);vec3 c=textureGrad(uDi,q,dFdx(l)*vec2(0.4194,0.2449),dFdy(l)*vec2(0.4194,0.2449)).rgb;
// junta oscura alrededor de la visera, visera de espejo, placa de la bisagra y tornillos
float jt=(1.0-smoothstep(0.010,0.018,dv))*(1.0-vi);c=mix(c,vec3(0.008),jt*0.9);
vec3 vd=normalize(vViewPosition),nv=normalize(vNormal);float fr=pow(1.0-clamp(dot(vd,nv),0.0,1.0),2.2);
c=mix(c,mix(uVt*0.10,uVh*0.42,0.18+0.62*fr),vi);c=mix(c,uDe*0.9,bi);c=mix(c,vec3(0.30),sc);
float go=1.0-smoothstep(-0.560,-0.548,l.y);c=mix(c,vec3(0.012),go);
esV=vi*(1.0-bi)*(1.0-sc);ruC=mix(0.30,0.04,esV);ruC=mix(ruC,0.30,sc);ruC=mix(ruC,0.75,max(go,jt*0.8));meC=max(sc,esV*0.55);ccC=(1.0-go)*(1.0-jt)*(1.0-sc);aoC=mix(mix(0.30,1.0,a0),1.0,esV);c*=mix(1.0,aoC,0.55);diffuseColor.rgb=c;`)
     .replace('#include <roughnessmap_fragment>','float roughnessFactor=ruC;').replace('#include <metalnessmap_fragment>','float metalnessFactor=meC;').replace('#include <lights_physical_fragment>','#include <lights_physical_fragment>\nmaterial.clearcoat*=ccC;')
     .replace('#include <aomap_fragment>','reflectedLight.indirectDiffuse*=aoC;reflectedLight.indirectSpecular*=aoC;reflectedLight.directDiffuse*=mix(1.0,aoC,0.5);reflectedLight.directSpecular*=aoC;').replace('#include <opaque_fragment>','#include <opaque_fragment>\ngl_FragColor.rgb=clamp(gl_FragColor.rgb,0.0,5.0);');};
  m.customProgramCacheKey=()=>'casco3';m.userData.tira=()=>{tex.dispose();m.dispose();};return m;}
// sin dibujo del menú (o si faltara), uno sencillo con los dos colores
const liso=(a,b)=>{const c=document.createElement('canvas');c.width=64;c.height=108;const g=c.getContext('2d');for(const y of [0,54]){g.fillStyle=a;g.fillRect(0,y,64,54);g.fillStyle=b;g.fillRect(0,y+13,64,9);}return c;};
// o: {dib:{lienzo,c,vt,vh}, k1, k2, hans} → grupo en la postura de partida del cuerpo; se mueve con el hueso de la cabeza; el yugo del HANS va cosido al mono (en refina)
export async function casco(o){const g=await modelo(),m=matCasco(o.dib||{lienzo:liso(o.k1||'#c00',o.k2||'#fff')}),cab=new T.Group(),ge=[],mt=[],K=0.166;
  const pon=(G,q,x,som=1)=>{const e=new T.Mesh(q,x);e.castShadow=!!som;e.receiveShadow=true;e.frustumCulled=false;G.add(e);if(q!==g)ge.push(q);return e;},mat=(c,r,me=0,x={})=>{const q=new T.MeshPhysicalMaterial({color:c,roughness:r,metalness:me,...x});mt.push(q);return q;};
  const e=pon(cab,g,m);e.scale.setScalar(K);e.rotation.x=-0.26;e.position.set(0,1.643,0.052);
  // sotocasco: tela negra del cuello, por dentro del casco y de la tirilla
  const tela=mat('#121317',0.92),so=new T.CylinderGeometry(0.066,0.071,0.14,36,6,true);so.scale(1,1,1.08);so.rotateX(0.16);so.translate(0,1.548,0.022);pon(cab,so,tela);const ta=new T.SphereGeometry(0.108,28,18);ta.scale(1,0.62,1.12);ta.translate(0,1.612,0.05);pon(cab,ta,mat('#060608',1),0);
  if(o.hans){const goma=mat('#1b1c20',0.9);for(const s of [1,-1]){const an=new T.CylinderGeometry(0.0085,0.0085,0.008,18).rotateZ(PI/2).translate(s*0.1235,1.592,0.028);pon(cab,an,mat('#b9bec6',0.25,1));const cu=new T.CatmullRomCurve3([[s*0.125,1.592,0.028],[s*0.120,1.562,-0.02],[s*0.092,1.540,-0.062],[s*0.062,1.530,-0.084]].map(q=>new V3(...q)));pon(cab,new T.TubeGeometry(cu,24,0.0042,8),goma);}}
  return {cab,mueve(S,c){cab.matrixAutoUpdate=false;cab.matrix.copy(S.M[c.ix.get('head')]);cab.matrixWorldNeedsUpdate=true;},tira(){m.userData.tira();ge.forEach(q=>q.dispose());mt.forEach(q=>q.dispose());}};}
