// Motor 3D de Motorsport Driver. Dibuja lo que el juego simula: no toca la física ni las reglas.
import {T,M,BASE,rng,lim,mez,suave,wrapA,lienzo,textura,texLienzo,geo,RUIDO} from './util.js';
import {Coches,safety,cargaModelo,cargaTex,ESC} from './coches.js';
import {construye,recursos} from './pista.js';

const SOL_U=0.584,SOL_E=47.9*Math.PI/180;      // dónde está el sol en la foto del cielo
const VERT='varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.0,1.0);}';
export const CAMS=['Persecución','A bordo','Televisión','Helicóptero'];

export async function crear(cv,G,avisa=()=>{}){
  const movil=/Android|iPhone|iPad|Mobile/i.test(navigator.userAgent)||matchMedia('(pointer:coarse)').matches;
  const rd=new T.WebGLRenderer({canvas:cv,antialias:true,powerPreference:'high-performance',stencil:false});
  rd.outputColorSpace=T.SRGBColorSpace;rd.toneMapping=T.ACESFilmicToneMapping;rd.shadowMap.enabled=true;rd.shadowMap.type=T.PCFSoftShadowMap;rd.info.autoReset=false;
  cv.addEventListener('webglcontextlost',e=>{e.preventDefault();motor.roto=true;});
  const esc=new T.Scene(),cam=new T.PerspectiveCamera(50,1,0.25,7000),U={agua:{value:0},t:{value:0}};
  esc.fog=new T.FogExp2(0xb9cbdb,0.00034);
  const sol=new T.DirectionalLight(0xfff1dc,3.6);sol.castShadow=true;sol.shadow.bias=-0.0004;sol.shadow.normalBias=0.035;esc.add(sol,sol.target);
  const cielo=await luzCielo();
  const coches=new Coches(esc,!movil);let sc=null,pista=null,clave='',alta=!movil,gfx=-1;

  // ---- cielo ----
  const domo=new T.Mesh(new T.SphereGeometry(5200,48,24),new T.ShaderMaterial({side:T.BackSide,depthWrite:false,depthTest:false,fog:false,uniforms:{m:{value:cielo.fondo},g:{value:0},ll:U.agua,ho:{value:new T.Color()}},
    vertexShader:'varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*mat4(mat3(modelViewMatrix))*vec4(position,1.0);gl_Position=p.xyww;}',
    fragmentShader:`varying vec3 vD;uniform sampler2D m;uniform float g,ll;uniform vec3 ho;void main(){vec3 d=normalize(vD);float u=atan(d.z,d.x)/6.28318+0.5-g,v=acos(clamp(d.y,-1.0,1.0))/3.14159;vec3 c=textureLod(m,vec2(fract(u),min(v/0.5625,0.999)),0.0).rgb;c=mix(vec3(dot(c,vec3(0.2,0.7,0.1))),c,0.82)*1.3+vec3(0.012,0.018,0.026);
float l=dot(c,vec3(0.3,0.6,0.1));c=mix(c,vec3(0.30,0.33,0.37)*(0.55+0.6*l),ll*0.92);c=mix(c,ho,smoothstep(0.09,-0.01,d.y)*0.85);gl_FragColor=vec4(c,1.0);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`}));domo.renderOrder=-1000;domo.frustumCulled=false;esc.add(domo);

  // ---- efectos: humo, chispas, marcas, sombras de contacto, calcas ----
  const NP=260,pg=new T.InstancedBufferGeometry();pg.setAttribute('position',new T.Float32BufferAttribute([-1,-1,0,1,-1,0,-1,1,0,1,1,0],3));pg.setIndex([0,1,2,1,3,2]);const pA=new T.InstancedBufferAttribute(new Float32Array(NP*4),4),pB=new T.InstancedBufferAttribute(new Float32Array(NP*4),4);pg.setAttribute('a',pA);pg.setAttribute('b',pB);
  const humo=new T.Mesh(pg,new T.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{luz:{value:1}},vertexShader:`attribute vec4 a,b;varying vec2 q;varying vec4 c;varying float sd;void main(){q=position.xy;c=b;sd=a.x+a.z;vec4 p=viewMatrix*vec4(a.xyz,1.0);c.a*=smoothstep(1.5,11.0,-p.z);p.xy+=position.xy*a.w;gl_Position=projectionMatrix*p;}`,
    fragmentShader:`varying vec2 q;varying vec4 c;varying float sd;uniform float luz;${RUIDO}void main(){float r=dot(q,q);if(r>1.0)discard;float n=fz(q*1.6+sd*7.0);float al=c.a*(1.0-r)*smoothstep(0.18,0.75,n+0.35*(1.0-r));gl_FragColor=vec4(c.rgb*luz*(0.75+0.3*q.y+0.2*n),al);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`}));humo.frustumCulled=false;humo.renderOrder=20;esc.add(humo);
  const NC=400,chG=new T.BufferGeometry(),chP=new T.BufferAttribute(new Float32Array(NC*6),3);chG.setAttribute('position',chP);const chis=new T.LineSegments(chG,new T.LineBasicMaterial({color:new T.Color(6,2.6,0.7),blending:T.AdditiveBlending,transparent:true,depthWrite:false}));chis.frustumCulled=false;chis.renderOrder=21;esc.add(chis);
  const suelo=(m,k)=>{m.depthTest=false;m.depthWrite=false;m.transparent=false;m.blending=T.CustomBlending;m.blendSrc=T.SrcAlphaFactor;m.blendDst=T.OneMinusSrcAlphaFactor;m.blendSrcAlpha=T.ZeroFactor;m.blendDstAlpha=T.OneFactor;m.userData.k=k;return m;};
  const NS=2600,skP=new T.BufferAttribute(new Float32Array(NS*12),3),skG=new T.BufferGeometry();skG.setAttribute('position',skP);{const i=[];for(let k=0;k<NS;k++)i.push(k*4,k*4+1,k*4+2,k*4+1,k*4+3,k*4+2);skG.setIndex(i);}
  const marcas=new T.Mesh(skG,suelo(new T.MeshBasicMaterial({color:0x040404,opacity:0.42,side:T.DoubleSide})));marcas.frustumCulled=false;marcas.renderOrder=-20;esc.add(marcas);let skN=-1,skU=null;
  const placa=(tex,n,k,op=1,c=0xffffff)=>{const g=new T.PlaneGeometry(1,1);g.rotateX(-Math.PI/2);const q=new T.InstancedMesh(g,suelo(new T.MeshBasicMaterial({map:tex,opacity:op,color:c})),n);q.frustumCulled=false;q.renderOrder=k;q.count=0;q.setColorAt(0,new T.Color(1,1,1));esc.add(q);return q;};
  const contacto=placa(texLienzo(lienzo(128,64,c=>{const im=c.createImageData(128,64);for(let y=0;y<64;y++)for(let x=0;x<128;x++){const u=Math.abs(x/63.5-1),v=Math.abs(y/31.5-1),d=Math.hypot(Math.max(0,u-0.62)/0.38,Math.max(0,v-0.45)/0.55);im.data[(y*128+x)*4+3]=255*Math.pow(Math.max(0,1-d),1.5);}c.putImageData(im,0,0);})),64,-12,0.82);
  const mancha=placa(texLienzo(lienzo(64,64,c=>{const g=c.createRadialGradient(32,32,2,32,32,32);g.addColorStop(0,'rgba(255,255,255,1)');g.addColorStop(0.7,'rgba(255,255,255,.85)');g.addColorStop(1,'rgba(255,255,255,0)');c.fillStyle=g;c.fillRect(0,0,64,64);})),420,-15,0.8);
  // luces de freno y destellos
  const NG=70,gA=new T.InstancedBufferAttribute(new Float32Array(NG*4),4),gB=new T.InstancedBufferAttribute(new Float32Array(NG*4),4),gg=new T.InstancedBufferGeometry();gg.setAttribute('position',pg.attributes.position);gg.setIndex(pg.index);gg.setAttribute('a',gA);gg.setAttribute('b',gB);
  const brillo=new T.Mesh(gg,new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,vertexShader:`attribute vec4 a,b;varying vec2 q;varying vec4 c;void main(){q=position.xy;c=b;vec4 p=viewMatrix*vec4(a.xyz,1.0);p.xy+=position.xy*a.w;p.z+=0.25;gl_Position=projectionMatrix*p;}`,fragmentShader:`varying vec2 q;varying vec4 c;void main(){float r=length(q);if(r>1.0)discard;gl_FragColor=vec4(c.rgb*(smoothstep(0.24,0.12,r)*5.0+pow(1.0-r,3.0)*0.9)*c.a,1.0);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`}));brillo.frustumCulled=false;brillo.renderOrder=22;esc.add(brillo);
  // lluvia alrededor de la cámara
  const NL=1500,llP=new Float32Array(NL*6),llA=new Float32Array(NL*2);{const r=rng(5);for(let i=0;i<NL;i++){const x=r(),y=r(),z=r();llP.set([x,y,z,x,y,z],i*6);llA[i*2+1]=1;}}const llG=new T.BufferGeometry();llG.setAttribute('position',new T.BufferAttribute(llP,3));llG.setAttribute('f',new T.BufferAttribute(llA,1));
  const lluvia=new T.LineSegments(llG,new T.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{t:U.t,w:U.agua,c:{value:new T.Vector3()},v:{value:new T.Vector3()}},vertexShader:'attribute float f;uniform float t;uniform vec3 c,v;varying float a;void main(){vec3 B=vec3(26.0,14.0,26.0),p=position*B;p.y-=t*(11.0+position.x*3.0);p=mod(p-c,B)-B*0.5+c+vec3(0.0,2.0,0.0);p+=f*vec3(-v.x*0.016,0.32,-v.z*0.016);a=1.0-f*0.8;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.0);}',fragmentShader:'uniform float w;varying float a;void main(){gl_FragColor=vec4(0.72,0.78,0.86,a*0.34*w);}'}));lluvia.frustumCulled=false;lluvia.renderOrder=30;lluvia.visible=false;esc.add(lluvia);
  // flecha de cambio de carril y marca de frenada
  const flecha=new T.Mesh(geo([0,0,-1, 0.8,0,0, 0.35,0,0, 0.35,0,0.8, -0.35,0,0.8, -0.35,0,0, -0.8,0,0],[0,6,1, 5,4,2, 4,3,2]),new T.MeshBasicMaterial({color:0x2f8bff,transparent:true,opacity:0.85,side:T.DoubleSide,depthWrite:false}));flecha.renderOrder=6;flecha.visible=false;esc.add(flecha);

  const frena=new T.Mesh(new T.PlaneGeometry(0.42,3.4).rotateX(-Math.PI/2),suelo(new T.MeshBasicMaterial({color:0xffc814,opacity:0.92})));frena.renderOrder=-14;frena.visible=false;esc.add(frena);

  // ---- posproceso (solo en ordenador con gráficos altos): resplandor, desenfoque de velocidad, viñeta y grano ----
  const pan=new T.Mesh(new T.PlaneGeometry(2,2)),ep=new T.Scene();ep.add(pan);pan.frustumCulled=false;const oc=new T.OrthographicCamera(-1,1,1,-1,0,1);let rt=null,b1,b2,b3,b4;
  const sh=(f,u)=>new T.ShaderMaterial({depthTest:false,depthWrite:false,toneMapped:false,uniforms:u,vertexShader:VERT,fragmentShader:'varying vec2 vUv;'+f});
  const mBr=sh('uniform sampler2D t;uniform vec2 p;void main(){vec3 c=vec3(0.0);for(int i=0;i<4;i++)c+=min(texture2D(t,vUv+p*vec2(i<2?-1.0:1.0,mod(float(i),2.0)*2.0-1.0)).rgb,vec3(14.0));c*=0.25;float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(1.0,2.6,l),1.0);}',{t:{value:null},p:{value:new T.Vector2()}});
  const mDe=sh('uniform sampler2D t;uniform vec2 d;void main(){vec3 c=texture2D(t,vUv).rgb*0.227;c+=(texture2D(t,vUv+d*1.385).rgb+texture2D(t,vUv-d*1.385).rgb)*0.316;c+=(texture2D(t,vUv+d*3.231).rgb+texture2D(t,vUv-d*3.231).rgb)*0.0703;gl_FragColor=vec4(c,1.0);}',{t:{value:null},d:{value:new T.Vector2()}});
  const mFi=sh(`uniform sampler2D t,g,h;uniform float ex,ve,ti,as;
vec3 aces(vec3 c){c*=ex/0.6;const mat3 A=mat3(0.59719,0.07600,0.02840,0.35458,0.90834,0.13383,0.04823,0.01566,0.83777),B=mat3(1.60475,-0.10208,-0.00327,-0.53108,1.10813,-0.07276,-0.07367,-0.00605,1.07602);c=A*c;vec3 a=c*(c+0.0245786)-0.000090537,b=c*(0.983729*c+0.4329510)+0.238081;return clamp(B*(a/b),0.0,1.0);}
void main(){vec2 q=vUv-vec2(0.5,0.52);float r=length(q*vec2(min(as,1.6),1.0));vec3 c=texture2D(t,vUv).rgb;float k=ve*smoothstep(0.3,0.95,r)*0.0055;if(k>0.0002){float n=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(0.06711056,0.00583715))));for(int i=1;i<9;i++)c+=texture2D(t,vUv-q*k*(float(i)-n)).rgb;c/=9.0;}
c+=texture2D(g,vUv).rgb*0.16+texture2D(h,vUv).rgb*0.14;c=aces(c);c=mix(vec3(dot(c,vec3(0.2126,0.7152,0.0722))),c,1.1);c=pow(c,vec3(1.0/2.2));c=mix(c,c*c*(3.0-2.0*c),0.22);
c*=1.0-0.34*smoothstep(0.45,1.05,r);c+=(fract(sin(dot(vUv+ti,vec2(12.9898,78.233)))*43758.5453)-0.5)*0.022;gl_FragColor=vec4(c,1.0);}`,{t:{value:null},g:{value:null},h:{value:null},ex:{value:1},ve:{value:0},ti:{value:0},as:{value:1}});
  const pasa=(m,d)=>{pan.material=m;rd.setRenderTarget(d);rd.render(ep,oc);};
  function objetivos(w,h){for(const r of [rt,b1,b2,b3,b4])r&&r.dispose();const o={type:T.HalfFloatType,depthBuffer:false};rt=new T.WebGLRenderTarget(w,h,{type:T.HalfFloatType,samples:4});b1=new T.WebGLRenderTarget(w>>2,h>>2,o);b2=b1.clone();b3=new T.WebGLRenderTarget(w>>4,h>>4,o);b4=b3.clone();}

  async function luzCielo(){const [a,b,fondo]=await Promise.all([textura('tex/cielo-luz.png'),textura('tex/cielo-exp.png'),textura('tex/cielo.webp',{srgb:1})]);fondo.generateMipmaps=false;fondo.minFilter=T.LinearFilter;fondo.wrapS=T.RepeatWrapping;
    const lee=t=>{const i=t.image,c=lienzo(i.width,i.height,g=>g.drawImage(i,0,0));return c.getContext('2d').getImageData(0,0,i.width,i.height).data;},m=lee(a),e=lee(b),W=a.image.width,H=a.image.height;return {m,e,W,H,fondo};}
  // cada circuito gira el cielo para que el sol venga de detrás y de lado en la recta de meta
  let env=null;function ilumina(){const S=G.scn,C=G.center,az=C.ang[0]+Math.PI*0.72,g=((az-SOL_U)/(2*Math.PI)%1+1)%1,{m,e,W,H}=cielo,D=new Float32Array(W*H*4),ds=Math.round(g*W);
    for(let y=0;y<H;y++)for(let x=0;x<W;x++){const o=(y*W+x)*4,q=((H-1-y)*W+(x+ds)%W)*4,k=Math.pow(2,e[o]-128)/255;D[q]=m[o]*k;D[q+1]=m[o+1]*k;D[q+2]=m[o+2]*k;D[q+3]=1;}
    const t=new T.DataTexture(D,W,H,T.RGBAFormat,T.FloatType);t.mapping=T.EquirectangularReflectionMapping;t.magFilter=t.minFilter=T.LinearFilter;t.needsUpdate=true;const pm=new T.PMREMGenerator(rd),r=pm.fromEquirectangular(t);if(env)env.dispose();env=r;esc.environment=r.texture;pm.dispose();t.dispose();
    domo.material.uniforms.g.value=g;dirS.set(Math.cos(az)*Math.cos(SOL_E),Math.sin(SOL_E),Math.sin(az)*Math.cos(SOL_E));}
  const dirS=new T.Vector3(0,1,0);

  // ---- cámaras ----
  const pos=new T.Vector3(),mira=new T.Vector3(),pq=new T.Vector3(),mq=new T.Vector3();let fv=50,camH=0,ini=true,tvI=-1,tvs=[],ult=-1,tCar=0;
  const quieto={x:0,z:0,h:0,v:0,k:0};
  function camara(dt,aire){const me=G.cars[0];if(!me)return;const C=G.center,ph=G.phase,mo=motor.cam,on=me.state==='slot'||me.state==='pit',por=cam.aspect<0.8,off=G.KL.off*M,vk=lim(me.v/G.KL.vmax,0,1);
    const x=me.x*M-Math.cos(me.h)*off,z=me.y*M-Math.sin(me.h)*off,ob=on?(me.state==='pit'?me.h:G.sample(C,me.s+26+me.v*0.14).a):camH;if(ini)camH=ob;camH+=wrapA(ob-camH)*(1-Math.exp(-(mo===3?3.2:5.5)*dt));
    const f=[Math.cos(camH),Math.sin(camH)],kt=G.KL.id==='kart'?0.72:1;let fo=50,corte=false;
    tCar+=dt;if(ph!=='lights'&&ph!=='race')tCar=0;
    if(ph==='lights'&&tCar<2.2&&mo!==2){// presentación: la grúa baja desde la parrilla
      const k=suave(tCar/2.2);pq.set(x-f[0]*mez(-24,7.4*kt,k)-f[1]*mez(8,0,k),mez(8.5,2.75*kt,k),z-f[1]*mez(-24,7.4*kt,k)+f[0]*mez(8,0,k));mq.set(x+f[0]*mez(-8,9,k),0.7,z+f[1]*mez(-8,9,k));fo=mez(46,por?62:52,k);corte=true;}
    else if(ph==='done'||me.done&&ph==='race'){quieto.k+=dt*0.16;const a=camH+Math.PI*0.75+quieto.k;pq.set(x+Math.cos(a)*7.5,1.7,z+Math.sin(a)*7.5);mq.set(x,0.6,z);fo=por?60:42;}
    else if(mo===1){const h=me.h;pq.set(x-Math.cos(h)*(G.KL.id==='gt'?-0.35:0.55)*kt,(G.KL.id==='gt'?1.32:1.12)*ESC*(G.KL.id==='kart'?1.13:1),z-Math.sin(h)*(G.KL.id==='gt'?-0.35:0.55)*kt);if(G.KL.id==='gt'){pq.x+=Math.cos(h)*0.75;pq.z+=Math.sin(h)*0.75;}const a=h+wrapA(camH-h)*0.55;mq.set(pq.x+Math.cos(a)*12,pq.y-1.15,pq.z+Math.sin(a)*12);fo=(por?78:64)+vk*6;corte=true;}
    else if(mo===2){if(!tvs.length)planta();let b=0,bd=1e9;tvs.forEach((t,i)=>{let d=((t.s-me.s)%C.len+C.len)%C.len;if(d>C.len*0.5)d=C.len-d+140;if(i===tvI)d-=110;if(d<bd){bd=d;b=i;}});corte=b!==tvI;tvI=b;const t=tvs[b],d=Math.hypot(t.x-x,t.z-z);pq.set(t.x,t.y,t.z);mq.set(x+f[0]*1.5,0.45,z+f[1]*1.5);fo=lim(2*Math.atan((por?6.5:4.6)/d)*57.3,9,58);if(!corte)fv+=(fo-fv)*(1-Math.exp(-4*dt));}
    else if(mo===3){const h=por?30:25;pq.set(x-f[0]*(por?15:17),h,z-f[1]*(por?15:17));mq.set(x+f[0]*(por?11:9),0,z+f[1]*(por?11:9));fo=por?52:44;}
    else{const d=(por?8.3:7.2)*kt+vk*0.9,h=(por?3.5:2.55)*kt;pq.set(x-f[0]*d,h,z-f[1]*d);mq.set(x+f[0]*(por?11:12),0.35,z+f[1]*(por?11:12));fo=(por?62:50)+vk*9;}
    if(ini||corte||mo!==ult||pos.distanceTo(pq)>60){pos.copy(pq);mira.copy(mq);if(mo!==2||corte||ini)fv=fo;ini=false;ult=mo;}
    else if(mo!==2){const k=1-Math.exp(-(mo===0?22:9)*dt);pos.lerp(pq,k);mira.lerp(mq,k);fv+=(fo-fv)*(1-Math.exp(-3*dt));}else{pos.copy(pq);mira.lerp(mq,1-Math.exp(-14*dt));}
    cam.position.copy(pos);if(mo<2&&vk>0.25&&ph==='race'){const a=(vk-0.25)*0.012*(mo===1?0.5:1),t=U.t.value;cam.position.y+=Math.sin(t*31)*a+Math.sin(t*47)*a*0.6;cam.position.x+=Math.sin(t*37)*a*0.6;}
    if(G.SHK>0.02&&mo<2){cam.position.y+=(Math.random()-0.5)*G.SHK*0.12;}
    cam.lookAt(mira);cam.fov=lim(fv,8,85);cam.updateProjectionMatrix();}
  function planta(){const C=G.center,S=G.scn,P=[],hw=G.TRACK_W/2,pi=G.pitInfo();for(let s=60;s<C.len;s+=260){const j=C.cum.findIndex(v=>v>=s),i=j<0?0:j,sd=S.grav[i]?-S.side[i]:(S.side[i]||1)*-1,o=S.grav[i]?hw+92:hw+38,q=((s-pi.sE)%C.len+C.len)%C.len<pi.L?-pi.side:sd;let e=o,dA=((s-(C.cum[S.st?S.st.ia:0]))%C.len+C.len)%C.len,yy=0;if(S.st&&dA<S.st.L||q!==sd)e=hw+15;else if(!S.grav[i]&&(G.TH.key==='urbano'||G.TH.key==='ovalo'))e=hw+27;else if(!S.grav[i]){e=hw+36;yy=0.5;}P.push({s,x:(C.x[i]+C.nx[i]*q*e)*M,z:(C.y[i]+C.ny[i]*q*e)*M,y:(e<hw+20?3.1:e<hw+30?1.7:2.4+((s*7.3)%3))+yy});}tvs=P;tvI=-1;}

  // ---- mecánicos de boxes (como en la vista 2D: esperan en fila y rodean el coche en la parada) ----
  const mt=new T.Matrix4(),qt=new T.Quaternion(),eY=new T.Vector3(0,1,0),pv=new T.Vector3(),sv=new T.Vector3(1,1,1),cc=new T.Color();
  function mecanicos(){const q=pista.equipo;if(!q)return;const PI=G.pitInfo(),C=G.center,TT=G.CARS;let k=0;const me=G.cars[0],cerca=me?Math.min(...[0,0.5,1].map(t=>{const p=G.sample(C,(PI.sE+PI.L*t)%C.len);return Math.hypot(p.x-me.x,p.y-me.y);}))<1600:true;q.visible=cerca;if(!cerca)return;
    const sp=[[11,-9],[11,9],[-11,-9],[-11,9],[22,0],[-20,11]];
    TT.forEach((t,i)=>{const b=PI.box[i%PI.box.length],e=G.sample(C,(PI.sE+b)%C.len),car=G.cars.find(c=>c.state==='pit'&&c.liv===i&&c.pph<2&&c.pbx-c.pd<200),stop=car&&car.pph===1,co=Math.cos(e.a),si=Math.sin(e.a),of=G.KL.off;
      sp.forEach(([x,y],j)=>{let px,py,ro;if(!car){px=-13.5+j*5.4;py=9;ro=Math.PI;}else if(!stop){px=-of+x*0.9+(j>3?(x>0?7:-7):0);py=y+(y>0?7:y<0?-7:0);ro=y>0?Math.PI:0;}else{px=x*0.85-of;py=y*0.95;ro=y>0?Math.PI:y<0?0:x>0?-Math.PI/2:Math.PI/2;}
        const L=PI.side*PI.PB+py*PI.side,X=e.x+co*px-si*L,Y=e.y+si*px+co*L;pv.set(X*M,0,Y*M);qt.setFromAxisAngle(eY,-e.a+(PI.side>0?ro:Math.PI-ro)+(j*0.7%0.5-0.25)*(car?0:1));sv.set(1,stop&&j<4?0.66:0.98+(j%3)*0.03,1);mt.compose(pv,qt,sv);q.setMatrixAt(k,mt);cc.set(j===5?t.c2:t.col).lerp(new T.Color(0.1,0.1,0.1),0.25);q.setColorAt(k,cc);k++;});});
    q.count=k;q.instanceMatrix.needsUpdate=true;q.instanceColor.needsUpdate=true;}

  function efectos(dt){let n=0;const L=G.smoke;for(const s of L){if(n>=NP)break;const w=s.w,al=lim(s.l,0,1)*(w?0.3:s.d?0.24:0.24),r=s.r*M*(w?2.0:2.1);pA.setXYZW(n,s.x*M,r*0.55+(1-lim(s.l,0,1))*(w?0.5:0.8),s.y*M,r);w?pB.setXYZW(n,0.62,0.66,0.72,al):s.d?pB.setXYZW(n,0.5,0.4,0.25,al):pB.setXYZW(n,0.72,0.72,0.74,al);n++;}pg.instanceCount=n;humo.visible=n>0;pA.needsUpdate=pB.needsUpdate=true;
    n=0;for(const s of G.sparks){if(n>=NC)break;const y=0.05+Math.max(0,Math.sin(lim(s.l*3,0,3.1)))*0.35;chP.setXYZ(n*2,s.x*M,y,s.y*M);chP.setXYZ(n*2+1,(s.x-s.vx*0.035)*M,y*0.7,(s.y-s.vy*0.035)*M);n++;}chG.setDrawRange(0,n*2);chis.visible=n>0;chP.needsUpdate=true;
    const K=G.skids;if(K.length!==skN||K!==skU||K.length&&K[0]!==marcas.userData.p){skN=K.length;skU=K;marcas.userData.p=K[0];const a=Math.max(0,K.length-NS);let q=0;for(let i=a;i<K.length;i++){const s=K[i],dx=s[2]-s[0],dy=s[3]-s[1],l=Math.hypot(dx,dy)||1,ux=-dy/l*0.12,uy=dx/l*0.12;skP.setXYZ(q++,s[0]*M+ux,0,s[1]*M+uy);skP.setXYZ(q++,s[0]*M-ux,0,s[1]*M-uy);skP.setXYZ(q++,s[2]*M+ux,0,s[3]*M+uy);skP.setXYZ(q++,s[2]*M-ux,0,s[3]*M-uy);}skG.setDrawRange(0,(K.length-a)*6);skP.needsUpdate=true;}
    // sombra pegada al suelo bajo cada coche, luces de freno
    let k=0,g=0;const lar=5.4*G.KL.clen/38*ESC,an=lar*(G.KL.id==='kart'?0.7:0.4),off=G.KL.off*M,osc=1-0.35*U.agua.value;for(const c of G.cars){const e=coches.est.get(c);if(!e||k>=64)continue;qt.setFromAxisAngle(eY,-c.h);mt.compose(pv.set(e.x,0,e.z),qt,sv.set(lar*1.12,1,an*1.35));contacto.setMatrixAt(k,mt);contacto.setColorAt(k,cc.setRGB(0,0,0));k++;
      const co=Math.cos(c.h),si=Math.sin(c.h);if(g<NG-4&&e.d<260&&G.KL.tail&&c.state!=='out'){const fr=c.braking&&c.state==='slot',ll=U.agua.value>0.25&&Math.sin(U.t.value*14)>0,gt=G.KL.id==='gt';if(fr||ll||c.state==='pit')for(const z of gt?[-0.62,0.62]:[0]){gA.setXYZW(g,e.x-co*lar*0.495-si*z*ESC,(gt?0.78:0.36)*ESC,e.z-si*lar*0.495+co*z*ESC,fr?0.42:0.34);gB.setXYZW(g,1,0.05,0.02,fr?1:0.75);g++;}}}
    contacto.count=k;contacto.instanceMatrix.needsUpdate=true;
    // coche de seguridad
    const S=G.SC,vs=S.on&&S.vis&&G.phase==='race';if(vs&&!sc){sc=1;safety().then(o=>{sc=o;esc.add(o);});}if(sc&&sc!==1){sc.visible=vs;if(vs){const q=G.sample(G.center,S.s);sc.position.x=(q.x-Math.sin(q.a)*S.lat)*M;sc.position.z=(q.y+Math.cos(q.a)*S.lat)*M;sc.rotation.y=Math.PI-q.a;for(const r of sc.userData.ru)r.rotation.z+=S.v*M*dt/0.33;const bl=Math.floor(U.t.value*5.5)%2;sc.userData.luz.forEach((l,i)=>{l.material.color.setRGB(i===bl?9:0.5,i===bl?4:0.2,0);const z=(i?1:-1)*0.25;if(i===bl){gA.setXYZW(g,sc.position.x-Math.cos(q.a)*0.3-Math.sin(q.a)*z,1.42,sc.position.z-Math.sin(q.a)*0.3+Math.cos(q.a)*z,0.9);gB.setXYZW(g,1,0.5,0.05,1);g++;}});}}
    if(pista.luces){const on=G.phase==='lights'?Math.min(5,Math.floor(G.lightsT/0.68)):0;for(const l of pista.luces){const e=l.userData.i<on;l.material.color.setRGB(e?7:0.03,e?0.35:0.008,e?0.15:0.006);if(e&&g<NG){gA.setXYZW(g,l.position.x,l.position.y,l.position.z,0.7);gB.setXYZW(g,1,0.06,0.03,0.5);g++;}}}
    gg.instanceCount=g;brillo.visible=g>0;gA.needsUpdate=gB.needsUpdate=true;
    // aceite, restos y marca de frenada
    let m=0;const pt=(x,y,sx,sz,r,c)=>{if(m>=420)return;qt.setFromAxisAngle(eY,-r);mt.compose(pv.set(x*M,0,y*M),qt,sv.set(sx*M,1,sz*M));mancha.setMatrixAt(m,mt);mancha.setColorAt(m,cc.set(c));m++;},C=G.center;
    for(const o of G.OIL)for(let d=0;d<=o.len;d+=5){const u=d/o.len,q=G.sample(C,(o.s+d)%C.len),w=(3+15*Math.pow(1-u,1.7))*(1+0.22*Math.sin(d*0.11+o.s)),l=o.lat+Math.sin(d*0.045+o.s)*2.6*u;pt(q.x-Math.sin(q.a)*l,q.y+Math.cos(q.a)*l,w*1.3,w,q.a,'#050506');}
    for(const o of G.DEB){const r=rng((o.s*31)|0);for(let i=0;i<16;i++){const q=G.sample(C,(o.s+r()*34)%C.len),l=o.lat+(r()-0.5)*17,z=1.6+r()*3.4;pt(q.x-Math.sin(q.a)*l,q.y+Math.cos(q.a)*l,z,z*0.6,r()*6,i%4?'#0a0b0c':o.col||'#c33');}}
    if(G.markS!=null&&G.cars[0]){const q=G.sample(C,G.markS),l=G.cars[0].lat;frena.visible=true;frena.position.set((q.x-Math.sin(q.a)*l)*M,0,(q.y+Math.cos(q.a)*l)*M);frena.rotation.y=-q.a;}else frena.visible=false;
    mancha.count=m;mancha.visible=m>0;mancha.instanceMatrix.needsUpdate=true;mancha.instanceColor.needsUpdate=true;
    const me=G.cars[0];flecha.visible=!!(me&&me.want&&me.state==='slot');if(flecha.visible){const w=me.want,co=Math.cos(me.h),si=Math.sin(me.h);flecha.position.set(me.x*M-co*off-si*w*2.1,0.25,me.y*M-si*off+co*w*2.1);flecha.rotation.y=-me.h+(w>0?Math.PI:0);flecha.material.opacity=0.65+0.3*Math.sin(U.t.value*9);}}

  let W=1,H=1,D=1,ex=0.8,prep=null;const calN=()=>gfx?[9,45]:movil?[10,55]:[16,95];
  const motor={cam:0,CAMS,listo:false,roto:false,rd,esc,cam3:cam,
    tamano(w,h,d,g){if(w===W&&h===H&&d===D&&g===gfx)return;W=w;H=h;D=d;const cg=g!==gfx;gfx=g;cam.aspect=w/h;rd.setPixelRatio(d);rd.setSize(w,h,false);motor.post=!movil&&!g;if(motor.post)objetivos(Math.round(w*d),Math.round(h*d));if(cg){const t=g?1024:2048;sol.shadow.mapSize.set(t,t);if(sol.shadow.map){sol.shadow.map.dispose();sol.shadow.map=null;}}},
    // construye el circuito y los coches de la carrera actual
    async prepara(){const k=[G.opt.track,G.opt.rails,G.CARS.length,G.NCARS,G.KL.id].join('|'),kc=G.cars.map(c=>c.name).join();motor.listo=false;
      if(k!==clave||!pista){if(pista){esc.remove(pista.g);pista.g.traverse(o=>{if(o.geometry)o.geometry.dispose();if(o.material)for(const m of [o.material].flat()){for(const k of ['map','normalMap','emissiveMap'])if(m[k]&&m[k].isCanvasTexture)m[k].dispose();m.dispose();}if(o.isInstancedMesh)o.dispose();});pista=null;}
        const [p]=await Promise.all([construye(G,U,!movil&&!G.opt.gfx,v=>avisa(v*0.6)),cargaTex(G.KL.id),cargaModelo(G.KL.id,0)]);pista=p;esc.add(p.g);clave=k;tvs=[];ilumina();}
      avisa(0.75);await coches.prepara(G);avisa(0.9);ini=true;tCar=0;quieto.k=0;motor.fotograma(0,true);await new Promise(r=>setTimeout(r));motor.listo=true;avisa(1);},
    fotograma(dt,prueba){if(!pista||motor.roto||!prueba&&!motor.listo)return false;U.t.value+=dt;const w=G.WX.w;U.agua.value=w;const llu=w>0.03;
      camara(dt);const me=G.cars[0];coches.actualiza(G,dt,cam.position,calN());efectos(dt);mecanicos();for(const f of pista.anim)f(U.t.value);
      sol.intensity=4.3*(1-0.93*w);esc.environmentIntensity=0.95*(1-0.3*w);ex=0.86+0.42*w;rd.toneMappingExposure=ex;esc.fog.color.setRGB(mez(0.47,0.33,w),mez(0.58,0.37,w),mez(0.70,0.42,w));esc.fog.density=mez(0.00033,0.0021,w);domo.material.uniforms.ho.value.copy(esc.fog.color);domo.position.copy(cam.position);humo.material.uniforms.luz.value=1.0-0.45*w;
      lluvia.visible=llu;if(llu){lluvia.material.uniforms.c.value.copy(cam.position);const v=me&&(motor.cam<2)?me.v*M:0;lluvia.material.uniforms.v.value.set(Math.cos(camH)*v,0,Math.sin(camH)*v);}
      // la sombra sigue a lo que se ve, ajustada a la rejilla para que no tiemble
      const R=motor.cam===3?46:motor.cam===2?34:gfx?30:38,tx=sol.shadow.mapSize.x,c=sol.shadow.camera;let fx,fz;if(motor.cam===2&&me){fx=me.x*M;fz=me.y*M;}else{const d=motor.cam===3?17:R*0.72;fx=cam.position.x+Math.cos(camH)*d;fz=cam.position.z+Math.sin(camH)*d;}
      if(c.right!==R){c.left=-R;c.right=R;c.top=R;c.bottom=-R;c.near=1;c.far=220;c.updateProjectionMatrix();}const paso=2*R/tx;ej.set(-dirS.z,0,dirS.x).normalize();const ey=pv.crossVectors(dirS,ej);let a=fx*ej.x+fz*ej.z,b=fx*ey.x+fz*ey.z;const da=Math.round(a/paso)*paso-a,db=Math.round(b/paso)*paso-b;sol.target.position.set(fx+ej.x*da+ey.x*db,ey.y*db,fz+ej.z*da+ey.z*db);sol.position.copy(sol.target.position).addScaledVector(dirS,120);
      rd.info.reset();
      if(motor.post){const tm=rd.toneMapping;rd.toneMapping=T.NoToneMapping;rd.setRenderTarget(rt);rd.render(esc,cam);const px=1/rt.width,py=1/rt.height;mBr.uniforms.t.value=rt.texture;mBr.uniforms.p.value.set(px,py);pasa(mBr,b1);const bl=(a,b)=>{mDe.uniforms.t.value=a.texture;mDe.uniforms.d.value.set(1/a.width,0);pasa(mDe,b);mDe.uniforms.t.value=b.texture;mDe.uniforms.d.value.set(0,1/a.height);pasa(mDe,a);};bl(b1,b2);mDe.uniforms.t.value=b1.texture;mDe.uniforms.d.value.set(1/b1.width,0);pasa(mDe,b3);bl(b3,b4);bl(b3,b4);
        const u=mFi.uniforms;u.t.value=rt.texture;u.g.value=b1.texture;u.h.value=b3.texture;u.ex.value=ex;u.ti.value=U.t.value%7;u.as.value=cam.aspect;u.ve.value=me&&motor.cam===0&&G.phase==='race'?lim(me.v/G.KL.vmax,0,1):0;pasa(mFi,null);rd.toneMapping=tm;}
      else{rd.setRenderTarget(null);rd.render(esc,cam);}
      return true;}};
  const ej=new T.Vector3();return motor;}
