// Motor 3D de Motorsport Driver. Dibuja lo que el juego simula: no toca la física ni las reglas.
import {T,M,BASE,rng,lim,mez,suave,wrapA,lienzo,textura,texLienzo,geo,RUIDO,RU,lienzoGL} from './util.js';
import {Coches,ejes,safety,cargaModelo,cargaTex,ESC} from './coches.js';
import {construye,recursos} from './pista.js';
import {baldosas,CS} from './baldosas.js';
import {equipos} from './parada.js';
import {restos} from './accidente.js';

const SOL_U=0.584,SOL_E=47.9*Math.PI/180;      // dónde está el sol en la foto del cielo
const VERT='varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.0,1.0);}';

export async function crear(cv,G,avisa=()=>{},rd=lienzoGL(cv)){
  const movil=/Android|iPhone|iPad|Mobile/i.test(navigator.userAgent)||matchMedia('(pointer:coarse)').matches;
  cv.addEventListener('webglcontextlost',e=>{e.preventDefault();motor.roto=true;});
  const esc=new T.Scene(),cam=new T.PerspectiveCamera(50,1,0.25,7000),U={agua:{value:0},llu:{value:0},t:{value:0}};
  esc.fog=new T.FogExp2(0xb9cbdb,0.00034);
  const sol=new T.DirectionalLight(0xfff1dc,3.6);sol.castShadow=true;sol.shadow.bias=-0.0004;sol.shadow.normalBias=0.035;esc.add(sol,sol.target);
  const cielo=await luzCielo();
  const dirS=new T.Vector3(0,1,0),BA=baldosas({rd,esc,sol,dir:dirS});cam.layers.enable(CS);
  const coches=new Coches(esc,!movil,BA.escS);let sc=null,ac=null,pista=null,clave='',alta=!movil,gfx=-1;

  // ---- cielo ----
  const domo=new T.Mesh(new T.SphereGeometry(5200,48,24),new T.ShaderMaterial({side:T.BackSide,depthWrite:false,depthTest:false,fog:false,uniforms:{m:{value:cielo.fondo},g:{value:0},ll:U.agua,ho:{value:new T.Color()}},
    vertexShader:'varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*mat4(mat3(modelViewMatrix))*vec4(position,1.0);gl_Position=p.xyww;}',
    fragmentShader:`varying vec3 vD;uniform sampler2D m;uniform float g,ll;uniform vec3 ho;void main(){vec3 d=normalize(vD);float u=atan(d.z,d.x)/6.28318+0.5-g,v=acos(clamp(d.y,-1.0,1.0))/3.14159;vec3 c=textureLod(m,vec2(fract(u),min(v/0.5625,0.999)),0.0).rgb;c=mix(vec3(dot(c,vec3(0.2,0.7,0.1))),c,0.82)*1.3+vec3(0.012,0.018,0.026);
float l=dot(c,vec3(0.3,0.6,0.1));c=mix(c,vec3(0.30,0.33,0.37)*(0.55+0.6*l),ll*0.92);c=mix(c,ho,smoothstep(0.09,-0.01,d.y)*0.85);gl_FragColor=vec4(c,1.0);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`}));domo.renderOrder=-1000;domo.frustumCulled=false;esc.add(domo);

  // las sombras del coche de seguridad y de los mecánicos también van a la máscara: comparten figura y posición con los de verdad
  let gE=null,gC=null,gR=null;function gemelos(){if(ac&&!gR){gR=new T.Group();for(const o of ac.children){const k=new T.InstancedMesh(o.geometry,o.material,o.instanceMatrix.count);k.instanceMatrix=o.instanceMatrix;k.frustumCulled=false;k.castShadow=true;if(o.customDepthMaterial)k.customDepthMaterial=o.customDepthMaterial;k.userData.o=o;gR.add(k);}BA.escS.add(gR);}if(gE)gE.removeFromParent();if(gC)gC.removeFromParent();gE=gC=null;const q=pista&&pista.equipo;if(q){gE=new T.Group();for(const o of q.children)if(o.castShadow){const k=new T.InstancedMesh(o.geometry,o.material,o.instanceMatrix.count);k.instanceMatrix=o.instanceMatrix;k.frustumCulled=false;k.castShadow=true;if(o.customDepthMaterial)k.customDepthMaterial=o.customDepthMaterial;k.userData.o=o;gE.add(k);}BA.escS.add(gE);}if(sc&&sc.isObject3D){gC=new T.Group();for(const o of sc.children)if(o.castShadow){const k=new T.Mesh(o.geometry,o.material);k.position.copy(o.position);k.quaternion.copy(o.quaternion);k.scale.copy(o.scale);k.frustumCulled=false;gC.add(k);}BA.escS.add(gC);}}

  // ---- efectos: humo, chispas, marcas, sombras de contacto, calcas ----
  const NP=260,pg=new T.InstancedBufferGeometry();pg.setAttribute('position',new T.Float32BufferAttribute([-1,-1,0,1,-1,0,-1,1,0,1,1,0],3));pg.setIndex([0,1,2,1,3,2]);const pA=new T.InstancedBufferAttribute(new Float32Array(NP*4),4),pB=new T.InstancedBufferAttribute(new Float32Array(NP*4),4),pS=new T.InstancedBufferAttribute(new Float32Array(NP*2),2);pg.setAttribute('a',pA);pg.setAttribute('b',pB);pg.setAttribute('sm',pS);
  const humo=new T.Mesh(pg,new T.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{uRu:RU,luz:{value:1}},vertexShader:`attribute vec4 a,b;attribute vec2 sm;varying vec2 q;varying vec4 c;varying vec2 sd;void main(){q=position.xy;c=b;sd=sm;vec4 p=viewMatrix*vec4(a.xyz,1.0);c.a*=smoothstep(1.5,11.0,-p.z);p.xy+=position.xy*a.w;gl_Position=projectionMatrix*p;}`,
    fragmentShader:`varying vec2 q;varying vec4 c;varying vec2 sd;uniform float luz;${RUIDO}void main(){float r=dot(q,q);if(r>1.0)discard;float gi=sd.x*6.3+sd.y*0.5,co=cos(gi),si=sin(gi);vec2 w=mat2(co,-si,si,co)*q*(1.7-0.5*sd.y)+sd.x*37.0;float n=fz(w+0.6*fz(w*1.7)),n2=fz(w+vec2(co,-si)*0.14+vec2(si,co)*0.14);float al=c.a*(1.0-r)*smoothstep(0.20+0.18*sd.y,0.80,n+0.38*(1.0-r));gl_FragColor=vec4(c.rgb*luz*clamp(0.88+0.16*(q.x+q.y)+1.5*(n-n2),0.45,1.35),al);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`}));humo.frustumCulled=false;humo.renderOrder=20;esc.add(humo);
  const TH=[[0.72,0.72,0.74,0.27],[0.40,0.31,0.19,0.30],[0.12,0.12,0.13,0.27],[0.93,0.95,0.97,0.30],[0.66,0.57,0.42,0.40],[0.62,0.66,0.72,0.30]];   // humo de goma, tierra, humo negro, polvo del extintor, grava, agua: color y opacidad
  // chispas: trazos con grosor, del blanco al rojo según se enfrían
  const NC=340,chG=new T.InstancedBufferGeometry(),chA=new T.InstancedBufferAttribute(new Float32Array(NC*4),4),chB=new T.InstancedBufferAttribute(new Float32Array(NC*3),3);chG.setAttribute('position',pg.attributes.position);chG.setIndex(pg.index);chG.setAttribute('a',chA);chG.setAttribute('v',chB);
  const chis=new T.Mesh(chG,new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,vertexShader:`attribute vec4 a;attribute vec3 v;varying vec2 q;varying float c;void main(){q=position.xy;c=a.w;vec4 p=viewMatrix*vec4(a.xyz,1.0),r=viewMatrix*vec4(a.xyz-v,1.0);vec2 d=p.xy-r.xy;float l=length(d);d=l>0.001?d/l:vec2(1.0,0.0);vec4 m=mix(r,p,position.x*0.5+0.5);m.xy+=d*position.x*0.03+vec2(-d.y,d.x)*position.y*0.045;gl_Position=projectionMatrix*m;}`,
    fragmentShader:`varying vec2 q;varying float c;void main(){float k=(1.0-q.y*q.y)*smoothstep(-1.0,0.9,q.x);gl_FragColor=vec4(mix(vec3(2.2,0.35,0.03),vec3(8.0,4.6,1.7),c*c)*k*(0.25+0.75*c),1.0);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`}));chis.frustumCulled=false;chis.renderOrder=21;esc.add(chis);
  const suelo=(m,k)=>{m.depthTest=false;m.depthWrite=false;m.transparent=false;m.blending=T.CustomBlending;m.blendSrc=T.SrcAlphaFactor;m.blendDst=T.OneMinusSrcAlphaFactor;m.blendSrcAlpha=T.ZeroFactor;m.blendDstAlpha=T.OneFactor;m.userData.k=k;return m;};
  const NS=2600,skP=new T.BufferAttribute(new Float32Array(NS*12),3),skG=new T.BufferGeometry();skG.setAttribute('position',skP);{const i=[];for(let k=0;k<NS;k++)i.push(k*4,k*4+1,k*4+2,k*4+1,k*4+3,k*4+2);skG.setIndex(i);}skP.setUsage(T.DynamicDrawUsage);
  const marcas=new T.Mesh(skG,suelo(new T.MeshBasicMaterial({color:0x040404,opacity:0.42,side:T.DoubleSide})));marcas.frustumCulled=false;marcas.renderOrder=-20;esc.add(marcas);let skU=null,skL=null,skI=0,skM=0;
  const placa=(tex,n,k,op=1,c=0xffffff)=>{const g=new T.PlaneGeometry(1,1);g.rotateX(-Math.PI/2);const q=new T.InstancedMesh(g,suelo(new T.MeshBasicMaterial({map:tex,opacity:op,color:c})),n);q.frustumCulled=false;q.renderOrder=k;q.count=0;q.setColorAt(0,new T.Color(1,1,1));esc.add(q);return q;};
  const contacto=placa(texLienzo(lienzo(128,64,c=>{const im=c.createImageData(128,64);for(let y=0;y<64;y++)for(let x=0;x<128;x++){const u=Math.abs(x/63.5-1),v=Math.abs(y/31.5-1),d=Math.hypot(Math.max(0,u-0.62)/0.38,Math.max(0,v-0.45)/0.55);im.data[(y*128+x)*4+3]=255*Math.pow(Math.max(0,1-d),1.5);}c.putImageData(im,0,0);})),64,-12,0.82);
  const mancha=placa(texLienzo(lienzo(64,64,c=>{const g=c.createRadialGradient(32,32,2,32,32,32);g.addColorStop(0,'rgba(255,255,255,1)');g.addColorStop(0.7,'rgba(255,255,255,.85)');g.addColorStop(1,'rgba(255,255,255,0)');c.fillStyle=g;c.fillRect(0,0,64,64);})),420,-15,0.8);
  // luces de freno y destellos
  const NG=70,gA=new T.InstancedBufferAttribute(new Float32Array(NG*4),4),gB=new T.InstancedBufferAttribute(new Float32Array(NG*4),4),gg=new T.InstancedBufferGeometry();gg.setAttribute('position',pg.attributes.position);gg.setIndex(pg.index);gg.setAttribute('a',gA);gg.setAttribute('b',gB);
  const brillo=new T.Mesh(gg,new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,vertexShader:`attribute vec4 a,b;varying vec2 q;varying vec4 c;void main(){q=position.xy;c=b;vec4 p=viewMatrix*vec4(a.xyz,1.0);p.xy+=position.xy*a.w;p.z+=0.25;gl_Position=projectionMatrix*p;}`,fragmentShader:`varying vec2 q;varying vec4 c;void main(){float r=length(q);if(r>1.0)discard;gl_FragColor=vec4(c.rgb*(smoothstep(0.24,0.12,r)*5.0+pow(1.0-r,3.0)*0.9)*c.a,1.0);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`}));brillo.frustumCulled=false;brillo.renderOrder=22;esc.add(brillo);
  // lluvia: trazos finos en diagonal sobre la imagen, como en la vista de siempre
  const NL=420,llA=new Float32Array(NL*6);{const r=rng(5);for(let i=0;i<NL;i++){const x=r(),y=r(),z=r();llA.set([x,y,z,x,y,-1-z],i*6);}}const llG=new T.BufferGeometry();llG.setAttribute('position',new T.BufferAttribute(llA,3));
  const lluvia=new T.LineSegments(llG,new T.ShaderMaterial({transparent:true,depthWrite:false,depthTest:false,uniforms:{t:U.t,w:U.llu},vertexShader:'uniform float t;varying float a;void main(){float f=step(position.z,-0.5),k=f>0.5?-1.0-position.z:position.z;vec2 p=fract(position.xy+vec2(-0.45,-1.0)*t*(1.5+k))*2.3-1.15;p+=f*vec2(0.012,0.05)*(0.6+k);a=(1.0-f)*(0.35+0.65*k);gl_Position=vec4(p,0.0,1.0);}',fragmentShader:'uniform float w;varying float a;void main(){gl_FragColor=vec4(0.74,0.80,0.88,a*0.42*w);}'}));lluvia.frustumCulled=false;lluvia.renderOrder=30;lluvia.visible=false;esc.add(lluvia);
  // flecha de cambio de carril y marca de frenada
  const flecha=new T.Mesh(geo([0,0,-1, 0.8,0,0, 0.35,0,0, 0.35,0,0.8, -0.35,0,0.8, -0.35,0,0, -0.8,0,0],[0,6,1, 5,4,2, 4,3,2]),new T.MeshBasicMaterial({color:0x2f8bff,transparent:true,opacity:0.85,side:T.DoubleSide,depthWrite:false}));flecha.renderOrder=6;flecha.visible=false;esc.add(flecha);

  const frena=new T.Mesh(new T.PlaneGeometry(0.42,3.4).rotateX(-Math.PI/2),suelo(new T.MeshBasicMaterial({color:0xffc814,opacity:0.92})));frena.renderOrder=-14;frena.visible=false;esc.add(frena);

  // ---- posproceso ----
  // La escena se pinta ya con su color final en un lienzo propio con suavizado (así los bordes de los coches salen limpios aunque brillen) y de ahí se pasa a la pantalla,
  // que siempre está a su resolución: si hay potencia se pinta con más puntos de los que se ven; si falta, con menos y realzando el detalle.
  const pan=new T.Mesh(new T.PlaneGeometry(2,2)),ep=new T.Scene();ep.add(pan);pan.frustumCulled=false;const oc=new T.OrthographicCamera(-1,1,1,-1,0,1);let rt=null,b1,b2,b3,b4;
  const sh=(f,u)=>new T.ShaderMaterial({depthTest:false,depthWrite:false,toneMapped:false,uniforms:u,vertexShader:VERT,fragmentShader:'varying vec2 vUv;'+f});
  const mBr=sh('uniform sampler2D t;uniform vec2 p,k;void main(){vec3 c=vec3(0.0);for(int i=0;i<4;i++)c+=min(texture2D(t,vUv*k+p*vec2(i<2?-1.0:1.0,mod(float(i),2.0)*2.0-1.0)).rgb,vec3(1.0));c*=0.25;c*=c;float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(0.72,1.0,l),1.0);}',{t:{value:null},p:{value:new T.Vector2()},k:{value:new T.Vector2(1,1)}});
  const mDe=sh('uniform sampler2D t;uniform vec2 d;void main(){vec3 c=texture2D(t,vUv).rgb*0.227;c+=(texture2D(t,vUv+d*1.385).rgb+texture2D(t,vUv-d*1.385).rgb)*0.316;c+=(texture2D(t,vUv+d*3.231).rgb+texture2D(t,vUv-d*3.231).rgb)*0.0703;gl_FragColor=vec4(c,1.0);}',{t:{value:null},d:{value:new T.Vector2()}});
  const mFi=sh(`uniform sampler2D t,g,h;uniform float bl,ti,as,ni;uniform vec2 p,k;
vec3 L(vec2 o){return texture2D(t,clamp(vUv*k+o*p,p*0.5,k-p*0.5)).rgb;}
void main(){vec2 q=vUv-vec2(0.5,0.52);float r=length(q*vec2(min(as,1.6),1.0));vec3 c=L(vec2(0.0)),n=L(vec2(0.0,1.0)),s=L(vec2(0.0,-1.0)),e=L(vec2(1.0,0.0)),o=L(vec2(-1.0,0.0));
vec3 mn=min(c,min(min(n,s),min(e,o))),mx=max(c,max(max(n,s),max(e,o)));c=clamp(c+(c-(n+s+e+o)*0.25)*ni,mn,mx);
if(bl>0.5)c+=(texture2D(g,vUv).rgb*0.20+texture2D(h,vUv).rgb*0.20)*(1.0-c);c=mix(vec3(dot(c,vec3(0.2126,0.7152,0.0722))),c,1.1);c=clamp(c,0.0,1.0);c=mix(c,c*c*(3.0-2.0*c),0.22);
c*=1.0-0.3*smoothstep(0.45,1.05,r);c+=(fract(sin(dot(vUv+ti,vec2(12.9898,78.233)))*43758.5453)-0.5)*0.009;gl_FragColor=vec4(c,1.0);}`,{t:{value:null},g:{value:null},h:{value:null},bl:{value:0},ni:{value:0},p:{value:new T.Vector2()},k:{value:new T.Vector2(1,1)},ti:{value:0},as:{value:1}});
  const pasa=(m,d)=>{pan.material=m;rd.setRenderTarget(d);rd.render(ep,oc);};
  function objetivos(w,h){for(const r of [rt,b1,b2,b3,b4])r&&r.dispose();const o={depthBuffer:false};rt=new T.WebGLRenderTarget(w,h,{samples:4});rd.initRenderTarget(rt);rt.isXRRenderTarget=true;rt.texture.colorSpace=T.SRGBColorSpace;   // con esa marca three aplica el tono y el color al pintar en él, como en la pantalla
    b1=new T.WebGLRenderTarget(Math.max(1,w>>2),Math.max(1,h>>2),o);b2=b1.clone();b3=new T.WebGLRenderTarget(Math.max(1,w>>4),Math.max(1,h>>4),o);b4=b3.clone();}

  // zona del lienzo que se usa: cambiar la nitidez no obliga a rehacerlo (rehacerlo en plena carrera era un tirón)
  const zona=(w,h)=>{rt.viewport.set(0,0,w,h);rt.scissor.set(0,0,w,h);rt.scissorTest=true;for(const m of [mBr,mFi]){m.uniforms.k.value.set(w/rt.width,h/rt.height);m.uniforms.p.value.set(1/rt.width,1/rt.height);}};

  // ---- sombras: las del circuito no cambian, así que se guardan y solo se rehacen cuando la vista se sale de lo guardado; en cada fotograma se copian y se añaden las de los coches ----
  let sombraN=1,copia=null,limpio=0;const pinS=rd.shadowMap.render,dinam=()=>[coches.grupo,sc,ac,pista&&pista.equipo].filter(Boolean),SM=[];let dinS=true;
  rd.shadowMap.render=function(l,s,c){if(s!==esc||!l.length||l[0]!==sol)return pinS.call(this,l,s,c);if(c===BA.camT){const di=dinam(),v=di.map(o=>o.visible);di.forEach(o=>{o.visible=false;});pinS.call(this,l,s,cam);di.forEach((o,i)=>{o.visible=v[i];});return;}
    if(!dinS&&!sombraN&&limpio)return;const S=sol.shadow,di=dinam(),gl=rd.getContext(),borra=rd.clear;
    const copiaA=(a,b)=>{const f=t=>rd.properties.get(t).__webglFramebuffer,x=a.width,y=a.height;rd.state.setScissorTest(false);rd.state.bindFramebuffer(gl.READ_FRAMEBUFFER,f(a));rd.state.bindFramebuffer(gl.DRAW_FRAMEBUFFER,f(b));gl.blitFramebuffer(0,0,x,y,0,0,x,y,gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT,gl.NEAREST);rd.state.bindFramebuffer(gl.READ_FRAMEBUFFER,null);};
    if(sombraN||!S.map||!copia){sombraN=0;motor.rehechas++;const v=di.map(o=>o.visible);di.forEach(o=>{o.visible=false;});pinS.call(this,l,s,c);di.forEach((o,i)=>{o.visible=v[i];});
      if(!copia||copia.width!==S.map.width){if(copia)copia.dispose();copia=new T.WebGLRenderTarget(S.map.width,S.map.height,{minFilter:T.NearestFilter,magFilter:T.NearestFilter});rd.initRenderTarget(copia);}copiaA(S.map,copia);}
    else if(!limpio)copiaA(copia,S.map);
    const d=rd.getRenderTarget();limpio=1;if(!dinS){rd.setRenderTarget(d);return;}limpio=0;
    rd.clear=()=>{};try{for(const o of [BA.escS,...di])if(o.visible)pinS.call(this,l,o,c);}finally{rd.clear=borra;}rd.setRenderTarget(d);};

  async function luzCielo(){const [a,b,fondo]=await Promise.all([textura('tex/cielo-luz.png'),textura('tex/cielo-exp.png'),textura('tex/cielo.webp',{srgb:1})]);fondo.generateMipmaps=false;fondo.minFilter=T.LinearFilter;fondo.wrapS=T.RepeatWrapping;
    const lee=t=>{const i=t.image,c=lienzo(i.width,i.height,g=>g.drawImage(i,0,0));return c.getContext('2d').getImageData(0,0,i.width,i.height).data;},m=lee(a),e=lee(b),W=a.image.width,H=a.image.height;return {m,e,W,H,fondo};}
  // cada circuito gira el cielo para que el sol venga de detrás y de lado en la recta de meta
  let env=null;function ilumina(){const S=G.scn,C=G.center,az=C.ang[0]+Math.PI*0.72,g=((az-SOL_U)/(2*Math.PI)%1+1)%1,{m,e,W,H}=cielo,D=new Float32Array(W*H*4),ds=Math.round(g*W);
    for(let y=0;y<H;y++)for(let x=0;x<W;x++){const o=(y*W+x)*4,q=((H-1-y)*W+(x+ds)%W)*4,k=Math.pow(2,e[o]-128)/255;D[q]=m[o]*k;D[q+1]=m[o+1]*k;D[q+2]=m[o+2]*k;D[q+3]=1;}
    const t=new T.DataTexture(D,W,H,T.RGBAFormat,T.FloatType);t.mapping=T.EquirectangularReflectionMapping;t.magFilter=t.minFilter=T.LinearFilter;t.needsUpdate=true;const pm=new T.PMREMGenerator(rd),r=pm.fromEquirectangular(t);if(env)env.dispose();env=r;esc.environment=r.texture;pm.dispose();t.dispose();
    domo.material.uniforms.g.value=g;dirS.set(Math.cos(az)*Math.cos(SOL_E),Math.sin(SOL_E),Math.sin(az)*Math.cos(SOL_E));}

  // ---- cámara: la vista desde arriba del juego, tal cual (mismo punto, giro, zum y anclaje en pantalla) ----
  const V={x:0,z:0,R:60,h:88,ppm:8};
  function camara(){const C=G.vista;if(!C)return;const dx=W/2-C.ax-G.SHX,dy=H/2-C.ay-G.SHY,co=Math.cos(C.rot),si=Math.sin(C.rot),u=(co*dx+si*dy)/C.sc+C.x,v=(-si*dx+co*dy)/C.sc+C.y;
    V.x=u*M;V.z=v*M;V.R=Math.hypot(W,H)/2/C.sc*M;V.h=Math.max(99,V.R*1.9);V.ppm=C.sc/M*D;
    cam.position.set(V.x,V.h,V.z);cam.up.set(-si,0,-co);cam.lookAt(V.x,0,V.z);cam.fov=2*Math.atan(H/2/C.sc*M/V.h)*180/Math.PI;cam.near=V.h*0.3;cam.far=V.h+60;cam.updateProjectionMatrix();}

  // ---- boxes: mecánicos, gatos, pistolas y semáforo de cada equipo (parada.js) ----
  const mt=new T.Matrix4(),qt=new T.Quaternion(),eY=new T.Vector3(0,1,0),pv=new T.Vector3(),sv=new T.Vector3(1,1,1),cc=new T.Color(),luces=[];
  function mecanicos(){const q=pista.equipo;luces.length=0;if(!q)return;const PI=G.pitInfo(),C=G.center,me=G.cars[0];q.visible=me?Math.min(...[0,0.5,1].map(t=>{const p=G.sample(C,(PI.sE+PI.L*t)%C.len);return Math.hypot(p.x-me.x,p.y-me.y);}))<1600:true;
    if(q.visible)q.userData.actualiza(G,U.t.value,(x,y,z,v,k)=>luces.push([x,y,z,v,k]));}

  function efectos(dt){let n=0;const L=G.smoke;for(const s of L){if(n>=NP)break;if(s.sd==null){s.sd=(n*0.618+U.t.value*3.7)%1;s.l0=s.l;}const w=s.w,ed=1-lim(s.l/(s.l0||1),0,1),T0=TH[w?5:s.d|0],al=lim(s.l*1.15,0,1)*(s.k?Math.min(1,ed*9+0.25):1)*T0[3],r=s.r*M*(w?2.0:2.1);pA.setXYZW(n,s.x*M,r*0.55+(s.z||0)*M+ed*(w?0.5:s.k?1.5:0.8),s.y*M,r);pB.setXYZW(n,T0[0],T0[1],T0[2],al);pS.setXY(n,s.sd,ed);n++;}pg.instanceCount=n;humo.visible=n>0;pA.needsUpdate=pB.needsUpdate=pS.needsUpdate=true;
    n=0;for(const s of G.sparks){if(n>=NC)break;const z=s.z!=null?s.z*M:0.05+Math.max(0,Math.sin(lim(s.l*3,0,3.1)))*0.35,q=s.z!=null?0.03:0.035,cal=lim(s.l*2.2,0,1);chA.setXYZW(n,s.x*M,z+0.03,s.y*M,cal);chB.setXYZ(n,s.vx*M*q,(s.vz||0)*M*q,s.vy*M*q);n++;}chG.instanceCount=n;chis.visible=n>0;chA.needsUpdate=chB.needsUpdate=true;
    // las marcas de goma se añaden una a una al final (y se suben solo las nuevas)
    const K=G.skids,nk=K.length;if(K!==skU){skU=K;skL=null;skI=skM=0;}
    if(nk&&K[nk-1]!==skL){let i=nk-1;while(i>=0&&K[i]!==skL&&nk-i<NS)i--;const i0=skI;let c=0;for(i++;i<nk;i++){const s=K[i],dx=s[2]-s[0],dy=s[3]-s[1],l=Math.hypot(dx,dy)||1,ux=-dy/l*0.12,uy=dx/l*0.12;let q=skI*4;skP.setXYZ(q++,s[0]*M+ux,0,s[1]*M+uy);skP.setXYZ(q++,s[0]*M-ux,0,s[1]*M-uy);skP.setXYZ(q++,s[2]*M+ux,0,s[3]*M+uy);skP.setXYZ(q,s[2]*M-ux,0,s[3]*M-uy);skI=(skI+1)%NS;c++;}
      skL=K[nk-1];skM=Math.min(NS,Math.max(skM,i0+c));if(i0+c<=NS)skP.addUpdateRange(i0*12,c*12);else skP.addUpdateRange(0,NS*12);skP.needsUpdate=true;}
    skG.setDrawRange(0,skM*6);marcas.visible=skM>0;
    // sombra pegada al suelo bajo cada coche, luces de freno
    let k=0,g=0;const lar=5.4*G.KL.clen/38*ESC,kt=G.KL.id==='kart',an=lar*(kt?0.6:0.4),off=G.KL.off*M,osc=1-0.35*U.agua.value;for(const c of G.cars){const e=coches.est.get(c);if(!e||k>=64)continue;const sa=e.alt||e.vue>0.5?Math.max(0,1-(e.alt||0)*0.9-(e.vue>0.5?0.35:0)):1;qt.setFromAxisAngle(eY,-c.h);mt.compose(pv.set(e.x,0,e.z),qt,sv.set(lar*(kt?1.0:1.1)*sa,1,an*(kt?1.12:1.3)*sa));contacto.setMatrixAt(k,mt);contacto.setColorAt(k,cc.setRGB(0,0,0));k++;
      const co=Math.cos(c.h),si=Math.sin(c.h);if(g<NG-4&&e.d<260&&G.KL.tail&&c.state!=='out'){const fr=c.braking&&c.state==='slot',ll=U.agua.value>0.25&&Math.sin(U.t.value*14)>0,gt=G.KL.id==='gt';if(fr||ll||c.state==='pit')for(const z of gt?[-0.62,0.62]:[0]){gA.setXYZW(g,e.x-co*lar*0.495-si*z*ESC,(gt?0.78:0.36)*ESC,e.z-si*lar*0.495+co*z*ESC,fr?0.42:0.34);gB.setXYZW(g,1,0.05,0.02,fr?1:0.75);g++;}}}
    contacto.material.opacity=kt?0.3:0.68;contacto.count=k;contacto.instanceMatrix.needsUpdate=true;
    // coche de seguridad
    const S=G.SC,vs=S.on&&S.vis&&G.phase==='race';if(sc){sc.visible=vs;if(vs){const q=G.sample(G.center,S.s);sc.position.x=(q.x-Math.sin(q.a)*S.lat)*M;sc.position.z=(q.y+Math.cos(q.a)*S.lat)*M;sc.rotation.y=Math.PI-q.a;for(const r of sc.userData.ru)r.rotation.z+=S.v*M*dt/0.33;const bl=S.off?2:Math.floor(U.t.value*5.5)%2;sc.userData.luz.forEach((l,i)=>{l.material.color.setRGB(i===bl?9:0.5,i===bl?4:0.2,0);const z=(i?1:-1)*0.25;if(i===bl){gA.setXYZW(g,sc.position.x-Math.cos(q.a)*0.3-Math.sin(q.a)*z,1.42,sc.position.z-Math.sin(q.a)*0.3+Math.cos(q.a)*z,0.9);gB.setXYZW(g,1,0.5,0.05,1);g++;}});}}
    if(pista.luces){const on=G.phase==='lights'?Math.min(5,Math.floor(G.lightsT/0.68)):0;for(const l of pista.luces){const e=l.userData.i<on;l.material.color.setRGB(e?7:0.03,e?0.35:0.008,e?0.15:0.006);if(e&&g<NG){gA.setXYZW(g,l.position.x,l.position.y,l.position.z,0.7);gB.setXYZW(g,1,0.06,0.03,0.5);g++;}}}
    for(const [x,y,z,v,k] of luces){if(g>=NG)break;gA.setXYZW(g,x,y,z,1.5*k);v?gB.setXYZW(g,0.05,1,0.25,0.8):gB.setXYZW(g,1,0.06,0.03,0.7);g++;}
    gg.instanceCount=g;brillo.visible=g>0;gA.needsUpdate=gB.needsUpdate=true;
    // aceite, restos y marca de frenada
    let m=0;const pt=(x,y,sx,sz,r,c)=>{if(m>=420)return;qt.setFromAxisAngle(eY,-r);mt.compose(pv.set(x*M,0,y*M),qt,sv.set(sx*M,1,sz*M));mancha.setMatrixAt(m,mt);mancha.setColorAt(m,cc.set(c));m++;},C=G.center;
    for(const o of G.OIL)for(let d=0;d<=o.len;d+=5){const u=d/o.len,q=G.sample(C,(o.s+d)%C.len),w=(3+15*Math.pow(1-u,1.7))*(1+0.22*Math.sin(d*0.11+o.s)),l=o.lat+Math.sin(d*0.045+o.s)*2.6*u;pt(q.x-Math.sin(q.a)*l,q.y+Math.cos(q.a)*l,w*1.3,w,q.a,'#050506');}
    if(G.markS!=null&&G.cars[0]){const q=G.sample(C,G.markS),l=G.cars[0].lat;frena.visible=true;frena.position.set((q.x-Math.sin(q.a)*l)*M,0,(q.y+Math.cos(q.a)*l)*M);frena.rotation.y=-q.a;}else frena.visible=false;
    mancha.count=m;mancha.visible=m>0;mancha.instanceMatrix.needsUpdate=true;mancha.instanceColor.needsUpdate=true;
    const me=G.cars[0];flecha.visible=!!(me&&me.want&&me.state==='slot');if(flecha.visible){const w=me.want,co=Math.cos(me.h),si=Math.sin(me.h);flecha.position.set(me.x*M-co*off-si*w*2.1,0.25,me.y*M-si*off+co*w*2.1);flecha.rotation.y=-me.h+(w>0?Math.PI:0);flecha.material.opacity=0.65+0.3*Math.sin(U.t.value*9);}}

  let DA=0,TX=0;let W=1,H=1,D=1,DP=1,ex=0.8;const sombra=t=>{if(sol.shadow.mapSize.x===t)return;sombraN=1;sol.shadow.mapSize.set(t,t);if(sol.shadow.map){sol.shadow.map.dispose();sol.shadow.map=null;}};
  const motor={listo:false,roto:false,rehechas:0,BA,get nit(){return D;},encaja:1,rd,esc,cam3:cam,
    // d: puntos que se pintan por punto de la página; dp: los que tiene la pantalla; g: gráficos bajos; bl: resplandor; tx: lado del mapa de sombras
    tamano(w,h,d,g,dp=d,bl=!g,tx=g?1024:2048){const li=rd.uso!==motor||w!==W||h!==H||dp!==DP,re=li||motor.encaja||d>DA+0.001||g!==gfx||!rt;motor.post=bl;if(!re&&d===D)return;rd.uso=motor;W=w;H=h;D=d;DP=dp;gfx=g;cam.aspect=w/h;if(li){rd.setPixelRatio(dp);rd.setSize(w,h,false);}
      if(re){motor.encaja=0;DA=d;objetivos(Math.round(w*d),Math.round(h*d));sombra(tx);}zona(Math.round(w*d),Math.round(h*d));},
    // construye el circuito y los coches de la carrera actual
    async prepara(){const k=[G.opt.track,G.opt.rails,G.CARS.length,G.NCARS,G.KL.id].join('|'),kc=G.cars.map(c=>c.name).join();motor.listo=false;
      if(k!==clave||!pista){if(pista){esc.remove(pista.g);if(pista.equipo){esc.remove(pista.equipo);pista.equipo.userData.tira();}pista.g.traverse(o=>{if(o.geometry)o.geometry.dispose();if(o.material)for(const m of [o.material].flat()){for(const k of ['map','normalMap','emissiveMap'])if(m[k]&&m[k].isCanvasTexture)m[k].dispose();m.dispose();}if(o.isInstancedMesh)o.dispose();});pista=null;}
        const [p]=await Promise.all([construye(G,U,!movil&&!G.opt.gfx,v=>avisa(v*0.6)),cargaTex(G.KL.id),cargaModelo(G.KL.id,0)]);p.equipo=await equipos(G);{const N=await cargaModelo(G.KL.id,0);p.equipo.userData.ruedas(ejes(N,5.4*G.KL.clen/38*ESC/1.9*(G.KL.id==='kart'?0.86:1)));}pista=p;esc.add(p.g,p.equipo);p.g.traverse(o=>{if(o.isMesh&&o.renderOrder<=-30&&o.renderOrder>-200)o.layers.set(CS);});gemelos();clave=k;ilumina();}BA.vacia();
      if(!ac){ac=await restos();esc.add(ac);gemelos();}if(!sc)try{sc=await safety();esc.add(sc);gemelos();}catch(e){sc=null;}sombraN=1;centro=null;
      avisa(0.75);await coches.prepara(G);avisa(0.9);await new Promise(r=>setTimeout(r));calienta();await new Promise(r=>setTimeout(r));motor.fotograma(0,true);motor.listo=true;avisa(1);},
    fotograma(dt,prueba){if(!pista||motor.roto||!prueba&&!motor.listo)return false;U.t.value+=dt;const w=G.WX.w,nu=G.WX.n,luz=nu*0.92+w*0.08;U.agua.value=w;U.llu.value=G.WX.r;const llu=G.WX.r>0.03;
      camara();coches.actualiza(G,dt,V,movil||gfx);mecanicos();if(ac){ac.userData.actualiza(G,U.t.value,dt,V);coches.vacios=ac.userData.sin;}efectos(dt);for(const f of pista.anim)f(U.t.value);
      sol.intensity=4.3*(1-0.93*luz);esc.environmentIntensity=0.95*(1-0.3*luz);ex=0.86+0.42*luz;rd.toneMappingExposure=ex;esc.fog.color.setRGB(mez(0.47,0.33,luz),mez(0.58,0.37,luz),mez(0.70,0.42,luz));esc.fog.density=0;domo.material.uniforms.ho.value.copy(esc.fog.color);domo.position.copy(cam.position);humo.material.uniforms.luz.value=1.0-0.45*luz;
      lluvia.visible=llu;
      // el mapa de sombras abarca algo más de lo que se ve, adelantado hacia donde se avanza, y se ajusta a la rejilla para que no tiemble
      const nec=V.R+9,c=sol.shadow.camera,tx=sol.shadow.mapSize.x;let R=c.right;
      if(!centro||Math.hypot(V.x-centro.x,V.z-centro.z)+nec>R||R>nec*1.75){R=Math.pow(1.12,Math.ceil(Math.log(nec*1.28)/Math.log(1.12)));let vx=V.x-(ant?ant.x:V.x),vz=V.z-(ant?ant.z:V.z);const vl=Math.hypot(vx,vz),ad=vl>0.02&&vl<8?(R-nec)*0.8/vl:0,fx=V.x+vx*ad,fz=V.z+vz*ad;centro={x:fx,z:fz};sombraN=1;
        if(c.right!==R){c.left=-R;c.right=R;c.top=R;c.bottom=-R;c.near=1;c.far=R*2.4+120;c.updateProjectionMatrix();}const paso=2*R/tx;ej.set(-dirS.z,0,dirS.x).normalize();const ey=pv.crossVectors(dirS,ej);let a=fx*ej.x+fz*ej.z,b=fx*ey.x+fz*ey.z;const da=Math.round(a/paso)*paso-a,db=Math.round(b/paso)*paso-b;sol.target.position.set(fx+ej.x*da+ey.x*db,ey.y*db,fz+ej.z*da+ey.z*db);sol.position.copy(sol.target.position).addScaledVector(dirS,R*1.2+60);}
      ant={x:V.x,z:V.z};
      if(gE){gE.visible=pista.equipo.visible;for(const k of gE.children)k.count=k.userData.o.count;}if(gR){gR.visible=ac.visible;for(const k of gR.children)k.count=k.userData.o.count;}if(gC){gC.visible=sc.visible;gC.position.copy(sc.position);gC.quaternion.copy(sc.quaternion);gC.scale.copy(sc.scale);}
      rd.info.reset();
      // suelo guardado: si cubre la pantalla, el de verdad no se pinta
      const C=G.vista;vb.x=V.x;vb.z=V.z;vb.rot=C.rot;vb.sc=C.sc;vb.W=W;vb.H=H;vb.ppm=C.sc/M*DA;vb.vx=vis?V.x-vis.x:0;vb.vz=vis?V.z-vis.z:0;if(Math.hypot(vb.vx,vb.vz)>8)vb.vx=vb.vz=0;vis={x:V.x,z:V.z};
      const ba=!motor.directo&&BA.prepara(vb,(w+nu)/2);if(ba){cam.layers.disable(CS);BA.sombra(luz);}else cam.layers.enable(CS);dinS=!ba||!movil&&!gfx;
      rd.setRenderTarget(rt);rd.render(esc,cam);
      if(motor.post){mBr.uniforms.t.value=rt.texture;pasa(mBr,b1);const bl=(a,b)=>{mDe.uniforms.t.value=a.texture;mDe.uniforms.d.value.set(1/a.width,0);pasa(mDe,b);mDe.uniforms.t.value=b.texture;mDe.uniforms.d.value.set(0,1/a.height);pasa(mDe,a);};bl(b1,b2);mDe.uniforms.t.value=b1.texture;mDe.uniforms.d.value.set(1/b1.width,0);pasa(mDe,b3);bl(b3,b4);bl(b3,b4);}
      const u=mFi.uniforms;u.t.value=rt.texture;u.g.value=b1.texture;u.h.value=b3.texture;u.bl.value=motor.post?1:0;u.ni.value=D>=DP?0.12:lim(0.2+(1-D/DP)*0.9,0.2,0.55);u.ti.value=U.t.value%7;u.as.value=cam.aspect;pasa(mFi,null);
      return true;}};
  const ej=new T.Vector3();let centro=null,ant=null,vis=null;const vb={};
  // Antes de salir se pinta todo una vez en un rincón: humo, chispas, lluvia, coche de seguridad, zonas que aún no se ven… Así ningún programa ni textura se prepara en plena carrera.
  function calienta(){if(!rt)return;const L=[],p=motor.post;motor.fotograma(0,true);BA.vacia();BA.calienta();BA.sombra(0);cam.layers.enable(CS);dinS=true;limpio=0;
    esc.traverse(o=>{const q={o,v:o.visible,f:o.frustumCulled,c:o.count,b:o.onBeforeRender};L.push(q);o.visible=true;o.frustumCulled=false;if(o.isInstancedMesh){o.count=Math.max(1,o.count);o.onBeforeRender=()=>{};}});
    const gi=[pg,gg,chG].map(g=>g.instanceCount),dr=[skG].map(g=>g.drawRange.count);pg.instanceCount=gg.instanceCount=chG.instanceCount=1;skG.setDrawRange(0,6);const w=rt.viewport.z,h=rt.viewport.w;zona(16,16);
    try{rd.setRenderTarget(rt);sombraN=1;rd.render(esc,cam);}finally{for(const q of L){q.o.visible=q.v;q.o.frustumCulled=q.f;if(q.o.isInstancedMesh){q.o.count=q.c;q.o.onBeforeRender=q.b;}}pg.instanceCount=gi[0];gg.instanceCount=gi[1];chG.instanceCount=gi[2];skG.setDrawRange(0,dr[0]);zona(w,h);sombraN=1;}
    motor.post=true;motor.fotograma(0,true);motor.post=p;rd.setRenderTarget(null);}
  return motor;}
