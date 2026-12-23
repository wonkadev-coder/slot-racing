// Utilidades del motor 3D: medidas, azar repetible, texturas, geometrías sencillas y materiales con sombreador retocado.
import * as T from './three.js';
export {T};
export const M=0.142;                       // metros por unidad del juego (38 u = 5,4 m)
export const BASE=new URL('.',import.meta.url).href;
export const rng=a=>()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};
export const lim=(v,a,b)=>v<a?a:v>b?b:v,mez=(a,b,t)=>a+(b-a)*t,suave=t=>{t=lim(t,0,1);return t*t*(3-2*t);};
export const wrapA=a=>{while(a>Math.PI)a-=2*Math.PI;while(a<-Math.PI)a+=2*Math.PI;return a;};
export const lienzo=(w,h,f)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);return c;};
export const col=(c)=>new T.Color(c);
export const rgb=a=>new T.Color().setRGB(a[0]/255,a[1]/255,a[2]/255,T.SRGBColorSpace);

// el mismo lienzo (y el mismo contexto gráfico) sirve para la pista y para el estudio de los menús
export function lienzoGL(cv){const rd=new T.WebGLRenderer({canvas:cv,antialias:true,powerPreference:'high-performance',stencil:false});
  rd.outputColorSpace=T.SRGBColorSpace;rd.toneMapping=T.ACESFilmicToneMapping;rd.shadowMap.enabled=true;rd.shadowMap.type=T.PCFSoftShadowMap;rd.info.autoReset=false;return rd;}

const cargador=new T.TextureLoader();
export function textura(url,o={}){return new Promise((ok,mal)=>cargador.load(BASE+url,t=>{ajusta(t,o);ok(t);},undefined,()=>mal(new Error('no carga '+url))));}
export function ajusta(t,o={}){if(o.srgb)t.colorSpace=T.SRGBColorSpace;if(o.rep){t.wrapS=t.wrapT=T.RepeatWrapping;}t.flipY=!!o.flip;t.anisotropy=o.an||8;t.needsUpdate=true;return t;}
export function texLienzo(c,o={}){const t=new T.CanvasTexture(c);return ajusta(t,{srgb:1,flip:1,...o});}
// color medio (lineal) de una textura, para poder teñirla hacia el color del circuito sin perder el detalle
export function medio(t){const c=lienzo(16,16,g=>g.drawImage(t.image,0,0,16,16)),d=c.getContext('2d').getImageData(0,0,16,16).data,s=[0,0,0];for(let i=0;i<d.length;i+=4)for(let k=0;k<3;k++)s[k]+=d[i+k];return rgb(s.map(v=>v/(d.length/4)));}

// ---- geometrías ----
export function geo(pos,idx,at={}){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(pos,3));for(const k in at)g.setAttribute(k,new T.Float32BufferAttribute(at[k][0],at[k][1]));if(idx)g.setIndex(idx);return g;}
// caja de color por vértice; tinte=1 → coge el color de la instancia
export function caja(w,h,d,x,y,z,c,tinte=0,ry=0){const g=new T.BoxGeometry(w,h,d);if(ry)g.rotateY(ry);g.translate(x,y,z);return pinta(g,c,tinte);}
export function pinta(g,c,tinte=0){const n=g.attributes.position.count,k=new T.Color(c),a=new Float32Array(n*3),b=new Float32Array(n);for(let i=0;i<n;i++){a[i*3]=k.r;a[i*3+1]=k.g;a[i*3+2]=k.b;b[i]=tinte;}g.setAttribute('color',new T.BufferAttribute(a,3));g.setAttribute('tinte',new T.BufferAttribute(b,1));if(!g.index){const q=[];for(let i=0;i<n;i++)q.push(i);g.setIndex(q);}return g;}
export const cil=(r1,r2,h,n,x,y,z,c,t=0,kz=1)=>{const g=new T.CylinderGeometry(r1,r2,h,n,1);g.scale(1,1,kz);g.translate(x,y,z);return pinta(g,c,t);};
export const bola=(r,a,b,x,y,z,c,t=0,s)=>{const g=new T.SphereGeometry(r,a,b);if(s)g.scale(...s);g.translate(x,y,z);return pinta(g,c,t);};
export const une=l=>T.mergeGeometries(l.map(g=>{for(const k of Object.keys(g.attributes))if(!['position','normal','uv','color','tinte'].includes(k))g.deleteAttribute(k);return g;}));

// material estándar cuyo color de instancia solo tiñe las zonas marcadas (camisetas, carrocerías, paredes…)
export function matTinte(o={},extra){const m=new T.MeshStandardMaterial({vertexColors:true,roughness:0.75,...o});m.onBeforeCompile=s=>{
  s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float tinte;').replace('#include <color_vertex>','vColor=vec3(1.0);\n#ifdef USE_INSTANCING_COLOR\nvColor=mix(color,instanceColor,tinte);\n#else\nvColor=color;\n#endif');
  if(extra)extra(s);};m.customProgramCacheKey=()=>'tinte'+(extra?extra.name||extra.toString().length:'');return m;}

export function instancias(g,m,lista,o={}){const q=new T.InstancedMesh(g,m,Math.max(1,lista.length));q.count=lista.length;const a=new T.Matrix4(),p=new T.Vector3(),r=new T.Quaternion(),s=new T.Vector3(),Y=new T.Vector3(0,1,0),c=new T.Color();
  lista.forEach((e,i)=>{p.set(e.x,e.y||0,e.z);r.setFromAxisAngle(Y,e.r||0);const k=e.s||1;s.set(e.sx||k,e.sy||k,e.sz||k);a.compose(p,r,s);q.setMatrixAt(i,a);if(e.c!==undefined){c.set(e.c);if(e.l)c.multiplyScalar(e.l);q.setColorAt(i,c);}});
  q.castShadow=!!o.som;q.receiveShadow=o.rec!==false;q.computeBoundingSphere();return q;}
// reparte una lista en cuadrículas para que lo que queda fuera de cámara no se dibuje
export function porZonas(lista,t,f){const z=new Map();for(const e of lista){const k=Math.floor(e.x/t)+'|'+Math.floor(e.z/t);z.has(k)?z.get(k).push(e):z.set(k,[e]);}for(const l of z.values())f(l);}

// el azar del suelo sale de una textura pequeña ya calculada: una lectura en vez de cuatro cuentas por píxel (es lo que más pesa al pintar)
export const RU={value:(()=>{const r=rng(77),d=new Uint8Array(65536);for(let i=0;i<65536;i++)d[i]=r()*256;const t=new T.DataTexture(d,256,256,T.RedFormat,T.UnsignedByteType);t.wrapS=t.wrapT=T.RepeatWrapping;t.magFilter=T.LinearFilter;t.minFilter=T.LinearFilter;t.generateMipmaps=false;t.unpackAlignment=1;t.needsUpdate=true;return t;})()};
export const RUIDO=`uniform sampler2D uRu;
float hz(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vz(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return textureLod(uRu,(i+f+0.5)/256.0,0.0).r;}
float fz(vec2 p){return vz(p)*0.55+vz(p*2.13+7.1)*0.3+vz(p*4.7+3.3)*0.15;}
`;

// emblema del juego (M y D como un solo trazo de pista), centrado en x, y con alto h
export function emblema(g,x,y,h){const k=h/100;g.save();g.translate(x-62*k,y-h/2);g.scale(k,k);g.transform(1,0,-0.231,1,0,0);let q=g.createLinearGradient(0,0,73,100);q.addColorStop(0,'#ff6a1f');q.addColorStop(0.5,'#ec0b1c');q.addColorStop(1,'#a80010');g.fillStyle=q;g.fill(new Path2D('M0 100V0H23L48 42L73 0V40L48 82L21 37V100Z'));g.fillStyle='#f2f4f7';g.fill(new Path2D('M77 0H106C137 0 148 23 148 50C148 77 137 100 106 100H77ZM98 21V79H106C121 79 126 66 126 50C126 34 121 21 106 21Z'),'evenodd');
  if(h>60){g.lineWidth=2;g.setLineDash([7.5,6]);g.strokeStyle='#fff';g.stroke(new Path2D('M10.5 97V16M15 12L48 62L71 24'));g.strokeStyle='#d4101c';g.stroke(new Path2D('M87.5 97V10.5H106C129 10.5 137 28 137 50C137 72 129 89.5 106 89.5H94'));}g.restore();}
