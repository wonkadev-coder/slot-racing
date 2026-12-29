// Coches: una malla instanciada por nivel de detalle, pintura con laca, decoración de equipo con dorsal, ruedas que giran y dirección.
import {T,M,BASE,lienzo,textura,wrapA,lim,rng} from './util.js';
import {avance,sube,rueda} from './parada.js';
export const ESC=1;                         // mismo tamaño que en la vista clásica
const gl=new T.GLTFLoader().setMeshoptDecoder(T.MeshoptDecoder);
const modelos={};
// 0…1 según lo pequeño que se ve el coche: de lejos los brillos se ensanchan para que no chispeen píxel a píxel
export const PEQ={value:0};
export const RUE=['rueda_di','rueda_dd','rueda_ti','rueda_td'];
export function cargaModelo(id,niv){const k=id+niv;return modelos[k]||(modelos[k]=gl.loadAsync(BASE+'coches/'+id+'-'+niv+'.glb').then(g=>{const r={};let y0=1e9;g.scene.updateMatrixWorld(true);
  g.scene.traverse(o=>{if(!o.isMesh)return;const b=new T.Box3().setFromBufferAttribute(o.geometry.attributes.position).applyMatrix4(o.matrixWorld);y0=Math.min(y0,b.min.y);r[o.name]={g:o.geometry,p:o.position.clone(),s:o.scale.x,rad:(b.max.y-b.min.y)/2,hub:b.getCenter(new T.Vector3())};});
  r.y0=y0;return r;}));}
export const texCoche={};
export const cargaTex=id=>texCoche[id]||(texCoche[id]=Promise.all([textura('coches/'+id+'-c.webp',{srgb:1}),textura('coches/'+id+'-n.webp'),textura('coches/'+id+'-r.webp')]));

export function matCarroceria(tx,deco,alta,verts,kart=false,alas=false){
  const m=alta&&!verts?new T.MeshPhysicalMaterial({clearcoat:1,clearcoatRoughness:0.06}):new T.MeshStandardMaterial();
  if(verts)m.vertexColors=true;else{m.map=tx[0];m.normalMap=tx[1];m.roughnessMap=m.metalnessMap=tx[2];}
  m.roughness=1;m.metalness=1;m.envMapIntensity=1.15;
  m.onBeforeCompile=s=>{s.uniforms.uDeco={value:deco};
    s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute vec4 aEq;varying vec4 vEq;varying vec3 vMod;varying float vDa;uniform mat4 uMod;').replace('#include <begin_vertex>','#include <begin_vertex>\nvEq=aEq;vEq.w=floor(aEq.w+0.01);vDa=floor(fract(aEq.w+0.01)*8.0);vMod=(uMod*vec4(position,1.0)).xyz;if(vDa>3.5){vec3 q=vMod*vec3(7.0,9.0,8.0)+aEq.w;transformed+=vec3(sin(q.y+q.z*1.7),0.8*sin(q.x*1.3+q.z),sin(q.x*1.9+q.y))*0.026*(0.35+abs(vMod.x))/length(uMod[0].xyz);}');
    s.uniforms.uMod={value:m.userData.mod};s.uniforms.uPeq=m.userData.peq||{value:0};
    s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nprecision highp sampler2DArray;uniform sampler2DArray uDeco;varying vec4 vEq;varying vec3 vMod;varying float vDa;uniform float uPeq;float vPin;')
     .replace('#include <color_fragment>',`#include <color_fragment>
{float da=floor(vDa+0.5);
#ifdef ALAS
if(mod(da,2.0)>0.5&&vMod.x<-0.80)discard;if(mod(floor(da*0.5),2.0)>0.5&&vMod.x>0.80)discard;
#endif
vec3 aP=vec3(0.0),aQ=vec3(0.0);vPin=0.0;float met=0.0;
vec2 dU=vec2((vMod.x*18.5+20.0)/40.0,(vMod.z*18.5+10.0)/20.0),dx=dFdx(dU)*0.62,dy=dFdy(dU)*0.62;vec4 d=textureGrad(uDeco,vec3(dU,vEq.w),dx,dy);vec3 base=mix(vEq.rgb,d.rgb,d.a);
#ifdef KART
// el piloto lleva su mono, no la decoración del kart: hombros y piernas del color del equipo y el resto claro
{float x=-vMod.x,z=abs(vMod.z),py=smoothstep(-0.44,-0.42,x)*(1.0-smoothstep(0.52,0.54,x))*(1.0-smoothstep(0.27,0.29,z))*(1.0-smoothstep(0.31,0.33,x)*(1.0-smoothstep(0.115,0.125,z)));
vec3 eq=max(vEq.rgb,vec3(0.045)),cl=dot(vEq.rgb,vec3(0.3,0.6,0.1))>0.5?vec3(0.05,0.06,0.09):vec3(0.78);float fr=x<0.12?smoothstep(0.145,0.155,z):1.0-smoothstep(0.125,0.13,z)*(1.0-smoothstep(0.165,0.17,z));
base=mix(base,mix(cl,eq,fr),py);
// el motor, los ejes y los frenos van en metal, sin pintar
met=(1.0-smoothstep(-0.46,-0.44,x))*smoothstep(-0.79,-0.77,x)*(1.0-smoothstep(0.38,0.40,z));}
#endif
for(int i=0;i<TAPS;i++){
#if TAPS>1
vec2 o=i==0?vec2(-0.375,-0.125):i==1?vec2(0.125,-0.375):i==2?vec2(0.375,0.125):vec2(-0.125,0.375),gx=dFdx(vMapUv),gy=dFdy(vMapUv);vec3 q=textureGrad(map,vMapUv+gx*o.x+gy*o.y,gx*0.42,gy*0.42).rgb;
#else
vec3 q=diffuseColor.rgb;
#endif
float l=dot(q,vec3(0.2126,0.7152,0.0722)),mx=max(q.r,max(q.g,q.b)),mn=min(q.r,min(q.g,q.b)),sa=mx>0.001?(mx-mn)/mx:0.0;l=pow(l,0.4545);
float pi=smoothstep(0.3,0.62,l)*(1.0-smoothstep(0.1,0.28,sa))*(1.0-met);q=mix(q,q*0.55,met);vPin+=pi;aQ+=mix(q+vec3(0.030,0.032,0.036)*LEV,base*clamp(l/0.86,0.3,1.08),pi);}
vPin/=float(TAPS);diffuseColor.rgb=aQ/float(TAPS);
if(da>3.5){vec3 q=vMod*14.0;float n=sin(q.x*1.7+sin(q.z*2.3)*1.4)*sin(q.z*1.9+sin(q.x*1.3+q.y)*1.7),r=smoothstep(0.30,0.75,n),e=smoothstep(0.35,1.0,abs(vMod.x));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.018,0.017,0.016),r*(0.45+0.5*e));diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*0.7+vec3(0.035,0.027,0.018),0.6);vPin*=0.25;}}`)
     .replace('#include <roughnessmap_fragment>','#include <roughnessmap_fragment>\nroughnessFactor=mix(max(roughnessFactor,0.35),0.3,vPin);roughnessFactor=mix(roughnessFactor,max(roughnessFactor,0.52),uPeq);')
     .replace('#include <metalnessmap_fragment>','#include <metalnessmap_fragment>\nmetalnessFactor=mix(min(metalnessFactor,0.7),0.12,vPin);');
    // el color sale de cuatro lecturas repartidas por el píxel: de lejos las piezas pequeñas no se mezclan con sus vecinas de la textura
    s.fragmentShader='#define TAPS '+(verts?1:4)+(alas?'\n#define ALAS':'')+(kart?'\n#define KART\n#define LEV 1.7':'\n#define LEV uPeq')+'\n'+s.fragmentShader.replace('#include <map_fragment>',verts?'':'').replace('#include <normal_fragment_maps>','#include <normal_fragment_maps>\n'+(verts?'':'normal=normalize(mix(normal,nonPerturbedNormal,uPeq*0.55));'));
    if(alta&&!verts)s.fragmentShader=s.fragmentShader.replace('#include <lights_physical_fragment>','#include <lights_physical_fragment>\nmaterial.clearcoat*=mix(0.15,1.0,vPin);');
    if(verts)s.fragmentShader=s.fragmentShader.replace('metalnessFactor=mix(min(metalnessFactor,0.7)','metalnessFactor=mix(0.1').replace('mix(max(roughnessFactor,0.35)','mix(0.55');};
  m.customProgramCacheKey=()=>'coche'+alta+verts+kart+alas;return m;}
export function matRueda(tx,verts,banda,kart=false){const goma=kart?'0.45':'0.66';const m=new T.MeshStandardMaterial();if(verts)m.vertexColors=true;else{m.map=tx[0];m.normalMap=tx[1];m.roughnessMap=m.metalnessMap=tx[2];}m.roughness=1;m.metalness=verts?0.1:0.7;
  m.onBeforeCompile=s=>{s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute vec4 aEq;varying vec4 vEq;varying vec3 vMod;').replace('#include <begin_vertex>','#include <begin_vertex>\nvEq=aEq;vMod=position;');
    // franja de color del compuesto en el flanco, y goma sin brillo
    s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec4 vEq;varying vec3 vMod;float vGo;').replace('#include <color_fragment>',`#include <color_fragment>
{float r=length(vMod.xy)/uRad;vGo=smoothstep(${goma},${goma}+0.04,r);${kart?'vGo=max(vGo,1.0-smoothstep(0.03,0.08,dot(diffuseColor.rgb,vec3(0.33))));':''}diffuseColor.rgb=mix(diffuseColor.rgb,min(diffuseColor.rgb,vec3(0.03)),vGo);
float a=atan(vMod.y,vMod.x),b=smoothstep(0.735,0.75,r)*(1.0-smoothstep(0.8,0.815,r))*step(0.3,fract(a*0.4775));diffuseColor.rgb=mix(diffuseColor.rgb,vEq.rgb*0.8,b*${banda?'0.9':'0.0'});}`)
     .replace('#include <roughnessmap_fragment>','#include <roughnessmap_fragment>\nroughnessFactor=mix(roughnessFactor,0.82,vGo);').replace('#include <metalnessmap_fragment>','#include <metalnessmap_fragment>\nmetalnessFactor*=1.0-vGo;').replace('varying vec3 vMod;float vGo;','varying vec3 vMod;float vGo;uniform float uRad;');s.uniforms.uRad={value:m.userData.rad};};
  m.customProgramCacheKey=()=>'rueda'+verts+banda+kart;return m;}

// capa de la decoración de cada coche: el diseño del equipo más su dorsal
export async function capas(G,W,H){const cs=[...G.cars,...G.CARS.map((t,i)=>({liv:i,sin:1}))],id=G.KL.id,n=cs.length,D=new Uint8Array(W*H*4*n),im={};
  await Promise.all([...new Set(cs.map(c=>c.liv))].map(l=>new Promise(ok=>{const i=new Image();i.crossOrigin='anonymous';i.onload=()=>{im[l]=i;ok();};i.onerror=ok;i.src=BASE+'deco/'+id+'-'+l+'.webp';})));
  const c=document.createElement('canvas');c.width=W;c.height=H;const g=c.getContext('2d',{willReadFrequently:true});
  cs.forEach((k,i)=>{g.clearRect(0,0,W,H);if(im[k.liv])g.drawImage(im[k.liv],0,0,W,H);
    if(k.sin){D.set(g.getImageData(0,0,W,H).data,i*W*H*4);return;}if(k.num==null)G.numAssign();const q=k===G.me&&G.propio?G.myNs():G.numStyle(k),kt=id==='kart',x=W*(kt?0.285:id==='gt'?0.30:0.24),r=H*(kt?0.105:id==='gt'?0.15:0.075);
    g.save();g.translate(x,H/2);g.rotate(G.frente?Math.PI/2:-Math.PI/2);g.fillStyle=kt?'#f5cc12':q.b;g.beginPath();if(kt)g.rect(-r*1.5,-r*0.95,r*3,r*1.9);else g.arc(0,0,r,0,7);g.fill();g.fillStyle=kt?'#0c0c0e':q.a;g.font='800 '+r*1.45+'px "Barlow Condensed","Arial Narrow",sans-serif';g.textAlign='center';g.textBaseline='middle';g.fillText(String(k.num),0,r*0.08,r*1.8);g.restore();
    D.set(g.getImageData(0,0,W,H).data,i*W*H*4);});
  const t=new T.DataArrayTexture(D,W,H,n);t.format=T.RGBAFormat;t.type=T.UnsignedByteType;t.colorSpace=T.SRGBColorSpace;t.magFilter=T.LinearFilter;t.minFilter=T.LinearMipmapLinearFilter;t.generateMipmaps=true;t.anisotropy=8;t.needsUpdate=true;return t;}

const _m=new T.Matrix4(),_w=new T.Matrix4(),_q=new T.Quaternion(),_e=new T.Euler(),_p=new T.Vector3(),_s=new T.Vector3(),_r=new T.Matrix4(),_c=new T.Color();
export class Coches{
  constructor(escena,alta,escS){this.gS=new T.Group();escS.add(this.gS);this.esc=escena;this.alta=alta;this.grupo=new T.Group();escena.add(this.grupo);this.est=new WeakMap();}
  async prepara(G){const id=G.KL.id,n=Math.max(G.cars.length,G.NCARS)+10,clave=id+n+G.cars.map(c=>c.liv+':'+c.name).join()+(G.KL.hx!=null&&G.me&&G.propio?G.casco(G.me).toDataURL().length:'');this.capa=new WeakMap(G.cars.map((c,i)=>[c,i]));if(clave===this.clave)return;
    const [tx,...ni]=await Promise.all([cargaTex(id),cargaModelo(id,0),cargaModelo(id,1),cargaModelo(id,2)]),W=this.alta?1024:512,deco=await capas(G,W,W/2);
    this.limpia();this.clave=clave;this.nc=G.cars.length;this.id=id;this.n=n;this.niv=ni;this.deco=deco;this.y0=ni[0].y0;this.k=5.4*G.KL.clen/38*ESC/1.9*(id==='kart'?0.86:1);
    this.L=ni.map((N,l)=>{const verts=!!N.carroceria.g.attributes.color,eq=new T.InstancedBufferAttribute(new Float32Array(n*4),4),er=new T.InstancedBufferAttribute(new Float32Array(n*4),4);eq.setUsage(T.DynamicDrawUsage);er.setUsage(T.DynamicDrawUsage);
      const crea=(nom,mat,at)=>{const o=N[nom],g=o.g.clone();g.setAttribute('aEq',at);const q=new T.InstancedMesh(g,mat,n);q.count=0;q.frustumCulled=false;q.castShadow=false;q.receiveShadow=true;q.instanceMatrix.setUsage(T.DynamicDrawUsage);q.userData.o=o;this.grupo.add(q);return q;};
      const B=N.carroceria,mc=matCarroceria(tx,deco,this.alta&&l===0,verts,id==='kart',id==='f1'||id==='f4'||id==='indy');mc.userData.peq=PEQ;mc.userData.mod=new T.Matrix4().compose(B.p,new T.Quaternion(),new T.Vector3(B.s,B.s,B.s));
      const ban=id!=='gt'&&id!=='kart',mr=RUE.map(r=>{const m=matRueda(tx,verts,ban,id==='kart');m.userData.rad=N[r].rad/N[r].s;return m;});
      return {eq,er,caja:crea('carroceria',mc,eq),ru:RUE.map((r,i)=>crea(r,mr[i],er)),c:0};});
    // la sombra la da el modelo más sencillo: desde arriba es la misma y cuesta la tercera parte con la parrilla llena
    const S=ni[2],ms=new T.MeshBasicMaterial();this.som=['carroceria',...RUE].map(k=>{const q=new T.InstancedMesh(S[k].g.clone(),ms,n);q.count=0;q.frustumCulled=false;q.castShadow=true;q.instanceMatrix.setUsage(T.DynamicDrawUsage);q.userData.o=S[k];this.gS.add(q);return q;});this.cascos(G);}
  // casco de cada piloto con su diseño (el del editor o el del rival), en el mismo sitio y tamaño que en la vista clásica
  cascos(G){this.cas=null;const KL=G.KL;if(KL.hx==null)return;const N=this.niv[0],B=N.carroceria,k=this.k,a=B.g.attributes.position,px=(KL.hx*56/128)*M;let top=0;const v=new T.Vector3();
    for(let i=0;i<a.count;i++){v.fromBufferAttribute(a,i).multiplyScalar(B.s).add(B.p).multiplyScalar(k);if(Math.hypot(-v.x-px,v.z)<0.2)top=Math.max(top,v.y-this.y0*k);}
    const n=G.cars.length,Q=96,D=new Uint8Array(Q*Q*4*n),c=document.createElement('canvas');c.width=c.height=Q;const g=c.getContext('2d',{willReadFrequently:true});
    G.cars.forEach((q,i)=>{g.clearRect(0,0,Q,Q);try{g.drawImage(G.casco(q),0,0,Q,Q);}catch(e){}D.set(g.getImageData(0,0,Q,Q).data,i*Q*Q*4);});
    const t=new T.DataArrayTexture(D,Q,Q,n);t.format=T.RGBAFormat;t.colorSpace=T.SRGBColorSpace;t.magFilter=T.LinearFilter;t.minFilter=T.LinearMipmapLinearFilter;t.generateMipmaps=true;t.anisotropy=4;t.needsUpdate=true;this.casT=t;
    const r=(KL.id==='kart'?2.5:2.2)*M,G2=new T.SphereGeometry(r,20,8,0,Math.PI*2,0,Math.PI*0.5);G2.scale(1,0.8,1);const ca=new T.InstancedBufferAttribute(new Float32Array(this.n),1);G2.setAttribute('aCa',ca);
    const m=new T.MeshPhysicalMaterial({roughness:0.3,clearcoat:this.alta?1:0,clearcoatRoughness:0.05});m.onBeforeCompile=s=>{s.uniforms.uCa={value:t};s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float aCa;varying vec3 vCa;').replace('#include <begin_vertex>','#include <begin_vertex>\nvCa=vec3(position.xz/'+(2*r*1.04).toFixed(4)+'+0.5,aCa);');
      s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nprecision highp sampler2DArray;uniform sampler2DArray uCa;varying vec3 vCa;').replace('#include <color_fragment>','vec4 cC=texture(uCa,vCa);diffuseColor.rgb=cC.rgb/max(cC.a,0.3);');};m.customProgramCacheKey=()=>'casco';
    const o=new T.InstancedMesh(G2,m,this.n);o.count=0;o.frustumCulled=false;o.castShadow=true;this.grupo.add(o);this.cas=o;this.casA=ca;this.casX=px;this.casY=Math.max(0.35,top-r*0.62);}
  // fantasma de la contrarreloj: la silueta del coche en un color, translúcida, sin sombra y sin que se transparenten sus propias piezas
  fantasma(G){const f=G.fan;if(!f||!this.niv){if(this.fa)this.fa.visible=false;return;}
    if(this.faK!==this.clave){this.tiraF();const g=this.fa=new T.Group(),N=this.niv[0],k=this.k,p=new T.MeshBasicMaterial({colorWrite:false}),m=this.faM=new T.MeshStandardMaterial({transparent:true,depthWrite:false,depthFunc:T.LessEqualDepth,roughness:0.45,metalness:0.1,emissiveIntensity:0.55});this.faP=p;
      for(const o of [N.carroceria,...RUE.map(r=>N[r])])for(const [q,ord] of [[p,40],[m,41]]){const e=new T.Mesh(o.g,q);e.position.copy(o.p);e.scale.setScalar(o.s);e.renderOrder=ord;e.frustumCulled=false;g.add(e);}p.transparent=true;g.scale.setScalar(k);this.esc.add(g);this.faK=this.clave;}
    const g=this.fa,off=G.KL.off*M;g.visible=!!f.ve||!f.vis1;if(!f.vis1){f.vis1=1;this.faM.color.set(f.fan);this.faM.emissive.set(f.fan);}this.faM.opacity=0.5*f.ve;g.position.set(f.x*M-Math.cos(f.h)*off,-this.y0*this.k,f.y*M-Math.sin(f.h)*off);g.rotation.y=Math.PI-f.h;}
  tiraF(){if(!this.fa)return;this.fa.removeFromParent();this.faM.dispose();this.faP.dispose();this.fa=null;this.faK='';}
  limpia(){this.tiraF();if(this.casT){this.casT.dispose();this.casT=null;}this.cas=null;for(const o of [...this.grupo.children,...this.gS.children]){o.removeFromParent();o.geometry.dispose();o.material.dispose();o.dispose();}if(this.deco)this.deco.dispose();this.L=null;this.som=[];this.clave='';}
  // posición, balanceo y giro de ruedas de cada coche; devuelve los datos por si hacen falta luces o humo
  actualiza(G,dt,V,ligero){if(!this.L)return;this.fantasma(G);for(const l of this.L)l.c=0;let nc=0,ns=0;PEQ.value=lim((95-5*V.ppm)/60,0,1);const off=G.KL.off*M,TY=G.TY;
    G.cars.forEach((c,i)=>{if(i>=this.n)return;let e=this.est.get(c);if(!e){e={v:c.v,h:c.h,gi:0,cab:0,bal:0,dir:0};this.est.set(c,e);}
      const ux=Math.cos(c.h),uz=Math.sin(c.h),x=c.x*M-ux*off,z=c.y*M-uz*off;e.x=x;e.z=z;
      if(dt>0){const ac=lim((c.v-e.v)/dt,-500,300),gi=lim(wrapA(c.h-e.h)/dt,-3,3),k=1-Math.exp(-8*dt);e.v=c.v;e.h=c.h;e.cab+=(ac*0.00006-e.cab)*k;e.bal+=(lim(gi*c.v*0.00012,-0.045,0.045)-e.bal)*k;e.dir+=(lim(gi*(c.v>5?90/Math.max(c.v,60):0),-0.4,0.4)-e.dir)*k;}
      if(c.state==='wait'&&G.phase==='menu')return;
      const d=Math.hypot(x-V.x,z-V.z);e.d=d;if(d>V.R+12)return;const lp=5*V.ppm,l=lp>(ligero?c===G.me?90:170:c===G.me?70:100)?0:lp>13?1:2,L=this.L[l],N=this.niv[l],j=L.c++,k=this.k;
      const ru=c.rl2|0,da=c.da|0,cj=(ru&1?0.028:0)+(ru&2?0.028:0),ct=(ru&4?0.03:0)+(ru&8?0.03:0),la=((ru&2?1:0)+(ru&8?1:0)-(ru&1?1:0)-(ru&4?1:0))*0.03;_e.set(e.bal+la,Math.PI-c.h,-e.cab+cj-ct,'YXZ');_q.setFromEuler(_e);_m.compose(_p.set(x,-this.y0*k,z),_q,_s.set(k,k,k));
      if(this.cas&&lp>9&&!(this.vacios&&this.vacios.has(c))){_m.compose(_p.set(c.x*M+ux*(this.casX-off),this.casY,c.y*M+uz*(this.casX-off)),_q.setFromAxisAngle(_s.set(0,1,0),-c.h),_s.set(1,1,1));this.cas.setMatrixAt(nc,_m);this.casA.setX(nc++,i);_q.setFromEuler(_e);_m.compose(_p.set(x,-this.y0*k,z),_q,_s.set(k,k,k));}
      const pit=c.state==='pit'&&c.pph!=null&&!c.esp&&(c.pph===3?!(c.gar>0):c.pph<2?c.pbx-c.pd<230:c.pd-c.pbx<60)&&l<2,A=pit?(c._av=avance(c,G)):null,alza=A&&!A.golpe?sube(A.g):0;_m.elements[13]+=alza;
      const vib=c.v>40?Math.sin(performance.now()*0.05+i)*0.0025:0;_m.elements[13]+=vib;
      const B=N.carroceria;_r.compose(B.p,_q.identity(),_s.setScalar(B.s));_w.multiplyMatrices(_m,_r);L.caja.setMatrixAt(j,_w);{const o=this.som[0].userData.o;_r.compose(o.p,_q.identity(),_s.setScalar(o.s));this.som[0].setMatrixAt(ns,_w.multiplyMatrices(_m,_r));}
      _c.set(c.color||'#888');L.eq.setXYZW(j,_c.r,_c.g,_c.b,(this.capa.has(c)?this.capa.get(c):this.nc+c.liv)+da/8);const gom=t=>TY[t]?TY[t].col:'#fff';_c.set(gom(A&&A.s?c.tyO:c.ty));L.er.setXYZW(j,_c.r,_c.g,_c.b,0);
      e.gi=(e.gi+c.v*M*dt/(N[RUE[0]].rad*k))%(Math.PI*2);
      _m.compose(_p.set(x,-this.y0*k+alza,z),_q.setFromAxisAngle(_s.set(0,1,0),Math.PI-c.h),_s.setScalar(k));
      for(let w=0;w<4;w++){const o=N[RUE[w]];if(ru>>w&1){// rueda arrancada: va por su cuenta
        const p=G.PZS&&G.PZS.find(p=>p.own===c&&p.k==='r'&&p.w===w),u=this.som[w+1].userData.o;_q.setFromEuler(_e.set(p?p.t:0,Math.PI-(p?p.rg||0:0),p?p.h*3:0,'YXZ'));const h=p?Math.min(1,p.l/2):0;_p.set(p?p.x*M:0,p?Math.max(p.z*M,0.02):-9,p?p.y*M:0);_w.compose(_p,_q,_s.setScalar(k*o.s*h+1e-5));L.ru[w].setMatrixAt(j,_w);_w.compose(_p,_q,_s.setScalar(k*u.s*h+1e-5));this.som[w+1].setMatrixAt(ns,_w);continue;}_q.setFromEuler(_e.set(0,w<2?-e.dir:0,e.gi,'YXZ'));_r.compose(o.p,_q,_s.setScalar(o.s));_w.multiplyMatrices(_m,_r);L.ru[w].setMatrixAt(j,_w);const u=this.som[w+1].userData.o;_r.compose(u.p,_q,_s.setScalar(u.s));this.som[w+1].setMatrixAt(ns,_w.multiplyMatrices(_m,_r));}ns++;
      // parada: las que llevaba salen hacia fuera y las nuevas (un juego de más, sin carrocería) entran
      if(A){const PI=G.pitInfo(),b=G.sample(G.center,(PI.sE+c.pbx)%G.center.len),bx=(b.x-Math.sin(b.a)*PI.side*PI.PB)*M-Math.cos(b.a)*off,bz=(b.y+Math.cos(b.a)*PI.side*PI.PB)*M-Math.sin(b.a)*off,j2=L.c++,f2=ns++;
        _w.makeScale(0,0,0);L.caja.setMatrixAt(j2,_w);this.som[0].setMatrixAt(f2,_w);L.eq.setXYZW(j2,0,0,0,0);_c.set(gom(A.sale?c.tyO:A.s?c.ty:c.pit>=0?c.pit:c.ty));L.er.setXYZW(j2,_c.r,_c.g,_c.b,0);
        for(let v=0;v<2;v++)for(let w=0;w<4;w++){if(!v&&!A.s)continue;const d=rueda(c,G,w,v),o=N[RUE[w]],sz=Math.sign(o.p.z)||1,mt=(o2,L2,i2)=>{_m.compose(_p.set(v?bx:x,-this.y0*k+(v?(A.s?alza:0):alza),v?bz:z),_q.setFromAxisAngle(_s.set(0,1,0),Math.PI-(v?b.a:c.h)),_s.setScalar(k));_q.setFromEuler(_e.set(sz*d[3],0,v?0:e.gi,'YXZ'));_r.compose(_p.set(o2.p.x-d[0]/k,o2.p.y+d[2]/k,o2.p.z+sz*d[1]/k),_q,_s.setScalar(o2.s));L2.setMatrixAt(i2,_w.multiplyMatrices(_m,_r));};
          mt(o,L.ru[w],v?j2:j);mt(this.som[w+1].userData.o,this.som[w+1],v?f2:ns-2);}}});
    for(const q of this.som){q.count=ns;q.visible=ns>0;q.instanceMatrix.needsUpdate=true;}
    if(this.cas){this.cas.count=nc;this.cas.visible=nc>0;this.cas.instanceMatrix.needsUpdate=true;this.casA.needsUpdate=true;}
    for(const L of this.L){for(const q of [L.caja,...L.ru]){q.count=L.c;q.visible=L.c>0;q.instanceMatrix.needsUpdate=true;}L.eq.needsUpdate=L.er.needsUpdate=true;}}
}
// coche de seguridad
// sitio de cada rueda en metros desde el centro del coche: [hacia el morro, hacia el lado]
export const ejes=(N,k)=>RUE.map(r=>[-N[r].p.x*k,Math.abs(N[r].p.z)*k]);
export async function safety(){const N=await cargaModelo('sc',0),tx=await cargaTex('sc'),g=new T.Group(),m=new T.MeshPhysicalMaterial({map:tx[0],normalMap:tx[1],roughnessMap:tx[2],metalnessMap:tx[2],roughness:1,metalness:0.6,clearcoat:0.9,clearcoatRoughness:0.08});g.userData.ru=[];
  for(const k in N){if(k==='y0')continue;const o=new T.Mesh(N[k].g,m);o.position.copy(N[k].p);o.scale.setScalar(N[k].s);o.castShadow=o.receiveShadow=true;if(k!=='carroceria')g.userData.ru.push(o);g.add(o);}
  const k=5*ESC/1.9;g.scale.setScalar(k);g.position.y=-N.y0*k;
  g.userData.luz=[-1,1].map(s=>{const o=new T.Mesh(new T.BoxGeometry(0.05,0.035,0.16),new T.MeshBasicMaterial({color:0xff9a00}));o.position.set(0.12,0.31,s*0.1);g.add(o);return o;});g.visible=false;return g;}
