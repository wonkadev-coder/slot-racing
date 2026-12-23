// Suelo por baldosas. Hierba, asfalto, pianos, líneas y sus sombras no cambian durante la carrera: cada trozo se pinta una sola vez,
// con toda la calidad, y en cada fotograma solo se copia. Encima se oscurece lo que tapan los coches con una máscara sencilla.
import {T,M} from './util.js';
const Q=512,BO=6,TA=Q-BO*2,TOPE=84;            // lado de la baldosa en puntos, borde de seguridad y cuántas se guardan
export const CS=1,CV=2;                         // capas de cámara: el suelo de verdad y el plano que apunta dónde ya hay sombra

export function baldosas({rd,esc,sol,dir,dinam,rehace}){
  const camT=new T.OrthographicCamera(-1,1,1,-1,1,60);camT.layers.set(CS);camT.layers.enable(CV);camT.up.set(0,0,-1);
  const sm=new T.ShadowMaterial({opacity:1,depthTest:false,depthWrite:false,transparent:false,blending:T.CustomBlending,blendSrc:T.ZeroFactor,blendDst:T.OneFactor,blendSrcAlpha:T.OneFactor,blendDstAlpha:T.ZeroFactor});
  const plano=new T.Mesh(new T.PlaneGeometry(1,1).rotateX(-Math.PI/2),sm);plano.receiveShadow=true;plano.renderOrder=-25;plano.frustumCulled=false;plano.layers.set(CV);esc.add(plano);sol.layers.enable(CS);sol.layers.enable(CV);
  const rtT=new T.WebGLRenderTarget(Q,Q,{samples:4});rd.initRenderTarget(rtT);rtT.isXRRenderTarget=true;rtT.texture.colorSpace=T.SRGBColorSpace;
  const pan=new T.Mesh(new T.PlaneGeometry(2,2),new T.ShaderMaterial({depthTest:false,depthWrite:false,toneMapped:false,uniforms:{t:{value:rtT.texture}},vertexShader:'varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.0,1.0);}',fragmentShader:'varying vec2 v;uniform sampler2D t;void main(){gl_FragColor=texture2D(t,v);}'})),ep=new T.Scene(),oc=new T.OrthographicCamera(-1,1,1,-1,0,1);pan.frustumCulled=false;ep.add(pan);
  // ---- máscara de sombra de los coches: su silueta vista desde el sol ----
  const masc=new T.WebGLRenderTarget(1024,1024,{samples:4,depthBuffer:false,format:T.RedFormat}),escS=new T.Scene();escS.overrideMaterial=new T.MeshBasicMaterial({color:0xffffff,toneMapped:false,depthTest:false,side:T.DoubleSide,fog:false});
  const camS=new T.OrthographicCamera(-1,1,1,-1,1,400),mS={value:new T.Matrix4()},uK={value:1},uM={value:masc.texture};
  const geo=new T.PlaneGeometry(1,1).rotateX(-Math.PI/2),VS=`varying vec2 v,s;uniform mat4 mS;void main(){v=mix(vec2(${(BO/Q).toFixed(6)}),vec2(${(1-BO/Q).toFixed(6)}),uv);vec4 w=modelMatrix*vec4(position,1.0);s=(mS*w).xy*0.5+0.5;gl_Position=projectionMatrix*viewMatrix*w;}`,
    FS=`varying vec2 v,s;uniform sampler2D t,sm;uniform float k;void main(){vec4 c=texture2D(t,v);const float e=0.0008;float o=(texture2D(sm,s+vec2(e,e*0.4)).r+texture2D(sm,s+vec2(-e*0.4,e)).r+texture2D(sm,s+vec2(-e,-e*0.4)).r+texture2D(sm,s+vec2(e*0.4,-e)).r)*0.25;gl_FragColor=vec4(c.rgb*mix(vec3(1.0),vec3(0.40,0.45,0.54),o*(1.0-c.a)*k),1.0);}`;
  const libres=[];let mapT=null,A=null,B=null,quieto=0,pp=0,ux=0,uz=0,reloj=0,on=false;
  const nueva=()=>{if(libres.length)return libres.pop();const r=new T.WebGLRenderTarget(Q,Q,{depthBuffer:false,generateMipmaps:true,minFilter:T.LinearMipmapLinearFilter,anisotropy:4}),m=new T.ShaderMaterial({toneMapped:false,fog:false,uniforms:{t:{value:r.texture},sm:uM,mS,k:uK},vertexShader:VS,fragmentShader:FS});const q=new T.Mesh(geo,m);q.frustumCulled=false;q.renderOrder=-100;q.visible=false;esc.add(q);return {r,q};};
  const suelta=S=>{if(!S)return;for(const b of S.m.values()){b.q.visible=false;libres.push(b);}S.m.clear();};
  const conj=d=>({d,t:TA/d,m:new Map()});
  // pinta una baldosa: sombra de lo que hay alrededor, el suelo de verdad y dónde queda en sombra
  function pinta(S,i,j,w){const b=nueva(),t=S.t,g=t*Q/TA,x=(i+0.5)*t,z=(j+0.5)*t,h=sol.shadow,c=h.camera,g0={map:h.map,tx:h.mapSize.x,r:c.right,n:c.near,f:c.far,p:sol.position.clone(),o:sol.target.position.clone(),mx:h.matrix.clone()},R=g*0.72+1.5;
    const cam=(r,n,f)=>{c.left=c.bottom=-r;c.right=c.top=r;c.near=n;c.far=f;c.updateProjectionMatrix();};
    h.map=mapT;h.mapSize.set(1024,1024);cam(R,1,R*2.4+120);sol.target.position.set(x,0,z);sol.position.copy(sol.target.position).addScaledVector(dir,R*1.2+60);
    camT.left=camT.bottom=-g/2;camT.right=camT.top=g/2;camT.position.set(x,30,z);camT.lookAt(x,0,z);camT.updateProjectionMatrix();plano.position.set(x,0,z);plano.scale.set(g*1.1,1,g*1.1);
    rd.setRenderTarget(rtT);rd.render(esc,camT);mapT=h.map;
    h.map=g0.map;h.mapSize.set(g0.tx,g0.tx);cam(g0.r,g0.n,g0.f);sol.position.copy(g0.p);sol.target.position.copy(g0.o);sol.updateMatrixWorld();sol.target.updateMatrixWorld();h.matrix.copy(g0.mx);
    rd.setRenderTarget(b.r);rd.render(ep,oc);b.q.position.set(x,0,z);b.q.scale.set(t,1,t);b.w=w;b.u=reloj;return b;}
  // qué baldosas tocan la pantalla (con margen)
  function mira(S,v,mg,dx,dz){const L=[],t=S.t,co=Math.cos(v.rot),si=Math.sin(v.rot),hx=v.W/2/v.sc*M+mg,hy=v.H/2/v.sc*M+mg,D=Math.hypot(hx,hy),X=v.x+dx,Z=v.z+dz,e=t/2*(Math.abs(co)+Math.abs(si));
    for(let i=Math.floor((X-D)/t);i<=Math.floor((X+D)/t);i++)for(let j=Math.floor((Z-D)/t);j<=Math.floor((Z+D)/t);j++){const a=(i+0.5)*t-X,b=(j+0.5)*t-Z;if(Math.abs(co*a-si*b)<hx+e&&Math.abs(si*a+co*b)<hy+e)L.push([i,j,a*a+b*b]);}return L.sort((a,b)=>a[2]-b[2]);}
  const falta=(S,L)=>L.filter(q=>!S.m.has(q[0]+','+q[1]));
  return {camT,camS,escS,masc,get on(){return on;},get n(){return (A?A.m.size:0)+(B?B.m.size:0);},hechas:0,
    vacia(){suelta(A);suelta(B);A=B=null;on=false;quieto=0;},
    calienta(){const S=conj(20);S.m.set('x',pinta(S,0,0,0));suelta(S);},
    // devuelve true si el suelo guardado cubre toda la pantalla; si no, ese fotograma se pinta el suelo de verdad
    prepara(v,w){reloj++;const p=v.ppm;quieto=Math.abs(p/pp-1)<0.012?quieto+1:0;pp=p;ux+=((v.vx||0)-ux)*0.15;uz+=((v.vz||0)-uz)*0.15;let hechas=0;const vale=S=>p<S.d*1.1&&p>S.d*0.4;
      const haz=(S,L,n)=>{for(const q of L){if(hechas>=n)break;S.m.set(q[0]+','+q[1],pinta(S,q[0],q[1],w));hechas++;this.hechas++;}};
      if(A&&vale(A)){if(B){suelta(B);B=null;}}
      else if(quieto>5||B&&vale(B)){if(!B||!vale(B)){suelta(B);B=conj(p*1.04);let k=mira(B,v,0,0,0).length;while(k>56){B=conj(B.d*0.85);k=mira(B,v,0,0,0).length;}}
        const L=mira(B,v,0,0,0);haz(B,falta(B,L),3);if(!falta(B,L).length){suelta(A);A=B;B=null;}}
      on=false;if(A&&p<A.d*2.2&&p>A.d*0.25){const L=mira(A,v,0,0,0);if(L.length<=TOPE&&!(B&&L.length>60)){let f=falta(A,L);if(f.length&&vale(A)){haz(A,f,2);f=falta(A,L);}on=!f.length;
          if(on){for(const q of L)A.m.get(q[0]+','+q[1]).u=reloj;
            // adelanta trabajo hacia donde se avanza, de una en una
            if(!hechas&&vale(A)){const k=Math.min(30,A.t*1.3/Math.max(0.01,Math.hypot(ux,uz))),N=falta(A,mira(A,v,A.t*0.25,ux*k,uz*k));haz(A,N,1);}
            // si cambia la lluvia, se repintan poco a poco las más atrasadas
            if(!hechas){let m=null,d=0.012;for(const q of L){const b=A.m.get(q[0]+','+q[1]),e=Math.abs(b.w-w);if(e>d){d=e;m=q;}}if(m){const k=m[0]+','+m[1],b=A.m.get(k);b.q.visible=false;libres.push(b);A.m.delete(k);haz(A,[m],1);}}}}}
      if(A){if(A.m.size>TOPE){const L=[...A.m].filter(e=>e[1].u<reloj-2).sort((a,b)=>a[1].u-b[1].u);for(let i=0;i<L.length&&A.m.size>TOPE-8;i++){L[i][1].q.visible=false;libres.push(L[i][1]);A.m.delete(L[i][0]);}}for(const b of A.m.values())b.q.visible=on&&b.u===reloj;}
      while(libres.length>24){const b=libres.pop();esc.remove(b.q);b.q.material.dispose();b.r.dispose();}
      return on;},
    sombra(w){const c=sol.shadow.camera;uK.value=1-0.93*w;camS.left=c.left;camS.right=c.right;camS.top=c.top;camS.bottom=c.bottom;camS.near=c.near;camS.far=c.far;camS.position.copy(sol.position);camS.up.set(0,1,0);camS.lookAt(sol.target.position);camS.updateProjectionMatrix();camS.updateMatrixWorld();mS.value.multiplyMatrices(camS.projectionMatrix,camS.matrixWorldInverse);rd.setRenderTarget(masc);rd.render(escS,camS);}};
}
