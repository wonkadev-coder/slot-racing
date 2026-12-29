// Caras: piel fotográfica (MakeHuman, dominio público), ojos que miran y parpadean, dientes, cejas y pelo. Se cuelgan del mismo esqueleto que el cuerpo.
import {T,BASE,RUIDO,RU,lim,mez,suave,textura} from './util.js';
const gl=new T.GLTFLoader();gl.setMeshoptDecoder(T.MeshoptDecoder);const cache={};
// de cada nombre sale siempre la misma cara, dentro de su tono de piel
const TONO={'#8a5638':[3],'#b9805a':[5],'#c98d68':[2,5],'#e0ab86':[1,4],'#f0c4a4':[0]};
export const caraDe=(piel,n='')=>{let q=5;for(const c of String(n))q=(q*33+c.charCodeAt(0))%9973;const l=TONO[String(piel).toLowerCase()];if(l)return l[q%l.length];const L=new T.Color(piel||'#e0ab86').getHSL({}).l;return L<0.28?3:L<0.40?5:[0,1,2,4][q%4];};
const lee=k=>cache[k]||(cache[k]=Promise.all([gl.loadAsync(BASE+'gente/cab-'+k+'.glb'),textura('gente/cab-'+k+'.webp',{srgb:1}),textura('gente/cab-'+k+'-p.webp',{srgb:1})]).then(([g,a,p])=>{const r={a,p,x:g.scene.userData};g.scene.updateMatrixWorld(true);g.scene.traverse(o=>{if(o.isMesh)r[o.name||o.parent.name]=o;});return r;}));
export const pielDe=k=>lee(k).then(L=>({a:L.a,tono:new T.Color(1,1,1)}));
// luz que entra en la piel: el borde de la sombra se vuelve cálido en vez de cortarse
const PIEL_LUZ=T.ShaderChunk.lights_physical_pars_fragment.replace('float dotNL = saturate( dot( geometryNormal, directLight.direction ) );','float nlP=dot(geometryNormal,directLight.direction);float dotNL=saturate(nlP);').replace('vec3 irradiance = dotNL * directLight.color;','vec3 irradiance = mix(vec3(dotNL),saturate((vec3(nlP)+vec3(0.30,0.10,0.05))/vec3(1.30,1.10,1.05))*vec3(1.0,0.96,0.93),esPiel)*directLight.color;');
export function matCara(tex,u,manos=0){const m=new T.MeshPhysicalMaterial({map:tex,roughness:0.5,clearcoat:1,clearcoatRoughness:0.03,specularIntensity:0.7});
  m.onBeforeCompile=s=>{Object.assign(s.uniforms,u,{uRu:RU});
    s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float _pz;varying float vPz;varying vec3 vRe;uniform vec4 uO1,uO2;uniform vec3 uMi;')
      .replace('#include <beginnormal_vertex>','#include <beginnormal_vertex>\nvec3 oC=position.x>0.0?uO1.xyz:uO2.xyz;float cy=cos(uMi.x),sy=sin(uMi.x),cx=cos(uMi.y),sx=sin(uMi.y);mat3 gO=mat3(cy,0.0,-sy,0.0,1.0,0.0,sy,0.0,cy)*mat3(1.0,0.0,0.0,0.0,cx,sx,0.0,-sx,cx);bool ojo=abs(_pz-1.0)<0.5;if(ojo)objectNormal=gO*objectNormal;')
      .replace('#include <begin_vertex>','#include <begin_vertex>\nvRe=position;vPz=_pz;if(ojo)transformed=oC+gO*(position-oC);');
    s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying float vPz;varying vec3 vRe;uniform vec3 uTo;uniform vec4 uO1;float esPiel=0.0,ccP=0.0;'+RUIDO).replace('#include <lights_physical_pars_fragment>',PIEL_LUZ)
      .replace('#include <map_fragment>',`#include <map_fragment>
float pz=floor(vPz+0.5);esPiel=pz<0.5?1.0:0.0;float lej=1.0-smoothstep(0.0004,0.0016,length(fwidth(vRe)));float poro=mix(0.5,vz(vRe.xy*900.0+vRe.z*700.0),lej);
if(pz<0.5){diffuseColor.rgb*=uTo*(0.95+0.10*poro);}
else if(pz<1.5){ccP=1.0;vec2 q=vec2(abs(vRe.x)-uO1.x,vRe.y-uO1.y);float r=length(q*vec2(0.8,1.0));diffuseColor.rgb*=(0.92-0.45*smoothstep(0.0075,0.0135,r))*(1.0-0.45*smoothstep(0.002,0.0095,q.y));}
else diffuseColor.rgb*=vec3(0.80,0.76,0.69)*smoothstep(uO1.z-0.045,uO1.z-0.008,vRe.z);`)
      .replace('#include <roughnessmap_fragment>',`vec2 cT=vRe.xy-vec2(0.0,uO1.y);float aX=abs(cT.x),bri=exp(-dot(cT*vec2(26.0,17.0)-vec2(0.0,0.9),cT*vec2(26.0,17.0)-vec2(0.0,0.9)))*0.5+exp(-pow(aX/0.012,2.0)-pow((cT.y+0.03)/0.022,2.0))*0.7;float lab=smoothstep(0.10,0.30,diffuseColor.r-diffuseColor.g*1.35);
float roughnessFactor=pz<0.5?mix(0.60,0.42,clamp(bri,0.0,1.0))-0.10*lab+0.12*(poro-0.5):pz<1.5?0.35:0.50;`)
      .replace('#include <normal_fragment_maps>',`#include <normal_fragment_maps>
if(pz<0.5){vec3 dx=dFdx(-vViewPosition),dy=dFdy(-vViewPosition);float h=poro*0.00009+vz(vRe.xy*330.0+vRe.z*300.0)*0.00012*lej;vec3 r1=cross(dy,normal),r2=cross(normal,dx);float de=dot(dx,r1);vec3 gr=sign(de)*(dFdx(h)*r1+dFdy(h)*r2);normal=normalize((abs(de)+1e-11)*normal-gr);}`)
      .replace('#include <lights_physical_fragment>','#include <lights_physical_fragment>\nmaterial.clearcoat*=ccP;').replace('#include <opaque_fragment>','#include <opaque_fragment>\ngl_FragColor.rgb=clamp(gl_FragColor.rgb,0.0,pz<0.5?1.15:6.0);');};
  m.customProgramCacheKey=()=>'cara2';return m;}
// dos pasadas: el cuerpo del pelo, opaco, y encima las puntas con transparencia para que el borde no quede recortado
function matPelo(tex,u,puntas){const m=new T.MeshStandardMaterial({map:tex,roughness:0.42,side:T.DoubleSide,...(puntas?{transparent:true,depthWrite:false,alphaTest:0.02}:{alphaTest:0.6})});
  m.onBeforeCompile=s=>{Object.assign(s.uniforms,u);s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float _pz;varying float vPz;varying vec3 vRe;').replace('#include <begin_vertex>','#include <begin_vertex>\nvPz=_pz;vRe=position;');
    s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying float vPz;varying vec3 vRe;uniform vec3 uPe;').replace('#include <map_fragment>','#include <map_fragment>\nfloat l=diffuseColor.g;vec3 pe=uPe*(0.35+2.1*l);if(vPz>0.5)pe=uPe*(vPz>1.5?0.35:0.8);diffuseColor.rgb=pe;if(vPz>0.5)diffuseColor.a=min(1.0,diffuseColor.a*(vPz>1.5?1.25:0.82));');};
  m.customProgramCacheKey=()=>'pelo2'+!!puntas;return m;}
function conPesos(o,ix,filtro){const g=o.geometry.clone(),p=g.attributes._peso,n=p.count,si=new Uint16Array(n*4),sw=new Float32Array(n*4),B=['spine_03','neck_01','head'].map(k=>ix.get(k));for(let i=0;i<n;i++){const s=(p.getX(i)+p.getY(i)+p.getZ(i))||1;for(let k=0;k<3;k++){si[i*4+k]=B[k];sw[i*4+k]=p.getComponent(i,k)/s;}}
  // la geometría comprimida trae su propia escala: se deshace aquí para trabajar en metros
  o.updateMatrixWorld(true);const mw=o.matrixWorld,P=new Float32Array(n*3),v=new T.Vector3(),e=new T.Vector3().setFromMatrixScale(mw).x;for(let i=0;i<n;i++){v.fromBufferAttribute(g.attributes.position,i).applyMatrix4(mw);v.toArray(P,i*3);}g.setAttribute('position',new T.BufferAttribute(P,3));
  g.morphAttributes.position=(g.morphAttributes.position||[]).map(a=>{const q=new Float32Array(n*3);for(let i=0;i<n;i++){v.fromBufferAttribute(a,i).multiplyScalar(e);v.toArray(q,i*3);}return new T.BufferAttribute(q,3);});
  g.morphAttributes.normal=(g.morphAttributes.normal||[]).map(a=>{const q=new Float32Array(n*3);for(let i=0;i<n;i++){v.fromBufferAttribute(a,i);v.toArray(q,i*3);}return new T.BufferAttribute(q,3);});g.morphTargetsRelative=true;
  g.setAttribute('skinIndex',new T.BufferAttribute(si,4));g.setAttribute('skinWeight',new T.BufferAttribute(sw,4));g.deleteAttribute('_peso');if(filtro){const I=[],q=g.index;for(let i=0;i<q.count;i+=3){const a=q.getX(i),b=q.getX(i+1),c=q.getX(i+2);if(filtro(P,g.attributes._pz,a,b,c))I.push(a,b,c);}g.setIndex(I);}return g;}
// cuelga una cara del esqueleto; o: {cara, pelo, gorra: altura del borde o 0}
export async function cara(ix,sk,o){const k=o.cara??0,L=await lee(k),u={uTo:{value:new T.Color(1,1,1)},uPe:{value:new T.Color(k===4?'#6d675f':o.pelo||'#1c120b')},uMi:{value:new T.Vector3()},uO1:{value:new T.Vector4(...L.x.ojos[0],0)},uO2:{value:new T.Vector4(...L.x.ojos[1],0)}};
  const G=new T.Group(),mk=(q,m,f)=>{const g=conPesos(L[q],ix,f),s=new T.SkinnedMesh(g,m);s.name=q;s.bind(sk,new T.Matrix4());s.bindMode='detached';s.bindMatrixInverse.identity();s.frustumCulled=false;s.castShadow=s.receiveShadow=true;s.morphTargetInfluences=new Array(g.morphAttributes.position.length).fill(0);const N=L[q].morphTargetDictionary;s.morphTargetDictionary=N;G.add(s);return s;};
  const h=o.gorra||0,c=mk('cara',matCara(L.a,u),(P,z,a,b,d)=>z.getX(a)>0.5||(P[a*3+1]+P[b*3+1]+P[d*3+1])/3>1.548||Math.max(Math.abs(P[a*3]),Math.abs(P[b*3]),Math.abs(P[d*3]))<0.072),p=mk('pelo',matPelo(L.p,u),h?(P,z,a,b,d)=>z.getX(a)>0.5||Math.max(P[a*3+1],P[b*3+1],P[d*3+1])<h+0.018:null);const pp=new T.SkinnedMesh(p.geometry,matPelo(L.p,u,1));pp.bind(sk,new T.Matrix4());pp.bindMode='detached';pp.bindMatrixInverse.identity();pp.frustumCulled=false;pp.receiveShadow=true;pp.renderOrder=2;pp.morphTargetInfluences=p.morphTargetInfluences;pp.morphTargetDictionary=p.morphTargetDictionary;G.add(pp);
  let sig=1+Math.random()*2,ult=-9;const N=c.morphTargetDictionary,pon=(n,v)=>{c.morphTargetInfluences[N[n]]=p.morphTargetInfluences[N[n]]=v;};
  // gesto: {sonrie, rie, abre, cejas, junta} de 0 a 1; mira: [lado, alto] en radianes
  G.userData={u,L,gesto(t,g={},mx=0,my=0){if(t>sig){ult=t;sig=t+1.6+Math.random()*3.4;}const b=t-ult,ci=b<0.07?b/0.07:b<0.11?1:b<0.24?1-(b-0.11)/0.13:0;pon('cierra',Math.max(g.cierra||0,ci*(1-0.3*(g.rie||0))));for(const q of ['sonrie','rie','abre','cejas','junta'])pon(q,g[q]||0);u.uMi.value.set(lim(mx,-0.5,0.5),lim(my,-0.35,0.35),0);},tira(){for(const s of [c,p,pp]){s.geometry.dispose();s.material.dispose();}}};return G;}
// boca al hablar: sílabas con ritmo irregular
export const habla=t=>{const s=Math.sin(t*17.3)*0.5+Math.sin(t*11.1+1.3)*0.35+Math.sin(t*27.7+0.4)*0.25,pausa=suave((Math.sin(t*1.37)+Math.sin(t*0.71+2))*1.2+1.1);return {abre:lim(0.18+s*0.34,0,0.75)*pausa,junta:lim(-s*0.7,0,0.5)*pausa,cejas:lim(Math.sin(t*0.9+1)*0.5,0,0.4)};};
