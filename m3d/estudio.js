// Estudio de los menús: plató oscuro con pantalla LED, tubos de luz, suelo de espejo y el coche elegido sobre una plataforma.
// Solo dibuja; index.html le dice qué coche enseñar, qué poner en la pantalla y en qué hueco de la página encuadrarlo.
import {T,lim,mez,RUIDO,RU,lienzoGL} from './util.js';
import {RUE,cargaModelo,cargaTex,matCarroceria,matRueda,capas} from './coches.js';

const VERT='varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.0,1.0);}';
// encuadres: giro de la cámara, altura del ojo, cuánto se acerca, hacia dónde mira (0 centro, + zaga) y giro del coche
const TOMAS={inicio:[-0.5,0.15,0.9,0.02,0],carrera:[-0.55,0.2,0.92,0,0.35],coche:[-0.4,0.24,0.9,0,-0.55],piloto:[-0.3,0.2,0.8,0.05,0.75],casco:[0.3,0.36,0.78,0.02,0.9],equipo:[0.45,0.2,0.92,0,2.35],mundo:[-0.6,0.13,1.1,0,0.1],ajustes:[0.5,0.26,1,0,1.9],gala:[-0.12,0.12,0.95,0,0.6]};

// un coche suelto con su decoración y su dorsal (menús y escenas de llegada)
export async function monta(q){const [tx,N,deco]=await Promise.all([cargaTex(q.id),cargaModelo(q.id,0),capas({cars:[{liv:q.liv,num:String(q.num||1)}],CARS:[],KL:{id:q.id},numStyle:()=>q.ns,frente:1},1024,512)]);
    const g=new T.Group(),k=5.4*q.clen/38/1.9*(q.id==='kart'?0.86:1),eq=(c)=>{const a=new T.Color(c);return new T.InstancedBufferAttribute(new Float32Array([a.r,a.g,a.b,0]),4);},B=N.carroceria,un=new T.Matrix4();
    const crea=(o,m,c)=>{const ge=o.g.clone();ge.setAttribute('aEq',eq(c));const i=new T.InstancedMesh(ge,m,1);i.setMatrixAt(0,un);i.position.copy(o.p);i.scale.setScalar(o.s);i.castShadow=i.receiveShadow=true;i.frustumCulled=false;g.add(i);return i;};
    const mc=matCarroceria(tx,deco,true,false);mc.envMapIntensity=1.25;mc.userData.mod=new T.Matrix4().compose(B.p,new T.Quaternion(),new T.Vector3(B.s,B.s,B.s));crea(B,mc,q.col);
    const ban=q.id!=='gt'&&q.id!=='kart';RUE.forEach((r,w)=>{const m=matRueda(tx,false,ban);m.userData.rad=N[r].rad/N[r].s;const o=crea(N[r],m,'#ffd400');o.rotation.order='YXZ';if(w<2)o.rotation.y=0.16;});
    g.scale.setScalar(k);g.position.y=-N.y0*k;g.userData={deco,L:5.4*q.clen/38};return g;}
export const limpia=g=>{g.traverse(o=>{if(o.isMesh){o.geometry.dispose();o.material.dispose();o.dispose();}});g.userData.deco.dispose();};

export function crear(rd){
  const esc=new T.Scene(),cam=new T.PerspectiveCamera(26,1,0.1,80),cam2=new T.PerspectiveCamera(),t0={value:0};esc.background=new T.Color(0x05060a);
  const tono=new T.Color('#e10600'),tonoF=new T.Color('#e10600'),uT={value:tono};
  const add=(g,m,x=0,y=0,z=0)=>{const o=new T.Mesh(g,m);o.position.set(x,y,z);esc.add(o);return o;};

  // ---- luz de estudio que se refleja en la pintura ----
  let env=null;const escE=new T.Scene();{const caja=new T.Mesh(new T.BoxGeometry(24,9,24),new T.MeshBasicMaterial({color:0x0a0c11,side:T.BackSide}));caja.position.y=4;escE.add(caja);}
  const tE=[];const foco=(w,h,x,y,z,k,eq)=>{const m=new T.MeshBasicMaterial({side:T.DoubleSide});m.color.setScalar(k);const o=new T.Mesh(new T.PlaneGeometry(w,h),m);o.position.set(x,y,z);o.lookAt(0,0.4,0);escE.add(o);if(eq)tE.push([m,k]);};
  for(const z of [-3.4,-1.15,1.15,3.4])foco(15,0.34,0,6.2,z,15);
  foco(5,3,-10,3.2,5,2.6);foco(7,2.2,3,2.2,11,1.5);foco(9,3.4,0,2.8,-11,2.4,1);foco(2.4,5,11,2.6,-3,3,1);
  function ambiente(){for(const [m,k] of tE){m.color.copy(tonoF).multiplyScalar(k);m.color.r+=0.12*k;m.color.g+=0.12*k;m.color.b+=0.14*k;}const pm=new T.PMREMGenerator(rd),r=pm.fromScene(escE,0.012);if(env)env.dispose();env=r;esc.environment=r.texture;pm.dispose();}
  esc.environmentIntensity=0.85;
  const luz=(c,i,x,y,z,a,som)=>{const l=new T.SpotLight(c,i,30,a,0.7,1.6);l.position.set(x,y,z);l.target.position.set(0,0.3,0);esc.add(l,l.target);if(som){l.castShadow=true;l.shadow.mapSize.set(1024,1024);l.shadow.bias=-0.0006;l.shadow.normalBias=0.02;l.shadow.camera.near=3;l.shadow.camera.far=14;}return l;};
  luz(0xfff6ea,150,-2.5,7.2,5.5,0.5,1);const ri1=luz(0xffffff,70,-7,3.2,-5.5,0.45),ri2=luz(0xffffff,55,7.5,2.6,-5,0.45);

  // ---- pantalla LED del fondo ----
  const nada=document.createElement('canvas');nada.width=nada.height=4;const tP=[new T.CanvasTexture(nada),new T.CanvasTexture(nada)];tP.forEach(t=>{t.colorSpace=T.SRGBColorSpace;t.anisotropy=8;});
  const led=new T.ShaderMaterial({uniforms:{uRu:RU,a:{value:tP[0]},b:{value:tP[1]},m:{value:1},li:{value:0.3},t:t0,c:uT},vertexShader:'varying vec2 u;void main(){u=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}',
    fragmentShader:`varying vec2 u;uniform sampler2D a,b;uniform float m,t,li;uniform vec3 c;${RUIDO}
void main(){vec2 px=vec2(512.0,144.0),g=fract(u*px),q=(floor(u*px)+0.5)/px;float fila=floor(u.y*24.0),ro=step(hz(vec2(fila,floor(t*22.0))),(1.0-m)*0.5)*(1.0-m)*0.12;q.x+=ro;
float cor=smoothstep(-0.05,0.05,m*1.25-0.1-(u.x+(u.y-0.5)*0.22));vec3 im=mix(texture2D(a,q).rgb,texture2D(b,q).rgb,cor);im+=c*0.9*exp(-pow((m*1.25-0.1-(u.x+(u.y-0.5)*0.22))*26.0,2.0))*step(m,0.999);
float d=u.x*3.55+(u.y-0.5)*0.55-t*0.16,ch=smoothstep(0.93,0.99,fract(d*1.4))*0.10+smoothstep(0.0,0.5,fract(d*0.35))*smoothstep(1.0,0.5,fract(d*0.35))*0.06;im+=c*ch;
vec2 dw=fwidth(u*px);float cerca=1.0-smoothstep(0.25,0.7,max(dw.x,dw.y)),pt=smoothstep(0.62,0.3,length(g-0.5))*1.7;im*=mix(1.0,pt,cerca*0.75);
vec2 mo=abs(fract(u*vec2(8.0,2.0))-0.5);im*=1.0-0.5*smoothstep(0.4965,0.4985,max(mo.x,mo.y*1.0));
im*=0.96+0.04*sin(t*3.0+u.y*40.0);gl_FragColor=vec4(im*li,1.0);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`});
  const AW=17,AH=4.4,ZW=-6.8;{const g=new T.PlaneGeometry(AW,AH,40,1),p=g.attributes.position;for(let i=0;i<p.count;i++){const x=p.getX(i);p.setZ(i,Math.pow(Math.abs(x)/(AW/2),2)*2.4);}add(g,led,0,AH/2+0.2,ZW);}

  // ---- paredes y techo: paneles oscuros con costuras de luz ----
  const muro=new T.MeshStandardMaterial({color:0x12151c,roughness:0.55,metalness:0.4});
  const marco=new T.MeshStandardMaterial({color:0x0d1016,roughness:0.85,metalness:0.2});
  const tubo=new T.MeshBasicMaterial({color:new T.Color(0.13,0.14,0.165)}),tuboC=new T.ShaderMaterial({uniforms:{c:uT},vertexShader:'void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}',fragmentShader:'uniform vec3 c;void main(){gl_FragColor=vec4(c*0.9+0.04,1.0);\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n}'});
  add(new T.BoxGeometry(40,0.2,40),new T.MeshStandardMaterial({color:0x07080c,roughness:0.9}),0,6.6,0);
  for(const s of [-1,1]){for(let i=0;i<3;i++){const w=add(new T.BoxGeometry(0.35,6.6,2.3),muro,s*(9.6+i*0.28),3.3,-3.9+i*2.45);w.rotation.y=s*0.24;const l=add(new T.BoxGeometry(0.05,5.4,0.05),i%2?tubo:tuboC,s*(9.36+i*0.28),3.1,-2.7+i*2.45);l.rotation.x=0.16;}
    const v=add(new T.BoxGeometry(0.4,5.6,0.5),marco,s*(AW/2+0.15),2.8,ZW+2.35);v.rotation.y=s*-0.5;const l=add(new T.BoxGeometry(0.07,5.2,0.07),tubo,s*(AW/2-0.12),2.8,ZW+2.65);}
  // tubos del techo en punta de flecha, como una parrilla
  for(let i=0;i<5;i++)for(const s of [-1,1]){const z=-4.4+i*2.1,l=add(new T.BoxGeometry(4.6,0.05,0.1),i===2?tuboC:tubo,s*2.2,5.9,z);l.rotation.y=s*0.3;const b=add(new T.BoxGeometry(4.8,0.16,0.26),marco,s*2.2,6.02,z);b.rotation.y=s*0.3;}
  // conos de luz
  const mC=new T.ShaderMaterial({transparent:true,depthWrite:false,side:T.DoubleSide,blending:T.AdditiveBlending,uniforms:{c:uT,t:t0},vertexShader:'varying vec3 n,v;varying float y;void main(){y=uv.y;n=normalize(normalMatrix*normal);vec4 p=modelViewMatrix*vec4(position,1.0);v=normalize(-p.xyz);gl_Position=projectionMatrix*p;}',
    fragmentShader:'varying vec3 n,v;varying float y;uniform vec3 c;void main(){float f=pow(abs(dot(normalize(n),v)),2.2);gl_FragColor=vec4((c*0.55+vec3(0.35,0.38,0.45))*f*y*y*0.05,1.0);\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n}'});
  const conos=[];for(const [x,z,r] of [[-5.6,-4.6,0.22],[5.6,-4.6,-0.22],[-2.4,-5.0,0.09],[2.4,-5.0,-0.09]]){const g=new T.ConeGeometry(1.25,6,28,1,true);g.translate(0,-3,0);const o=add(g,mC,x,6,z);o.rotation.z=r;o.userData.r=r;conos.push(o);}

  // ---- suelo de resina con reflejo ----
  const rR=new T.WebGLRenderTarget(4,4,{type:T.HalfFloatType}),rS=new T.WebGLRenderTarget(256,256),rS2=rS.clone(),mR=new T.Matrix4();
  const suelo=new T.ShaderMaterial({uniforms:{uRu:RU,r:{value:rR.texture},s:{value:rS2.texture},mr:{value:mR},gi:{value:0},c:uT,t:t0,R:{value:3.3},on:{value:0},px:{value:new T.Vector2(1,1)}},vertexShader:'varying vec3 w;varying vec4 p;uniform mat4 mr;void main(){vec4 q=modelMatrix*vec4(position,1.0);w=q.xyz;p=mr*q;gl_Position=projectionMatrix*viewMatrix*q;}',
    fragmentShader:`varying vec3 w;varying vec4 p;uniform sampler2D r,s;uniform vec3 c;uniform float gi,t,R,on;uniform vec2 px;${RUIDO}
void main(){vec3 v=normalize(cameraPosition-w);float d=length(w.xz),n=fz(w.xz*1.7),disco=1.0-smoothstep(R-0.015,R+0.015,d);
float fr=mix(0.13,0.95,pow(1.0-max(v.y,0.0),4.0)),ra=mix(5.0,2.2,disco)*(0.7+0.6*n);vec2 q=p.xy/p.w;q+=(vec2(vz(w.xz*2.1),vz(w.xz*2.1+9.0))-0.5)*0.004*(1.0-disco);
float an=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(0.06711056,0.00583715))))*6.283;vec3 e=vec3(0.0);for(int i=0;i<14;i++){float k=(float(i)+0.5)/14.0,a=an+float(i)*2.4;e+=min(texture2D(r,q+vec2(cos(a),sin(a)*1.7)*sqrt(k)*ra*px).rgb,vec3(6.0));}e/=14.0;
vec3 b=mix(vec3(0.010,0.012,0.017),vec3(0.017,0.019,0.026),n);
vec2 g=abs(fract(w.xz/2.4+0.5)-0.5)*2.4;float jl=(1.0-smoothstep(0.006,0.02,min(g.x,g.y)))*(1.0-disco);b*=1.0-0.7*jl;
float cs=cos(gi),sn=sin(gi);vec2 l=vec2(cs*w.x-sn*w.z,sn*w.x+cs*w.z);float so=texture2D(s,l/7.6*vec2(1.0,-1.0)+0.5).r*on;
b+=vec3(0.05,0.053,0.06)*exp(-d*d*0.09);vec3 o=b+e*fr*mix(0.72,1.0,disco)*(1.0-0.65*jl);o*=1.0-0.93*so;
// plataforma: anillo de luz y marcas que giran con ella
float an2=atan(l.y,l.x),ani=exp(-pow((d-R-0.05)/0.028,2.0));o+=(c*1.5+0.08)*ani;o+=c*0.12*exp(-pow((d-R-0.05)/0.42,2.0))*(0.6+0.4*n);
float mk=step(0.86,fract(an2*60.0/6.28318+0.5))*smoothstep(R-0.2,R-0.19,d)*(1.0-smoothstep(R-0.1,R-0.09,d));o+=vec3(0.28)*mk;
// flechas de luz en el suelo, hacia la cámara
float fx=abs(w.x),ff=fract((w.z+fx*0.55)*0.5-t*0.22),fl=smoothstep(0.8,0.84,ff)*(1.0-smoothstep(0.92,0.96,ff))*(1.0-smoothstep(0.6,0.75,fx))*smoothstep(R+0.4,R+1.0,w.z)*(1.0-smoothstep(8.0,11.0,w.z));o+=c*fl*0.12;
o*=1.0-smoothstep(9.0,18.0,d)*0.85;gl_FragColor=vec4(o,1.0);
#include <tonemapping_fragment>
#include <colorspace_fragment>
}`});
  const piso=add(new T.PlaneGeometry(44,44).rotateX(-Math.PI/2),suelo);

  // polvo en suspensión
  const NP=90,gp=new T.BufferGeometry(),aP=new Float32Array(NP*3);for(let i=0;i<NP*3;i++)aP[i]=Math.random();gp.setAttribute('position',new T.BufferAttribute(aP,3));const polvo=new T.Points(gp,new T.ShaderMaterial({transparent:true,depthWrite:false,blending:T.AdditiveBlending,uniforms:{t:t0,c:uT,k:{value:1}},vertexShader:'uniform float t,k;varying float a;void main(){vec3 p=fract(position+vec3(0.007,0.012,0.004)*t*(0.5+position.x))*vec3(12.0,4.5,9.0)-vec3(6.0,0.0,4.5);a=0.35+0.65*abs(sin(t*0.6+position.x*40.0));vec4 q=modelViewMatrix*vec4(p,1.0);gl_PointSize=k*(6.0+18.0*position.y)/-q.z;gl_Position=projectionMatrix*q;}',fragmentShader:'uniform vec3 c;varying float a;void main(){float r=length(gl_PointCoord-0.5)*2.0;if(r>1.0)discard;gl_FragColor=vec4((c*0.4+0.5)*pow(1.0-r,2.0)*a*0.12,1.0);\n#include <colorspace_fragment>\n}'}));polvo.frustumCulled=false;esc.add(polvo);

  // ---- coche ----
  const mesa=new T.Group();esc.add(mesa);let coche=null,pedido=0,Lc=5.4,actual='';
  // sombra de contacto: el coche visto desde abajo, en negro y desenfocado
  const oS=new T.OrthographicCamera(-3.8,3.8,3.8,-3.8,0,1.1);oS.position.y=-0.02;oS.up.set(0,0,-1);oS.lookAt(0,1,0);
  const mS=new T.ShaderMaterial({side:T.DoubleSide,vertexShader:'varying float y;void main(){vec4 p=modelMatrix*vec4(position,1.0);y=p.y;gl_Position=projectionMatrix*viewMatrix*p;}',fragmentShader:'varying float y;void main(){gl_FragColor=vec4(vec3(1.0-smoothstep(0.0,0.75,y)*0.75),1.0);}'});
  const pan=new T.Mesh(new T.PlaneGeometry(2,2)),ep=new T.Scene(),oc=new T.OrthographicCamera(-1,1,1,-1,0,1);pan.frustumCulled=false;ep.add(pan);
  const sh=(f,u)=>new T.ShaderMaterial({depthTest:false,depthWrite:false,toneMapped:false,uniforms:u,vertexShader:VERT,fragmentShader:'varying vec2 vUv;'+f}),pasa=(m,d)=>{pan.material=m;rd.setRenderTarget(d);rd.render(ep,oc);};
  const mDe=sh('uniform sampler2D t;uniform vec2 d;void main(){vec3 c=texture2D(t,vUv).rgb*0.227;c+=(texture2D(t,vUv+d*1.385).rgb+texture2D(t,vUv-d*1.385).rgb)*0.316;c+=(texture2D(t,vUv+d*3.231).rgb+texture2D(t,vUv-d*3.231).rgb)*0.0703;gl_FragColor=vec4(c,1.0);}',{t:{value:null},d:{value:new T.Vector2()}});
  const borra=(a,b,k)=>{mDe.uniforms.t.value=a.texture;mDe.uniforms.d.value.set(k/a.width,0);pasa(mDe,b);mDe.uniforms.t.value=b.texture;mDe.uniforms.d.value.set(0,k/a.height);pasa(mDe,a);};
  function sombra(){const f=esc.background,e=esc.overrideMaterial,vis=new Map(),y=mesa.rotation.y;for(const o of esc.children){vis.set(o,o.visible);if(o!==mesa&&!o.isLight)o.visible=false;}mesa.rotation.y=0;esc.background=null;esc.overrideMaterial=mS;const cc=new T.Color();rd.getClearColor(cc);const ca=rd.getClearAlpha(),au=rd.shadowMap.autoUpdate;rd.shadowMap.autoUpdate=false;rd.setClearColor(0,1);rd.setRenderTarget(rS);rd.clear();rd.render(esc,oS);
    borra(rS,rS2,1.2);borra(rS,rS2,1.6);borra(rS,rS2,2);mDe.uniforms.t.value=rS.texture;mDe.uniforms.d.value.set(0,0);pasa(mDe,rS2);rd.setRenderTarget(null);rd.setClearColor(cc,ca);rd.shadowMap.autoUpdate=au;esc.overrideMaterial=e;esc.background=f;mesa.rotation.y=y;for(const [o,v] of vis)o.visible=v;suelo.uniforms.on.value=1;}

  // ---- imagen final ----
  let rt=null,b1,b2,b3,b4;
  const mBr=sh('uniform sampler2D t;uniform vec2 p;void main(){vec3 c=vec3(0.0);for(int i=0;i<4;i++)c+=min(texture2D(t,vUv+p*vec2(i<2?-1.0:1.0,mod(float(i),2.0)*2.0-1.0)).rgb,vec3(5.0));c*=0.25;float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(0.85,2.2,l),1.0);}',{t:{value:null},p:{value:new T.Vector2()}});
  const mFi=sh(`uniform sampler2D t,g,h;uniform float ti,ve,os;uniform vec4 fo;uniform vec3 c;
vec3 aces(vec3 c){c/=0.6;const mat3 A=mat3(0.59719,0.07600,0.02840,0.35458,0.90834,0.13383,0.04823,0.01566,0.83777),B=mat3(1.60475,-0.10208,-0.00327,-0.53108,1.10813,-0.07276,-0.07367,-0.00605,1.07602);c=A*c;vec3 a=c*(c+0.0245786)-0.000090537,b=c*(0.983729*c+0.4329510)+0.238081;return clamp(B*(a/b),0.0,1.0);}
void main(){vec3 o=texture2D(t,vUv).rgb+texture2D(g,vUv).rgb*0.22+texture2D(h,vUv).rgb*0.34;o=aces(o);o=pow(o,vec3(1.0/2.2));o=mix(o,o*o*(3.0-2.0*o),0.25);
vec2 q=(vUv-fo.xy)/fo.zw;o*=mix(1.0,1.0-0.5*smoothstep(0.5,1.5,length(q)),1.0);o=mix(o,o*0.22+vec3(0.012,0.014,0.02),os);
o+=(fract(sin(dot(vUv+ti,vec2(12.9898,78.233)))*43758.5453)-0.5)*0.02;gl_FragColor=vec4(o,1.0);}`,{t:{value:null},g:{value:null},h:{value:null},ti:{value:0},ve:{value:0},os:{value:0},fo:{value:new T.Vector4(0.5,0.5,0.6,0.6)},c:uT});

  let W=1,H=1,D=1,post=true,gfx=-1;const F={x:0.5,y:0.5,w:1,h:1},Fo={x:0.5,y:0.5,w:1,h:1,os:0},C={az:-0.62,el:0.17,k:1,m:0,os:0},Z=TOMAS;let obj=Z.inicio,osO=0,tP0=1,giro=0,giO=0,mano=0,vg=0,libre=0,prim=true,entra=0;
  const est={rd,esc,listo:false,roto:false,ms:0,
    tamano(w,h,d,g){if(w===W&&h===H&&d===D&&g===gfx&&rd.uso===est)return;rd.uso=est;W=w;H=h;D=d;gfx=g;post=!g;rd.setPixelRatio(d);rd.setSize(w,h,false);cam.aspect=w/h;const a=Math.round(w*d),b=Math.round(h*d);rR.setSize(Math.max(2,a>>1),Math.max(2,b>>1));suelo.uniforms.px.value.set(2/a,2/b);polvo.material.uniforms.k.value=d;
      for(const r of [rt,b1,b2,b3,b4])r&&r.dispose();rt=null;if(post){const o={type:T.HalfFloatType,depthBuffer:false};rt=new T.WebGLRenderTarget(a,b,{type:T.HalfFloatType,samples:4});b1=new T.WebGLRenderTarget(Math.max(2,a>>2),Math.max(2,b>>2),o);b2=b1.clone();b3=new T.WebGLRenderTarget(Math.max(2,a>>4),Math.max(2,b>>4),o);b4=b3.clone();}},
    // hueco de la página (0–1) donde debe verse el coche; os: cuánto se apaga el plató cuando no hay sitio para él
    hueco(x,y,w,h,os){Fo.x=x;Fo.y=y;Fo.w=w;Fo.h=h;osO=os;if(prim){Object.assign(F,Fo);C.os=os;}},
    toma(n){const q=Z[n]||Z.carrera;if(q!==obj){obj=q;libre=0;mano=0;giro-=Math.round((giro-q[4])/6.28318)*6.28318;}if(prim){C.az=q[0];C.el=q[1];C.k=q[2]*1.25;C.m=q[3];giro=q[4]-0.8;prim=false;}},
    async muestra(q){const k=[q.id,q.liv,q.num,q.col,q.ns.a,q.ns.b].join();if(k===actual)return;actual=k;const n=++pedido,g=await monta(q);if(n!==pedido){limpia(g);return;}
      if(coche){mesa.remove(coche);limpia(coche);}coche=g;mesa.add(g);Lc=g.userData.L;entra=1;tonoF.set(q.tono||q.col);{const h={h:0,s:0,l:0};tonoF.getHSL(h);tonoF.setHSL(h.h,Math.min(1,h.s*1.1),lim(h.l,0.34,0.55));}ambiente();mesa.updateMatrixWorld(true);sombra();est.listo=true;},
    pared(cv){const v=led.uniforms,i=v.b.value;v.b.value=v.a.value;v.a.value=i;const t=v.b.value;/* a: lo que había */{const x=v.a.value;v.a.value=t;v.b.value=x;}
      const nu=new T.CanvasTexture(cv);nu.colorSpace=T.SRGBColorSpace;nu.anisotropy=8;v.a.value.dispose();v.a.value=v.b.value;v.b.value=nu;v.m.value=0;},
    arrastra(dx,dy){mano=6;vg=dx*0.0065;giro+=vg;libre=lim(libre+dy*0.0022,-0.1,0.5);},
    fotograma(dt){if(!est.listo||est.roto)return false;t0.value+=dt;const s=1-Math.exp(-3.4*dt),t=t0.value;tono.lerp(tonoF,s);ri1.color.copy(tono).lerp(new T.Color(1,1,1),0.25);ri2.color.copy(ri1.color);led.uniforms.m.value=Math.min(1,led.uniforms.m.value+dt*1.5);led.uniforms.li.value+=((obj===Z.gala?1.1:obj===Z.inicio?0.5:0.3)-led.uniforms.li.value)*s;
      for(const k of ['x','y','w','h'])F[k]+=(Fo[k]-F[k])*s*1.3;C.os+=(osO-C.os)*s*1.6;C.az+=(obj[0]-C.az)*s;C.el+=(obj[1]+libre-C.el)*s;C.k+=(obj[2]-C.k)*s;C.m+=(obj[3]-C.m)*s;entra=Math.max(0,entra-dt*1.3);
      vg*=Math.exp(-3*dt);if(mano>0){mano-=dt;giro+=vg*dt*8;if(mano<=0){giro-=Math.round((giro-obj[4])/6.28318)*6.28318;libre*=0.5;}}else giro+=(obj[4]+Math.sin(t*0.1)*0.2-giro)*(1-Math.exp(-1.5*dt));mesa.rotation.y=giro;suelo.uniforms.gi.value=giro;conos.forEach((o,i)=>{o.rotation.z=o.userData.r+Math.sin(t*0.12+i*1.7)*0.03;});
      cam.fov=W/H<0.8?36:26;const el=C.el,az=C.az+Math.sin(t*0.07)*0.04,th=Math.tan(cam.fov*Math.PI/360),Lq=Math.max(Lc,4.4),an=Lq*1.42,di=Math.max(an/(2*th*cam.aspect*Math.max(0.12,F.w)),Lq*0.62/(2*th*Math.max(0.1,F.h)))*C.k*(1+0.12*entra*entra)+Lq*0.35;
      const y0=0.42,mx=C.m*Lc;cam.position.set(Math.sin(az)*Math.cos(el)*di,Math.max(0.35,y0+Math.sin(el)*di),Math.cos(az)*Math.cos(el)*di);const lz=Math.min(1,15/Math.hypot(cam.position.x,cam.position.z));
      if(lz<1){cam.position.x*=lz;cam.position.z*=lz;cam.position.y=Math.max(0.35,y0+(cam.position.y-y0)*lz);cam.zoom=lz;}else cam.zoom=1;cam.lookAt(mx,y0,0);cam.setViewOffset(W,H,(0.5-F.x)*W,(0.5-F.y)*H,W,H);cam.updateMatrixWorld();
      // reflejo del suelo: la escena vista desde debajo
      const p=cam.position;cam2.position.set(p.x,-p.y,p.z);cam2.up.set(0,-1,0);cam2.lookAt(mx,-y0,0);cam2.projectionMatrix.copy(cam.projectionMatrix);cam2.projectionMatrixInverse.copy(cam.projectionMatrixInverse);cam2.updateMatrixWorld();mR.set(0.5,0,0,0.5,0,0.5,0,0.5,0,0,0.5,0.5,0,0,0,1).multiply(cam2.projectionMatrix).multiply(cam2.matrixWorldInverse);
      const tm=rd.toneMapping;rd.toneMapping=T.NoToneMapping;rd.info.reset();piso.visible=polvo.visible=false;rd.setRenderTarget(rR);rd.render(esc,cam2);piso.visible=polvo.visible=true;const au=rd.shadowMap.autoUpdate;rd.shadowMap.autoUpdate=false;
      if(post){rd.setRenderTarget(rt);rd.render(esc,cam);mBr.uniforms.t.value=rt.texture;mBr.uniforms.p.value.set(1/rt.width,1/rt.height);pasa(mBr,b1);borra(b1,b2,1);mDe.uniforms.t.value=b1.texture;mDe.uniforms.d.value.set(1/b1.width,0);pasa(mDe,b3);borra(b3,b4,1);borra(b3,b4,1.4);
        const u=mFi.uniforms;u.t.value=rt.texture;u.g.value=b1.texture;u.h.value=b3.texture;u.ti.value=t%7;u.os.value=C.os;u.fo.value.set(F.x,1-F.y,Math.max(0.35,F.w*0.62),Math.max(0.35,F.h*0.75));pasa(mFi,null);rd.toneMapping=tm;}
      else{rd.toneMapping=tm;rd.toneMappingExposure=1;rd.setRenderTarget(null);rd.render(esc,cam);}
      rd.shadowMap.autoUpdate=au;return true;}};
  rd.domElement.addEventListener('webglcontextlost',e=>{e.preventDefault();est.roto=true;});
  return est;}
export {lienzoGL};
