// Circuito: suelo, asfalto pintado en coordenadas de pista, pianos con relieve, escapatorias, barreras, gradas, boxes, árboles y alrededores.
// Todo sale de los datos que el juego ya calcula para su vista 2D (scn, center), así que cada pista y su entorno son los mismos.
import {cil,bola,T,M,BASE,rng,lim,mez,suave,lienzo,col,rgb,textura,texLienzo,medio,geo,caja,pinta,une,matTinte,instancias,porZonas,RUIDO,RU,emblema} from './util.js';
const MARCAS=[['VELTRA','#0b3d91','#fff'],['ORBYX','#e0102a','#fff'],['KRONOS OIL','#111418','#f2c200'],['NIMBUS','#f4f5f6','#1d4f9c'],['PULSAR','#f2c200','#111'],['TERRANOVA','#12703a','#fff'],['ZENIT TYRES','#1a1c20','#ff6a1a'],['HALCYON','#fff','#c8102e'],['MOTORSPORT DRIVER','#101215','#fff'],['AURUM BANK','#14213d','#e9c46a'],['VOLTIA','#00a6a6','#fff'],['CIRRUS AIR','#dfeaf5','#0b3d91']];
const CARA=T.ShaderChunk.normal_fragment_begin.replace('gl_FrontFacing ? 1.0 : - 1.0','1.0');   // la normal no se da la vuelta en la cara trasera
const recto=m=>{m.onBeforeCompile=s=>{s.fragmentShader=s.fragmentShader.replace('#include <normal_fragment_begin>',CARA);};m.customProgramCacheKey=()=>'recto';return m;};
let R=null;                                  // texturas y modelos compartidos entre circuitos
export async function recursos(avisa){if(R)return R;const o={rep:1,an:8},q={};let n=0;const T0=[];const mete=(k,p)=>T0.push(p.then(v=>{q[k]=v;avisa&&avisa(++n/T0.length);}));
  for(const k of ['asfalto','hierba','grava','escapatoria','hormigon']){mete(k+'C',textura('tex/'+k+'-c.webp',{...o,srgb:1}));mete(k+'N',textura('tex/'+k+'-n.webp',o));}
  for(const k of ['arbol','pino','pinonero']){mete(k,textura('entorno/'+k+'-copa.webp',{srgb:1}));mete(k+'N',textura('entorno/'+k+'-copa-n.webp'));}mete('copas',fetch(BASE+'entorno/copas.json').then(x=>x.json()));
  const gl=new T.GLTFLoader().setMeshoptDecoder(T.MeshoptDecoder);
  for(const k of ['boxes','tribuna']){mete(k,gl.loadAsync(BASE+'entorno/'+k+'-1.glb').then(g=>{let m;g.scene.updateMatrixWorld(true);g.scene.traverse(o=>{if(o.isMesh)m=o;});return {g:m.geometry,m:m.matrixWorld.clone(),b:new T.Box3().setFromBufferAttribute(m.geometry.attributes.position).applyMatrix4(m.matrixWorld)};}));
    for(const c of ['c','n','r'])mete(k+c,textura('entorno/'+k+'-'+c+'.webp',{srgb:c==='c'}));}
  await Promise.all(T0);for(const k of ['asfalto','hierba','grava','escapatoria','hormigon'])q[k+'M']=medio(q[k+'C']);return R=q;}

// el suelo se pinta por capas de abajo arriba (renderOrder) sin prueba de profundidad: nada de parpadeos entre capas
const capa=(m,k)=>{m.depthTest=false;m.depthWrite=false;m.userData.capa=k;return m;};
const mezcla=m=>{m.blending=T.CustomBlending;m.blendSrc=T.SrcAlphaFactor;m.blendDst=T.OneMinusSrcAlphaFactor;m.blendSrcAlpha=T.ZeroFactor;m.blendDstAlpha=T.OneFactor;m.transparent=false;return m;};

// distancia (en metros) de cada punto del terreno al borde del asfalto, en una textura pequeña
function distancias(C,hm,B){const x0=B.x0*M-60,z0=B.y0*M-60,L=Math.max(B.x1-B.x0,B.y1-B.y0)*M+120,N=Math.min(1024,Math.max(256,Math.ceil(L/2))),ce=L/N,R=56,a=new Float32Array(N*N).fill(R*R),k=Math.ceil(R/ce);let ux=1e9,uz=1e9;
  for(let i=0;i<C.n;i++){const x=C.x[i]*M,z=C.y[i]*M;if((x-ux)**2+(z-uz)**2<2.2)continue;ux=x;uz=z;const ci=Math.round((x-x0)/ce-0.5),cj=Math.round((z-z0)/ce-0.5);for(let j=Math.max(0,cj-k);j<=Math.min(N-1,cj+k);j++){const dz=z0+(j+0.5)*ce-z,d2=dz*dz;for(let q=Math.max(0,ci-k);q<=Math.min(N-1,ci+k);q++){const dx=x0+(q+0.5)*ce-x,d=dx*dx+d2;if(d<a[j*N+q])a[j*N+q]=d;}}}
  const h=new Uint16Array(N*N);for(let i=0;i<a.length;i++){a[i]=Math.sqrt(a[i])-hm;h[i]=T.DataUtils.toHalfFloat(a[i]);}const tex=new T.DataTexture(h,N,N,T.RedFormat,T.HalfFloatType);tex.magFilter=tex.minFilter=T.LinearFilter;tex.needsUpdate=true;
  return {tex,x0,z0,L,en(x,z){const i=Math.floor((x-x0)/ce),j=Math.floor((z-z0)/ce);return i<0||j<0||i>=N||j>=N?R:a[j*N+i];}};}

export async function construye(G,U,alta,avisa){
  const r=await recursos(avisa),S=G.scn,C=G.center,TH=G.TH,n=C.n,hw=G.TRACK_W/2,hm=hw*M,g=new T.Group(),st=S.st,az=rng(4000+G.opt.track*7),PI=G.pitInfo(),len=C.len*M,urb=TH.key==='urbano',res={g,anim:[],luces:null};
  const pon=(o,k)=>{if(k!==undefined)o.renderOrder=k;g.add(o);return o;};
  // punto a una distancia lateral (u) del eje
  const P=(i,o)=>{i=(i%n+n)%n;return [(C.x[i]+C.nx[i]*o)*M,(C.y[i]+C.ny[i]*o)*M];};
  // ¿queda libre un punto (metros) de cualquier tramo de pista? Evita muros y vallas que cruzan el asfalto donde dos tramos van juntos
  const RJ=new Map(),RC=(hw+14)*M;for(let i=0;i<n;i+=3){const x=C.x[i]*M,z=C.y[i]*M,k=Math.floor(x/RC)+'|'+Math.floor(z/RC);RJ.has(k)?RJ.get(k).push(x,z):RJ.set(k,[x,z]);}
  const solo=(x,z,m=4)=>{const d=(hw+m)*M,a=Math.floor(x/RC),b=Math.floor(z/RC);for(let u=-1;u<2;u++)for(let v=-1;v<2;v++){const l=RJ.get((a+u)+'|'+(b+v));if(l)for(let i=0;i<l.length;i+=2)if((l[i]-x)**2+(l[i+1]-z)**2<d*d)return false;}return true;};
  // cinta a lo largo de la pista entre a(i) y b(i); se corta donde la máscara vale 0 o cambia de lado
  const cinta=(a,b,ok,o={})=>{const ps=o.paso||2,pos=[],nor=[],uv=[],la=[],idx=[],y=o.y||0;let pr=-1,sg=0;
    for(let i=0;i<=n;i+=ps){const j=i%n,A=a(j),B=b(j),v=ok(j)&&(i<n||ok(0));if(!v){pr=-1;continue;}const s2=Math.sign(A+B);if(pr>=0&&s2!==sg&&o.lado)pr=-1;sg=s2;
      const p=P(j,A),q=P(j,B),k=pos.length/3,s=(i>=n?C.len:C.cum[j])*M;pos.push(p[0],y,p[1],q[0],y,q[1]);nor.push(0,1,0,0,1,0);uv.push(p[0],p[1],q[0],q[1]);la.push(A*M,s,B*M,s);
      if(pr>=0){if(B>A)idx.push(pr,pr+1,k,pr+1,k+1,k);else idx.push(pr,k,pr+1,pr+1,k,k+1);}pr=k;}
    if(!idx.length)return null;return geo(pos,idx,{normal:[nor,3],uv:[uv,2],aPis:[la,2]});};
  const tinta=(k,c,f)=>{const m=r[k+'M'],q=c.clone();q.r/=Math.max(m.r,0.02);q.g/=Math.max(m.g,0.02);q.b/=Math.max(m.b,0.02);return new T.Color(1,1,1).lerp(q,f);};
  const gris1=(k,v)=>{const m=r[k+'M'],l=m.r*0.3+m.g*0.6+m.b*0.1;return new T.Color(v*0.985/l,v/l,v*1.03/l);};
  // material de suelo: foto repetida en metros de mundo, mezclada a dos escalas para que no se note la repetición, con manchas grandes
  const suelo=(k,ord,o)=>{const m=new T.MeshStandardMaterial({map:r[k+'C'],normalMap:r[k+'N'],roughness:o.ru||0.95,metalness:0,color:o.c||0xffffff,envMapIntensity:o.env||0.8,vertexColors:!!o.vc});m.normalScale.setScalar(o.nor||1);
    m.onBeforeCompile=s=>{s.uniforms.uAgua=U.agua;s.uniforms.uTam={value:1/o.tam};if(o.uni)Object.assign(s.uniforms,o.uni);
      s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute vec2 aPis;varying vec2 vPis,vMu;uniform float uTam;').replace('#include <uv_vertex>','#include <uv_vertex>\nvMu=uv;vMapUv=uv*uTam;vNormalMapUv=vMapUv;vPis=aPis;');
      s.uniforms.uRu=RU;s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec2 vPis,vMu;uniform float uAgua;'+RUIDO+(o.cab||''))
       .replace('#include <map_fragment>',`vec3 tA=texture2D(map,vMapUv).rgb,tB=texture2D(map,vMapUv*mat2(0.27,0.13,-0.13,0.27)+0.37).rgb;float mz=fz(vMu*0.045),mg=fz(vMu*0.011+4.0);
vec3 tC=mix(tA,tB,smoothstep(0.3,0.7,vz(vMu*0.31))*0.55);${o.gris?'tC=mix(tC,vec3(dot(tC,vec3(0.3,0.6,0.1))),'+o.gris+');':''}
diffuseColor.rgb*=tC*mix(${(1-(o.man||0.3)).toFixed(2)},${(1+(o.man||0.3)).toFixed(2)},mz);float rug=0.0;
${o.cuerpo||''}
diffuseColor.rgb*=mix(1.0,${o.moj||'0.62'},uAgua);`)
       .replace('#include <roughnessmap_fragment>',`float roughnessFactor=roughness+rug;roughnessFactor=mix(roughnessFactor,${o.ruMoj||'0.55'},uAgua);${o.cuRu||''}`)
       .replace('#include <normal_fragment_maps>',(o.antesN||'')+'\n#include <normal_fragment_maps>');};
    m.customProgramCacheKey=()=>'suelo'+k+ord+(o.cuerpo||'').length+(o.vc?1:0)+(o.cuRu||'').length;if(ord!=null)capa(m,ord);if(o.alfa)mezcla(m);return m;};

  // ---- hierba y llanura ----
  const ga=rgb(TH.ga),gb=rgb(TH.gb),cs=ga.clone().lerp(gb,0.45),nat=new T.Color().setRGB(0.05,0.098,0.022),seco=TH.dry>1?new T.Color().setRGB(0.115,0.118,0.052):nat;
  const gm0=cs.r*0.25+cs.g*0.65+cs.b*0.1,verde=cs.clone().lerp(new T.Color(gm0,gm0,gm0),0.22).lerp(seco,0.6).multiplyScalar(0.88),cH=tinta('hierba',verde,0.85);
  const cx=(G.bounds.x0+G.bounds.x1)/2*M,cz=(G.bounds.y0+G.bounds.y1)/2*M,ext=Math.max(G.bounds.x1-G.bounds.x0,G.bounds.y1-G.bounds.y0)*M/2;res.cen=[cx,cz];res.ext=ext;
  {const Q=5000,p=new T.PlaneGeometry(Q,Q,20,20);p.rotateX(-Math.PI/2);p.translate(cx,0,cz);const a=p.attributes.position,u=p.attributes.uv;for(let i=0;i<a.count;i++)u.setXY(i,a.getX(i),a.getZ(i));p.setAttribute('aPis',new T.Float32BufferAttribute(new Float32Array(a.count*2),2));
    // mapa de distancias al borde del asfalto: con él la siega sigue la pista, el borde está pisado y lejos crece la hierba alta
    const di=res.dist=distancias(C,hm,G.bounds),uni={uDi:{value:di.tex},uDm:{value:new T.Vector4(di.x0,di.z0,1/di.L,0)},uSu:{value:TH.key==='desierto'?new T.Color(0.42,0.30,0.17):TH.key==='arcilla'?new T.Color(0.24,0.10,0.05):new T.Color(0.150,0.105,0.062)},uFl:{value:new T.Vector2(TH.key==='desierto'||TH.key==='cemento'?0:TH.dry>1?0.35:1,TH.dry)}};
    const lh1=(1/(r.hierbaM.r*0.3+r.hierbaM.g*0.6+r.hierbaM.b*0.1)).toFixed(3);
    const cam=`float di=texture2D(uDi,(vMu-uDm.xy)*uDm.z).r,b1=fz(vMu*1.3+5.0),b2=fz(vMu*0.17+21.0),lh=dot(tC,vec3(0.3,0.6,0.1))*${lh1};
diffuseColor.rgb*=mix(0.62,1.25,clamp(lh*0.7,0.0,1.3));diffuseColor.rgb*=mix(vec3(1.0),vec3(1.22,1.09,0.93),smoothstep(0.42,0.75,mg));
float se=1.0-smoothstep(6.0,7.6,di+(mz-0.5)*3.5+(b1-0.5)*1.6);                                   // zona segada
diffuseColor.rgb*=1.0+0.13*clamp(sin(di*1.62)*5.0,-1.0,1.0)*se*smoothstep(0.6,1.4,di);
// matas: relieve con luz de lado, briznas y hierba alta
vec2 q=vMu*mix(1.15,3.2,se);float h0=fz(q),h1=fz(q+vec2(0.30,0.22)),re=(h0-h1);diffuseColor.rgb*=clamp(1.0+re*mix(2.6,1.0,se),0.45,1.7);diffuseColor.rgb*=mix(0.80,1.0,se)*(1.0-(1.0-se)*0.34*(1.0-smoothstep(0.28,0.5,h0)));
float bz=mix(vz(mat2(0.8,-0.6,0.6,0.8)*vMu*vec2(24.0,5.0)),vz(mat2(0.5,0.866,-0.866,0.5)*vMu*vec2(24.0,5.0)),smoothstep(0.35,0.65,vz(vMu*0.7)));diffuseColor.rgb*=0.80+0.40*bz;
diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(1.55,1.22,0.86),smoothstep(0.5,0.8,fz(vMu*0.42+3.0))*(0.32+0.3*(1.0-se)));
diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(0.72,0.92,0.66),smoothstep(0.55,0.75,fz(vMu*0.075+60.0))*0.7);
// tierra a la vista: calvas y borde pisado junto al asfalto
float gr=vz(vMu*9.0),so=smoothstep(0.62,0.74,b2+(b1-0.5)*0.35)*(1.0-0.75*se),bo=(1.0-smoothstep(0.05,0.95,di+(b1-0.5)*1.7))*0.8;so=max(so*0.85,bo)*smoothstep(0.12,0.5,1.1-bz*0.6+so*0.4);
diffuseColor.rgb=mix(diffuseColor.rgb,uSu*(0.62+0.55*gr+0.35*vz(vMu*31.0))*mix(0.8,1.15,b1),so);
// flores silvestres en corros
{float ma=smoothstep(0.52,0.66,fz(vMu*0.085+40.0))*(1.0-se)*uFl.x*(1.0-so);vec2 c=floor(vMu*4.2),f=fract(vMu*4.2)-0.5;c=mod(c,509.0);float h=hz(c+0.7),h2=hz(c+7.3);vec2 of=(vec2(hz(c+3.1),hz(c+5.9))-0.5)*0.5;float d=length(f-of),e=0.10+0.09*h2;float fl=step(1.0-0.42*ma,h)*(1.0-smoothstep(e*0.75,e*1.15,d));float tz=fz(vMu*0.03+80.0);vec3 cf=tz<0.42?vec3(0.75,0.74,0.70):tz<0.56?vec3(0.78,0.52,0.04):h2<0.5?vec3(0.55,0.03,0.02):vec3(0.30,0.14,0.50);diffuseColor.rgb=mix(diffuseColor.rgb,mix(cf,vec3(0.6,0.36,0.03),(1.0-smoothstep(e*0.2,e*0.42,d))*step(tz,0.42)),fl*0.9);}`;
    const cal=`float di=texture2D(uDi,(vMu-uDm.xy)*uDm.z).r,b1=fz(vMu*1.3+5.0),fw=fwidth(vMu.x)+fwidth(vMu.y)+0.004;
// plaza: paños de losas, adoquín y asfalto que cambian por manzanas; junto a la pista, bordillo y acera
vec2 mn=floor(vMu/23.0+(fz(vMu*0.004)-0.5)*0.0);float hm1=hz(mod(mn,97.0)+3.3);float ac=1.0-smoothstep(4.6-fw,4.6+fw,di);
vec2 lo=ac>0.5?vec2(di/0.62,(vMu.x+vMu.y)*0.0):hm1<0.45?vMu/vec2(2.4,2.4):hm1<0.75?vMu/vec2(0.62,0.62):vMu/vec2(7.6,7.6);
vec2 pl=floor(lo),f=abs(fract(lo)-0.5);vec2 tl=ac>0.5?vec2(0.62,1.0):hm1<0.45?vec2(2.4):hm1<0.75?vec2(0.62):vec2(7.6);
if(ac>0.5)f.y=0.0;float ju=max(smoothstep(0.5-(0.022+fw)/tl.x,0.5-0.004/tl.x,f.x),smoothstep(0.5-(0.022+fw)/tl.y,0.5-0.004/tl.y,f.y));
float hp=hz(mod(pl,211.0)+1.7);diffuseColor.rgb*=hm1>0.75&&ac<0.5?0.50+0.05*hp:hm1<0.45?0.93+0.18*hp:0.74+0.30*hp;if(ac>0.5)diffuseColor.rgb*=1.14;
diffuseColor.rgb*=1.0-ju*(hm1>0.75&&ac<0.5?0.35:0.42);diffuseColor.rgb*=mix(vec3(1.0),vec3(1.10,1.0,0.88),step(0.25,hm1)*step(hm1,0.6)*(1.0-ac)*0.8);
float bd=smoothstep(4.6-fw,4.6,di)*(1.0-smoothstep(4.86,4.86+fw,di));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.34,0.335,0.32),bd*0.85);float cu=smoothstep(4.86,4.88,di)*(1.0-smoothstep(4.9,5.25,di));diffuseColor.rgb*=1.0-0.4*cu;
// suciedad, manchas y tapas de registro
diffuseColor.rgb*=0.78+0.42*fz(vMu*0.33+9.0);diffuseColor.rgb*=1.0-0.22*smoothstep(0.62,0.8,fz(vMu*0.9+31.0));
{vec2 c=floor(vMu/13.0),q=vMu-(c+0.5)*13.0-(vec2(hz(mod(c,89.0)),hz(mod(c,89.0)+4.4))-0.5)*8.0;float d=length(q);if(hz(mod(c,89.0)+8.8)>0.45&&ac<0.5){float ta=1.0-smoothstep(0.36,0.36+fw,d);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.075,0.072,0.07)*(0.7+0.6*step(0.5,fract(q.x*7.0))*step(0.5,fract(q.y*7.0)))*(1.0+smoothstep(0.30,0.33,d)*1.2),ta);}}`;
    const m=suelo(urb?'escapatoria':'hierba',null,{tam:urb?3:2.4,gris:urb?'0.85':'',c:urb?gris1('escapatoria',0.20):cH,man:urb?0.2:0.26,ru:1,nor:urb?0.7:1.1,moj:'0.7',ruMoj:'0.7',uni,cab:'uniform sampler2D uDi;uniform vec4 uDm;uniform vec3 uSu;uniform vec2 uFl;',cuerpo:urb?cal:cam});const o=pon(new T.Mesh(p,m),-100);o.receiveShadow=true;
    // bajo el asfalto no hace falta pintar la hierba: una máscara invisible la tapa ahí
    const mk=cinta(()=>-hw+6,()=>hw-6,()=>true,{y:0.012});if(mk){const q=pon(new T.Mesh(mk,new T.MeshBasicMaterial({colorWrite:false,side:T.DoubleSide})),-101);q.frustumCulled=false;}}
  const S0=(geom,mat)=>{if(!geom)return;const o=pon(new T.Mesh(geom,mat),mat.userData.capa);o.receiveShadow=true;return o;};

  // ---- matas, piedras y arbustos: van dentro del suelo guardado, así que durante la carrera no cuestan nada ----
  if(!urb){const D=res.dist,de=TH.key==='desierto',ma=[],pi=[],ar=[],a2=rng(900+G.opt.track),X0=G.bounds.x0*M-30,X1=G.bounds.x1*M+30,Z0=G.bounds.y0*M-30,Z1=G.bounds.y1*M+30,paso=alta?1.9:2.7,TO=alta?60000:26000,cl=new T.Color(),se1=TH.dry>1;
    const ru=(x,z)=>Math.sin(x*0.071+1.3)*Math.sin(z*0.083+0.4)+0.6*Math.sin(x*0.19+z*0.13)*Math.sin(z*0.21-x*0.09);
    for(let z=Z0;z<Z1;z+=paso)for(let x=X0;x<X1;x+=paso){const px=x+a2()*paso,pz=z+a2()*paso,d=D.en(px,pz);if(d<3.4||d>46)continue;const k=ru(px,pz),q=a2(),lej=d>7.5?1:0.08;
      if(q<(de?0.16:0.55)*lej*(k>-0.1?1:0.35)&&ma.length<TO){const l=0.75+a2()*0.5,s=(d>7.5?0.5:0.28)+a2()*(d>7.5?0.6:0.2);cl.copy(verde).multiplyScalar(l*1.25);const am=a2();if(am>(se1||de?0.25:0.72))cl.lerp(new T.Color(0.36,0.27,0.11),0.6);ma.push({x:px,z:pz,r:a2()*6.3,s,sy:s*(0.7+a2()*0.7),c:'#'+cl.getHexString()});}
      else if(q>0.988-(de?0.03:0)&&pi.length<4000){const s=0.12+a2()*a2()*(de?0.9:0.5),g1=0.75+a2()*0.4;pi.push({x:px,z:pz,r:a2()*6.3,sx:s*(0.8+a2()*0.6),sz:s,sy:s*0.7,c:de?'#b08a5c':'#8f8a80',l:g1});}
      else if(q>0.955&&d>8.5&&!de&&k>0.15&&ar.length<3500){const w=0.9+a2()*1.5,l=0.55+a2()*0.35;ar.push({x:px,z:pz,r:a2()*6.3,sx:w,sz:w,sy:w*0.75,c:new T.Color(l*(se1?1.15:0.95),l,l*0.8)});}}
    res.arbustos=ar;
    const bl=[],bc=[],bi=[],N=alta?11:8;for(let i=0;i<N;i++){const an=i*2.399,L=0.32+0.20*((i*7)%5)/5,w=0.045,c=Math.cos(an),s=Math.sin(an),k=bl.length/3,h=0.42-0.24*((i*3)%4)/4;bl.push(-s*w,0,c*w,s*w,0,-c*w,c*L*0.6-s*w*0.7,h,s*L*0.6+c*w*0.7,c*L*0.6+s*w*0.7,h,s*L*0.6-c*w*0.7,c*L,h*0.72,s*L);for(const v of [0.38,0.38,0.95,0.95,1.35])bc.push(v,v,v);bi.push(k,k+2,k+1,k+1,k+2,k+3,k+2,k+4,k+3);}
    const gm=geo(bl,bi,{color:[bc,3],normal:[bl.map((v,i)=>i%3===1?1:0),3]}),mm=new T.MeshStandardMaterial({vertexColors:true,roughness:0.95,side:T.DoubleSide,envMapIntensity:0.8});porZonas(ma,70,l=>pon(instancias(gm,mm,l,{som:1}),-95));
    const gp=new T.IcosahedronGeometry(1,1),pa=gp.attributes.position;for(let i=0;i<pa.count;i++){const x=pa.getX(i),y=pa.getY(i),z=pa.getZ(i),k=1+0.22*Math.sin(x*5+z*3)+0.16*Math.sin(y*7-x*4);pa.setXYZ(i,x*k,y*k,z*k);}gp.computeVertexNormals();if(pi.length)porZonas(pi,140,l=>pon(instancias(gp,new T.MeshStandardMaterial({roughness:0.9,flatShading:true}),l,{som:1}),-95));}
  // ---- parcelas, agua ----
  {const pos=[],nor=[],uv=[],cc=[],idx=[],ap=[],lh=r.hierbaM.r*0.3+r.hierbaM.g*0.6+r.hierbaM.b*0.1,K={f:[74,90,44],u:[98,98,98],s:[86,104,58],i:[112,112,112],p:[112,111,108],v:[132,118,76],o:[142,118,80],g:[78,128,54]},CU=[[150,140,70],[96,118,50],[170,152,84],[120,132,58],[128,98,62],[88,110,46],[186,164,92],[104,124,60],[140,120,70],[112,136,64],[160,150,90],[92,104,50]];
    for(const f of S.fields){const p=f.p,c=rgb(f.k[0]==='c'?CU[f.t%12]:K[f.k[0]]||K.f).multiplyScalar(f.k[0]==='c'?0.75:0.8),k=pos.length/3;const fa=Math.atan2(p[3]-p[1],p[2]-p[0]),fc=Math.cos(fa),fs=Math.sin(fa),cu=f.k[0]==='c'?1+f.t%4:0,lu=(c.r*0.25+c.g*0.65+c.b*0.1);c.lerp(new T.Color(lu,lu,lu),0.18);for(let q=0;q<4;q++){const X=p[q*2]*M,Z=p[q*2+1]*M;pos.push(X,0,Z);nor.push(0,1,0);uv.push(X*fc+Z*fs,-X*fs+Z*fc);cc.push(c.r,c.g,c.b);ap.push(cu,f.t%7);}
      const ar=(p[2]-p[0])*(p[5]-p[1])-(p[3]-p[1])*(p[4]-p[0]);ar>0?idx.push(k,k+2,k+1,k,k+3,k+2):idx.push(k,k+1,k+2,k,k+2,k+3);}
    if(idx.length){const q=geo(pos,idx,{normal:[nor,3],uv:[uv,2],color:[cc,3],aPis:[ap,2]});S0(q,suelo('hierba',-90,{tam:3.1,vc:1,gris:'0.88',man:0.3,ru:1,c:new T.Color(0.8/lh,0.8/lh,0.8/lh),cuerpo:'if(vPis.x>0.5){float k=vPis.x,w=k<1.5?1.1:k<2.5?2.6:k<3.5?0.8:4.2,q=vMu.y+0.25*vz(vMu*0.35),fw=fwidth(q)/w,s=0.5+0.5*sin(q*6.2832/w);s=mix(s,0.5,clamp(fw*1.6,0.0,1.0));diffuseColor.rgb*=mix(0.72,1.22,s);diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(0.62,0.72,0.55),(1.0-s)*step(k,2.5)*0.7);float ro=abs(fract(vMu.y/14.0+vPis.y*0.13)-0.5)*14.0;diffuseColor.rgb*=1.0-0.28*(1.0-smoothstep(0.15,0.4,abs(ro-0.9)));}diffuseColor.rgb*=0.8+0.4*fz(vMu*0.12+vPis.y);'}));}}
  if(S.wat.length){const nm=texLienzo(lienzo(256,256,(c)=>{const im=c.createImageData(256,256),h=(x,y)=>{let v=0;for(const [a,b,f] of [[1,2,0],[3,-1,1],[-2,4,2],[5,3,3],[-6,5,1.3],[8,-7,.4],[11,6,2.2]])v+=Math.sin((x*a+y*b)*Math.PI*2/256+f)/Math.hypot(a,b);return v;};for(let y=0;y<256;y++)for(let x=0;x<256;x++){const o=(y*256+x)*4,dx=h(x+1,y)-h(x-1,y),dy=h(x,y+1)-h(x,y-1);im.data[o]=128-dx*900;im.data[o+1]=128-dy*900;im.data[o+2]=235;im.data[o+3]=255;}c.putImageData(im,0,0);}),{srgb:0,rep:1});
    const m=capa(new T.MeshStandardMaterial({color:0x14384a,roughness:0.12,metalness:0,normalMap:nm,envMapIntensity:1.25}),-80);m.normalScale.setScalar(0.16);m.roughness=0.24;m.color.set(0x0f3d4c);m.onBeforeCompile=s=>{s.uniforms.uT=U.t;s.uniforms.uRu=RU;s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nuniform float uT;'+RUIDO).replace('#include <color_fragment>','float oa=fz(vNormalMapUv*0.35+uT*0.004),ob=fz(vNormalMapUv*1.7-uT*0.01);diffuseColor.rgb*=0.72+0.55*oa+0.18*ob;').replace('vec3 mapN = texture2D( normalMap, vNormalMapUv ).xyz * 2.0 - 1.0;','').replace('#include <normal_fragment_maps>','vec3 mapN=(texture2D(normalMap,vNormalMapUv*0.83).xyz+texture2D(normalMap,mat2(0.8,0.6,-0.6,0.8)*vNormalMapUv*0.31-uT*0.006).xyz+texture2D(normalMap,mat2(0.28,-0.96,0.96,0.28)*vNormalMapUv*2.3).xyz)*0.6667-1.0;mapN.xy*=normalScale*(0.5+oa);normal=normalize(tbn*mapN);');};res.anim.push(t=>{nm.offset.set(t*0.012,t*0.017);});
    const ar=capa(new T.MeshStandardMaterial({color:S.wat.some(w=>w.k===1)?0xc9b98a:0x8d8a80,roughness:0.95}),-81);
    for(const W of S.wat){if(W.C){const pos=[],p2=[],uv=[],nor=[],idx=[];for(let q=0;q<W.C.N;q++){const a=W.C.pt(q,0),b=W.C.pt(q,Math.min(W.w,20000)),d=W.C.pt(q,-40),k=pos.length/3;pos.push(a[0]*M,0,a[1]*M,b[0]*M,0,b[1]*M);p2.push(d[0]*M,0,d[1]*M,(a[0]*1.02-d[0]*0.02)*M,0,(a[1]*1.02-d[1]*0.02)*M);uv.push(a[0]*M/9,a[1]*M/9,b[0]*M/9,b[1]*M/9);nor.push(0,1,0,0,1,0);if(q)idx.push(k-2,k-1,k,k-1,k+1,k);}
        for(const [pp,mm] of [[p2,ar],[pos,m]]){const G2=geo(pp,idx,{normal:[nor,3],uv:[uv,2]}),o=pon(new T.Mesh(G2,(q=>{if(!mm.normalMap)return recto(q);q.onBeforeCompile=s=>{mm.onBeforeCompile(s);s.fragmentShader=s.fragmentShader.replace('#include <normal_fragment_begin>',CARA);};q.customProgramCacheKey=()=>'mar';return q;})(mm.clone())),mm.userData.capa);o.material.side=T.DoubleSide;o.material.depthTest=false;}}
      else for(const [e,mm] of [[1.05,ar],[1,m]]){const c=new T.CircleGeometry(W.R*0.92*e*M,48);c.rotateX(-Math.PI/2);const a=c.attributes.position;for(let i=1;i<a.count;i++){const t=Math.atan2(a.getZ(i),a.getX(i)),q=1+0.1*Math.sin(t*2+W.x)+0.06*Math.sin(t*5+W.y);a.setX(i,a.getX(i)*q);a.setZ(i,a.getZ(i)*q);}c.translate(W.x*M,0,W.y*M);const u=c.attributes.uv;for(let i=0;i<a.count;i++)u.setXY(i,a.getX(i)/9,a.getZ(i)/9);pon(new T.Mesh(c,mm),mm.userData.capa);}}}
  if(S.piers.length)pon(instancias(caja(1,1,1,0.5,0,0,'#b9b3a4'),matTinte(),S.piers.map(p=>({x:p[0]*M,z:p[1]*M,y:0.3,r:-p[2],sx:p[3]*M,sy:0.8,sz:1.7}))));
  if(S.boats.length){const b=une([caja(0.62,0.12,0.2,-0.19,0.05,0,'#fff',1),caja(0.3,0.1,0.13,0.2,0.05,0,'#fff',1,0),caja(0.3,0.08,0.13,-0.12,0.15,0,'#f2f3f4'),caja(0.22,0.05,0.125,-0.1,0.17,0,'#1a2733'),caja(0.2,0.03,0.12,-0.16,0.21,0,'#fff')]);pon(instancias(b,matTinte({roughness:0.35}),S.boats.map(p=>({x:p[0]*M,z:p[1]*M,r:-p[2],s:p[3]*M,c:p[4]===3?'#1f2c44':'#f2f3f4'}))));}

  // ---- escapatorias ----
  const gr=j=>S.grav[j],ou=o=>j=>-S.side[j]*o,K0=hw+3;
  S0(cinta(ou(K0+26),ou(K0+30+62+8),gr,{lado:1}),suelo('grava',-70,{tam:2.2,c:tinta('grava',rgb(TH.gv).multiplyScalar(0.72),0.6),man:0.2,nor:1.3,ru:1,moj:'0.6',cuerpo:'float rs=sin(vPis.x*7.0+vz(vPis*0.4)*2.6);diffuseColor.rgb*=0.94+0.09*rs*smoothstep(0.25,0.6,vz(vMu*0.25));diffuseColor.rgb*=0.78+0.4*fz(vMu*0.7);'}));
  S0(cinta(ou(K0+9),ou(K0+31),gr,{lado:1}),suelo('escapatoria',-69,{tam:3.5,gris:'0.85',c:gris1('escapatoria',0.15),man:0.18,...(TH.rs?{cab:'const vec3 cRs=vec3('+rgbs(TH.rs)+');',cuerpo:'float k=step(0.45,fract(vPis.y/3.7));k*=step('+((K0+11)*M).toFixed(2)+',abs(vPis.x))*step(abs(vPis.x),'+((K0+29)*M).toFixed(2)+');diffuseColor.rgb=mix(diffuseColor.rgb,cRs*(0.5+0.5*tA.r/0.3),k*0.8*smoothstep(0.2,0.45,fz(vMu*3.0)));'}:{})}));
  if(TH.kp)for(const s of [-1,1])S0(cinta(()=>s*(K0+8),()=>s*(K0+20),j=>S.kerb[j]),suelo('escapatoria',-68,{tam:3,c:tinta('escapatoria',col(TH.kp).multiplyScalar(0.62),0.96),man:0.22}));

  // ---- carril de boxes ----
  const sE=PI.sE,sm=t=>suave(t),Rr=PI.R,sal=d=>hw-3+(PI.P+15-hw)*sm(Math.min(1,d/Rr,(PI.L-d)/Rr)),dPit=j=>((C.cum[j]-sE)%C.len+C.len)%C.len;
  const asf=(ord,o)=>suelo('asfalto',ord,{tam:3.2,gris:'0.9',c:gris1('asfalto',0.056).multiply(new T.Color(1.03,1.0,0.94)),nor:1.0,man:0.2,ru:0.86,moj:'0.5',ruMoj:'mix(0.34,0.07,smoothstep(0.42,0.62,fz(vMu*0.22+11.0)))',antesN:'',...o});
  const pit=j=>dPit(j)<=PI.L;
  S0(cinta(()=>PI.side*(hw-1),j=>PI.side*Math.max(hw,sal(dPit(j))),pit,{paso:1}),asf(-60,{cab:'',cuerpo:''}));
  S0(cinta(()=>PI.side*(PI.P+10),()=>PI.side*(PI.PB+(PI.gen?10+(PI.pad||0):14)),j=>{const d=dPit(j);return d>Rr*0.98&&d<PI.L-Rr*0.98;}),suelo('hormigon',-59,{tam:4,gris:'0.85',c:gris1('hormigon',0.3),man:0.15}));

  // ---- pista: el sombreador pinta en metros de pista (x = lateral, y = distancia) ----
  {const pos=[],nor=[],uv=[],la=[],ex=[],idx=[],W=hw+3.6,col4=[-1,-0.34,0.34,1],rub=new Float32Array(n),R0=G.RUB,bz=new Float32Array(n);
    for(let i=0;i<n;i++){rub[i]=R0?((R0.x[i]-C.x[i])*C.nx[i]+(R0.y[i]-C.y[i])*C.ny[i]):0;let b=0;for(let d=-24;d<=24;d+=4)b+=S.bz[(i+d+n)%n];bz[i]=b/13;}
    let k=0;for(let i=0;;i+=2){const fin=i>=n,j=fin?0:i,s=(fin?C.len:C.cum[j])*M,to=S.asf.secD[j]?0.86:S.asf.secL[j]?1.12:1;for(const u of col4){const p=P(j,u*W);pos.push(p[0],0,p[1]);nor.push(0,1,0);uv.push(p[0],p[1]);la.push(u*W*M,s);ex.push(rub[j]*M,to,bz[j],0);}if(k)for(let q=0;q<3;q++){const a=k-4+q,b=k+q;idx.push(a,a+1,b,a+1,b+1,b);}k+=4;if(fin)break;}
    const gm=geo(pos,idx,{normal:[nor,3],uv:[uv,2],aPis:[la,2],aEx:[ex,4]}),lat=G.LAT.map(v=>v*M);
    const m=asf(-50,{cab:`varying vec4 vEx;const float HW=${hm.toFixed(3)},LEN=${len.toFixed(3)};float raya(float x,float w,float f){return 1.0-smoothstep(w-f,w+f,abs(x));}`,
     cuerpo:`{float x=vPis.x,y=vPis.y,f=max(fwidth(x),0.004)*0.8,fy=max(fwidth(y),0.004)*0.8;diffuseColor.rgb*=vEx.y;
float ve=vz(vec2(x*5.0,y*0.02))*0.6+vz(vec2(x*17.0,y*0.05))*0.4;diffuseColor.rgb*=0.76+0.48*ve;{float pb=floor(y/61.0),ph=hz(vec2(pb,3.0)),py=fract(y/61.0)*61.0,pa=step(0.55,ph)*step(4.0+ph*9.0,py)*step(py,20.0+ph*22.0)*step((hz(vec2(pb,8.0))-0.75)*HW,x*(ph>0.78?1.0:-1.0));diffuseColor.rgb*=1.0-0.2*pa;float bo=max(raya(py-4.0-ph*9.0,0.03,fy),raya(py-20.0-ph*22.0,0.03,fy));diffuseColor.rgb*=1.0-0.35*bo*step(0.55,ph);float gr=smoothstep(0.035,0.0,abs(fz(vMu*0.42)-0.5))*smoothstep(0.55,0.75,vz(vMu*0.09+2.0));diffuseColor.rgb*=1.0-0.13*gr;}
float jx=max(raya(x+HW/3.1,0.018,f),raya(x-HW/2.7,0.018,f));diffuseColor.rgb*=1.0-0.4*jx*smoothstep(0.25,0.5,vz(vec2(y*0.3,1.0)));
float d=x-vEx.x,go=exp(-d*d/3.2)*0.30+(exp(-pow((abs(d)-0.8)/0.27,2.0)))*0.30;go*=0.7+0.6*vz(vec2(x*9.0,y*0.03));go*=1.0+vEx.z*0.9;go=clamp(go,0.0,0.78);diffuseColor.rgb*=1.0-go;rug-=go*0.22;
float ma=vEx.z*smoothstep(0.62,0.72,vz(vec2(x*3.1,floor(y/38.0)*7.7)))*smoothstep(0.0,0.2,fract(y/38.0))*(1.0-smoothstep(0.6,1.0,fract(y/38.0)));diffuseColor.rgb*=1.0-0.45*ma;
float gd=smoothstep(0.35,0.8,fz(vMu*5.0));
float pv=smoothstep(HW-0.9,HW+0.3,abs(x))*smoothstep(0.35,0.7,fz(vMu*0.9));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.13,0.115,0.08),pv*0.35);
float bl=raya(abs(x)-HW-0.02,0.13,f)*(1.0-0.45*gd);
float ini=step(y,2.4);vec2 cu=floor(vec2((x+HW)/0.8,y/0.8));if(ini>0.5&&abs(x)<HW){float q=mod(cu.x+cu.y,2.0);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(q*0.62+0.02),0.88);rug-=0.2;}
diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.62,0.62,0.6),bl*0.92);rug-=bl*0.25;
${G.opt.rails?`{float c=0.0;for(int i=0;i<${lat.length};i++){float q=x-(${lat.map((v,i)=>`i==${i}?${v.toFixed(3)}:`).join('')}0.0);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.4,0.41,0.43),raya(q,0.34,f));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.005),raya(q,0.12,f));}}`:''}
float te=smoothstep(HW+0.5,HW+0.34,abs(x)+0.12*vz(vMu*6.0));diffuseColor.a*=te;}`});mezcla(m);
    const ob=m.onBeforeCompile;m.onBeforeCompile=s=>{ob(s);s.vertexShader=s.vertexShader.replace('attribute vec2 aPis;','attribute vec2 aPis;attribute vec4 aEx;varying vec4 vEx;').replace('vPis=aPis;','vPis=aPis;vEx=aEx;');};m.customProgramCacheKey=()=>'pista'+hw+len+G.opt.rails+lat.join();S0(gm,m);}
  // pintura suelta: cajones de parrilla, líneas y cebreados de boxes
  {const pos=[],nor=[],uv=[],cc=[],idx=[],trazo=(a,b,w,c)=>{const dx=b[0]-a[0],dz=b[1]-a[1],l=Math.hypot(dx,dz)||1,ux=-dz/l*w/2,uz=dx/l*w/2,k=pos.length/3,q=col(c);for(const [x,z] of [[a[0]+ux,a[1]+uz],[a[0]-ux,a[1]-uz],[b[0]+ux,b[1]+uz],[b[0]-ux,b[1]-uz]]){pos.push(x,0,z);nor.push(0,1,0);uv.push(x,z);cc.push(q.r,q.g,q.b);}idx.push(k,k+2,k+1,k+1,k+2,k+3);};
    const at=(s,l)=>{const q=G.sample(C,((s%C.len)+C.len)%C.len);return [(q.x-Math.sin(q.a)*l)*M,(q.y+Math.cos(q.a)*l)*M];};res.at=at;
    for(let k=0;k<G.NCARS;k++){const s=-G.GRID0+7-k*G.GRIDSP,l=G.LAT[G.gridLane(k)],w=8.5;trazo(at(s,l-w),at(s,l+w),0.14,'#e8e8e4');trazo(at(s,l-w),at(s-11,l-w),0.12,'#e8e8e4');trazo(at(s,l+w),at(s-11,l+w),0.12,'#e8e8e4');}
    const pt=(d,l)=>at(sE+d,PI.side*l),lin=(a,b,f,w,c,on=9,of=0)=>{for(let d=a;d<b;d+=on+of){let p=pt(d,f(d));for(let e=d;e<Math.min(b,d+on)-0.1;e+=4.5){const t=Math.min(b,e+4.5,d+on),q=pt(t,f(t));trazo(p,q,w,c);p=q;}}};
    if(PI.gen){lin(0,PI.L,d=>sal(d)-1.3,0.14,'#dededa');lin(Rr,PI.L-Rr,()=>PI.P+10,0.12,'#dededa');}else{lin(0,Rr+24,d=>sal(d)-1.3,0.14,'#dededa');lin(PI.L-Rr-24,PI.L,d=>sal(d)-1.3,0.14,'#dededa');lin(Rr+24,PI.L-Rr-24,()=>PI.P+8,0.12,'#dededa');}
    for(const m of [0,1])for(let j=0;j<6;j++){const d=m?PI.L-Rr*(0.62+0.075*j):Rr*(0.62+0.075*j),inn=sal(d)-23;if(inn<hw+4)continue;trazo(pt(d,hw+2.5),pt(d+(m?-9:9),inn),0.22,'#dededa');}
    for(const d of [Rr,PI.L-Rr])trazo(pt(d,PI.P-10),pt(d,PI.P+11),0.26,'#e8e8e4');
    G.CARS.forEach((t,i)=>{const b=PI.box[i%PI.box.length];for(const s of [-17,17])trazo(pt(b+s,PI.PB-6),pt(b+s,PI.PB+7),0.1,'#dededa');trazo(pt(b-17,PI.PB+8),pt(b+17,PI.PB+8),0.3,t.col);});
    const m=mezcla(capa(new T.MeshStandardMaterial({vertexColors:true,roughness:0.6}),-40));m.onBeforeCompile=s=>{s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec2 vMu;').replace('#include <uv_vertex>','#include <uv_vertex>\nvMu=uv;');s.uniforms.uRu=RU;s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec2 vMu;'+RUIDO).replace('#include <color_fragment>','#include <color_fragment>\ndiffuseColor.rgb*=0.68;diffuseColor.a*=1.0-0.6*smoothstep(0.45,0.8,fz(vMu*5.0));');};m.defines={USE_UV:''};
    m.side=T.DoubleSide;if(idx.length)S0(geo(pos,idx,{normal:[nor,3],uv:[uv,2],color:[cc,3]}),m);}

  // ---- pianos con relieve de verdad ----
  {const pf=[[0,0.004],[0.16,0.035],[0.5,0.055],[1.05,0.075],[1.36,0.06],[1.46,0.0]],K=[TH.k1,TH.k2,TH.k3].map(c=>c?rgbs(c):'0.0'),m=new T.MeshStandardMaterial({roughness:0.62,envMapIntensity:0.9});
    m.onBeforeCompile=s=>{s.uniforms.uAgua=U.agua;s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute vec3 aPi;varying vec3 vPi;varying vec2 vMu;').replace('#include <begin_vertex>','#include <begin_vertex>\nvPi=aPi;vMu=position.xz;');
      s.uniforms.uRu=RU;s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vPi;varying vec2 vMu;uniform float uAgua;'+RUIDO).replace('#include <color_fragment>',`float bq=vPi.x,ib=floor(bq),fb=bq-ib,fw=fwidth(bq);
${TH.k3?`float q3=mod(ib,4.0);vec3 ck=q3<0.5?vec3(${K[0]}):q3>1.5&&q3<2.5?vec3(${K[2]}):vec3(${K[1]});`:`float ta=abs(fract(bq*0.5)-0.5)*2.0;vec3 ck=mix(vec3(${K[0]}),vec3(${K[1]}),smoothstep(0.5-fw,0.5+fw,ta));`}
float us=fz(vMu*2.3),gm=exp(-pow((vPi.y-0.35)/0.4,2.0))*0.5;diffuseColor.rgb=ck*mix(0.92,0.62,smoothstep(0.35,0.75,us));diffuseColor.rgb*=1.0-gm*(0.5+0.5*us);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.12,0.115,0.1),0.35*smoothstep(0.55,0.75,fz(vMu*9.0)));diffuseColor.rgb*=mix(1.0,0.6,uAgua);
float dz=fract(bq*4.0);diffuseColor.rgb*=mix(1.0,0.62+0.55*dz,clamp(1.0-fw*3.0,0.0,1.0)*smoothstep(0.15,0.3,vPi.y));`)
       .replace('#include <roughnessmap_fragment>','float roughnessFactor=mix(roughness,0.16,uAgua);');};m.customProgramCacheKey=()=>'piano'+K.join();m.side=T.DoubleSide;
    for(const sg of [-1,1]){const pos=[],ap=[],idx=[],L=pf.length;let pr=-1;for(let i=0;i<=n;i+=2){const j=i%n;if(!S.kerb[j]||!solo(...P(j,sg*(K0+6)),3)){pr=-1;continue;}const k=pos.length/3,fin=!S.kerb[(j+3)%n]||!S.kerb[(j-3+n)%n];for(const [a,y] of pf){const p=P(j,sg*(K0+a/M));pos.push(p[0],fin?0:y,p[1]);ap.push(i/7,a,0);}if(pr>=0)for(let q=0;q<L-1;q++)sg<0?idx.push(pr+q,k+q,pr+q+1,pr+q+1,k+q,k+q+1):idx.push(pr+q,pr+q+1,k+q,pr+q+1,k+q+1,k+q);pr=k;}
      if(idx.length){const q=geo(pos,idx,{aPi:[ap,3]});q.computeVertexNormals();const o=pon(new T.Mesh(q,m),-30);o.receiveShadow=true;}}}

  // ---- barreras: perfil extruido a lo largo de una lista de puntos por tramos ----
  const extr=(ok,off,pf,mat,o={})=>{const pos=[],uv=[],idx=[],L=pf.length,ps=o.paso||3;let pr=-1,sg=0;for(let i=0;i<=n;i+=ps){const j=i%n;const O=off(j);if(!ok(j)||!solo(...P(j,O),o.mg||6)){pr=-1;continue;}const s=Math.sign(O);if(pr>=0&&s!==sg)pr=-1;sg=s;const k=pos.length/3,d=(i>=n?C.len:C.cum[j])*M;pf.forEach(([a,y,v],q)=>{const p=P(j,O+s*a/M);pos.push(p[0],y,p[1]);uv.push(d/(o.lu||1),v!==undefined?v:q/(L-1));});
      if(pr>=0)for(let q=0;q<L-1;q++)s>0?idx.push(pr+q,pr+q+1,k+q,pr+q+1,k+q+1,k+q):idx.push(pr+q,k+q,pr+q+1,pr+q+1,k+q,k+q+1);pr=k;}
    if(!idx.length)return;const q=geo(pos,idx,{uv:[uv,2]});q.computeVertexNormals();const m=pon(new T.Mesh(q,mat));m.castShadow=!o.sin;m.receiveShadow=true;return m;};
  const postes=(ok,off,cada,gm,mat,y=0)=>{const l=[];let ac=1e9;for(let i=0;i<n;i++){ac+=C.len/n*M;if(!ok(i)||ac<cada)continue;const p=P(i,off(i));if(!solo(p[0],p[1],6))continue;ac=0;l.push({x:p[0],z:p[1],y,r:-C.ang[i]});}if(l.length)porZonas(l,160,q=>pon(instancias(gm,mat,q,{som:1})));};
  const acero=new T.MeshStandardMaterial({color:0xaab0b5,roughness:0.42,metalness:0.85,side:T.DoubleSide}),gris=matTinte({roughness:0.6,metalness:0.4}),W3=[];
  for(const y of [0.18,0.5,0.82]){W3.push([0.03,y-0.13],[-0.05,y-0.09],[-0.05,y-0.05],[0.02,y-0.012],[0.02,y+0.012],[-0.05,y+0.05],[-0.05,y+0.09],[0.03,y+0.13]);}
  // el carril de boxes y las gradas dejan hueco en el guardarraíl
  const libre=(sg)=>{const m=new Uint8Array(n);for(let i=0;i<n;i++){const d=dPit(i);if(sg===PI.side&&d<=PI.L+2)m[i]=1;}return m;},hu={1:libre(1),'-1':libre(-1)};
  const mh=r.hormigonM,muroH=new T.MeshStandardMaterial({map:r.hormigonC,normalMap:r.hormigonN,roughness:0.85,color:new T.Color(0.46/mh.r,0.46/mh.g,0.45/mh.b),side:T.DoubleSide});
  const vallaT=texLienzo(lienzo(128,128,(c)=>{c.clearRect(0,0,128,128);c.strokeStyle='rgba(190,196,202,.95)';c.lineWidth=2.2;c.beginPath();for(let k=0;k<=128;k+=16){c.moveTo(k,0);c.lineTo(k,128);c.moveTo(0,k);c.lineTo(128,k);}c.stroke();}),{rep:1,an:16});
  const reja=new T.MeshStandardMaterial({map:vallaT,transparent:true,alphaTest:0.02,side:T.DoubleSide,roughness:0.5,metalness:0.6,depthWrite:false}),pReja=caja(0.07,3.4,0.07,0,1.7,0,'#8f969d');
  const rejaA=(ok,off,h=3.3,y0=0)=>{const q=extr(ok,off,[[0,y0,y0/0.8],[0,h-0.5,(h-0.5)/0.8],[-0.45,h,h/0.8+0.1]],reja,{lu:0.8,sin:1});if(q){q.renderOrder=5;}postes(ok,off,4,pReja,gris);};
  for(const E of S.edges){const O=()=>E.sg*(hw+30),ok=j=>E.mask[j]&&!hu[E.sg][j];
    if(urb||TH.key==='ovalo'){extr(ok,O,[[-0.02,0],[0,1.0],[0.3,1.0],[0.32,0]].map((p,i)=>[p[0],p[1],[0,0.5,0.65,1.1][i]]),muroH,{lu:2});rejaA(ok,()=>E.sg*(hw+31.5),4);}
    else{extr(ok,O,W3,acero,{paso:6,sin:!alta});postes(ok,()=>E.sg*(hw+31),2,caja(0.09,1.0,0.12,0,0.5,0,'#7d848b'),gris);}}
  // neumáticos apilados tras la grava, con su cinta de color, y valla alta
  {const nt=texLienzo(lienzo(256,256,(c)=>{c.fillStyle='#0b0b0c';c.fillRect(0,0,256,256);for(let k=0;k<4;k++)for(let y=0;y<5;y++){const x0=k*64,y0=y*51.2,q=c.createLinearGradient(x0,0,x0+64,0);q.addColorStop(0,'#050506');q.addColorStop(0.3,'#3a3b3e');q.addColorStop(0.55,'#2a2b2d');q.addColorStop(1,'#040405');c.fillStyle=q;c.fillRect(x0+1,y0+3,62,45);c.fillStyle='rgba(0,0,0,.55)';c.fillRect(x0,y0+44,64,7);c.fillStyle='rgba(255,255,255,.07)';c.fillRect(x0+4,y0+8,56,3);}}),{rep:1}),mn=new T.MeshStandardMaterial({map:nt,roughness:0.85,side:T.DoubleSide}),mt=new T.MeshStandardMaterial({color:col(TH.tw),roughness:0.6,side:T.DoubleSide}),mb=new T.MeshStandardMaterial({color:0xe8e8e6,roughness:0.6,side:T.DoubleSide}),O=ou(K0+12+20+62);
    extr(gr,O,[[-0.5,0,0],[-0.5,1.05,1],[0.5,1.05,1.4],[0.5,0,2]],mn,{lu:2.4});extr(gr,O,[[-0.52,0.72],[-0.52,0.95]],mt,{sin:1});extr(gr,O,[[-0.52,0.42],[-0.52,0.62]],mb,{sin:1});
    rejaA(gr,ou(K0+19+20+62));}

  // ---- publicidad ----
  const pub=texLienzo(lienzo(2048,1536,(c)=>{MARCAS.forEach(([t,f,l],i)=>{const y=i*128;c.fillStyle=f;c.fillRect(0,y,2048,128);c.fillStyle=l;c.font='italic 800 92px "Barlow Condensed","Arial Narrow",Arial,sans-serif';c.textAlign='center';c.textBaseline='middle';const q=i===8?2:3;for(let k=0;k<q;k++)c.fillText(t,2048*(k+0.5)/q,y+68,2048/q-60);c.fillStyle='rgba(0,0,0,.18)';for(let k=1;k<4;k++)c.fillRect(k*512-1,y,2,128);});}),{an:16}),mPub=new T.MeshStandardMaterial({map:pub,roughness:0.55,side:T.DoubleSide});
  const banda=(pts,y0,y1,it)=>{const pos=[],uv=[],idx=[];let L=0,k=0;for(let i=0;i<pts.length;i++){if(i)L+=Math.hypot(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1]);const u=L/12.5,v=1-(it%MARCAS.length)*(1/12);pos.push(pts[i][0],y0,pts[i][1],pts[i][0],y1,pts[i][1]);uv.push(u,v-1/12+0.001,u,v-0.001);if(i)idx.push(k-2,k-1,k,k-1,k+1,k);k+=2;}return [pos,uv,idx];};
  const PB2={pos:[],uv:[],idx:[]},mete=([p,u,x],inv)=>{const k=PB2.pos.length/3;PB2.pos.push(...p);if(inv)for(let i=0;i<u.length;i+=2)u[i]=-u[i];PB2.uv.push(...u);PB2.idx.push(...x.map(q=>q+k));};pub.wrapS=T.RepeatWrapping;
  {let it=0;const run=(ok,off,y0,y1,pr)=>{let i=0;while(i<n){if(!ok(i)){i++;continue;}const L=44+(az()*2|0)*44;let j=i;const pts=[];while(j<n&&j<i+L&&ok(j)&&Math.sign(off(j))===Math.sign(off(i))){if((j-i)%4===0){const p=P(j,off(j));if(!solo(p[0],p[1],6))break;pts.push(p);}j++;}if(pts.length>8&&az()<pr)mete(banda(pts,y0,y1,it++),off(i)<0?0:1);i=j+4;}};
    for(const E of S.edges){const ok=j=>E.mask[j]&&!hu[E.sg][j];urb||TH.key==='ovalo'?run(ok,()=>E.sg*(hw+29.7),0.12,0.92,0.75):run(ok,()=>E.sg*(hw+33),0.95,1.75,0.3);}
    run(gr,ou(K0+12+20+62+5),1.1,2.0,0.6);}

  // ---- piezas: gradas con público, boxes, árboles… ----
  const conM=(k,o={})=>new T.MeshStandardMaterial({map:r[k+'c'],normalMap:r[k+'n'],roughnessMap:r[k+'r'],roughness:1,metalness:0.1,side:T.DoubleSide,...o});
  const modelo=(k,l,mat)=>{const q=r[k],h=l.map(e=>e),im=new T.InstancedMesh(q.g,mat,h.length),a=new T.Matrix4(),sc=new T.Vector3();h.forEach((e,i)=>{a.compose(new T.Vector3(e.x,-q.b.min.y*(e.sy||e.s),e.z),new T.Quaternion().setFromAxisAngle(new T.Vector3(0,1,0),e.r),sc.set(e.s,e.sy||e.s,e.s));im.setMatrixAt(i,a.multiply(q.m));});im.castShadow=im.receiveShadow=true;im.computeBoundingSphere();return pon(im);};
  const gradas=[],sA=st?C.cum[st.ia]:0,L2=(x,y)=>res.at(sA+x,y),aL=x=>G.sample(C,(sA+x+C.len)%C.len).a;if(st)st.xs=((C.len-sA)%C.len+C.len)%C.len;
  for(const t of S.stands){const N=Math.max(1,Math.round(t.L*M/20)),w=t.L*M/N;for(let i=0;i<N;i++){const o=(i+0.5)*w-t.L*M/2;gradas.push({x:t.x*M+Math.cos(t.th)*o-Math.sin(t.th)*4.4,z:t.y*M+Math.sin(t.th)*o+Math.cos(t.th)*4.4,r:Math.atan2(Math.sin(t.th),-Math.cos(t.th)),s:w/1.9});}}
  const pantallas=[];
  if(st){const X0=64,X1=st.L-64,N=Math.max(1,Math.round((X1-X0)*M/24)),w=(X1-X0)*M/N;for(let i=0;i<N;i++){const p=L2(X0+(i+0.5)*w/M,-hw-38-5.4/M);gradas.push({x:p[0],z:p[1],r:Math.atan2(-Math.sin(aL(X0+(i+0.5)*w/M)),Math.cos(aL(X0+(i+0.5)*w/M))),s:w/1.9});}for(let i=gradas.length-1;i>=0;i--){const e=gradas[i];if(!solo(e.x,e.z,40))gradas.splice(i,1);}}
  if(gradas.length){const mt=conM('tribuna');
    // desde arriba la cubierta taparía al público: se quitan los triángulos del techo
    if(!r.tribuna.abierta){const q=r.tribuna,v=new T.Vector3(),a=q.g.attributes.position,ix=q.g.index.array,ii=[],h=[];for(let i=0;i<a.count;i++)h.push(v.fromBufferAttribute(a,i).applyMatrix4(q.m).y);for(let i=0;i<ix.length;i+=3)if((h[ix[i]]+h[ix[i+1]]+h[ix[i+2]])/3<0.09)ii.push(ix[i],ix[i+1],ix[i+2]);q.g=q.g.clone();q.g.setIndex(ii);q.abierta=1;}
    porZonas(gradas,220,l=>modelo('tribuna',l,mt));
    const cam=['#8f2a26','#c9c9c6','#2c3f70','#b0954a','#26272b','#3a5a45','#a5623a','#8296ab','#6d3a4c','#5d6068','#b5ab97','#d6d5d0','#33363d','#7a7d84'],pe=une([cil(0.17,0.21,0.5,6,0,0.72,0,'#fff',1,0.7),caja(0.34,0.15,0.4,0,0.44,0.14,'#232833'),bola(0.115,6,4,0,1.09,0.01,'#b98465'),bola(0.12,6,3,0,1.13,-0.03,'#241a13')]);
    const mp=matTinte({roughness:0.9},function gente(s){s.uniforms.uT=U.t;s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nuniform float uT;').replace('#include <begin_vertex>','#include <begin_vertex>\nfloat fi=float(gl_InstanceID)*1.7;transformed.y+=max(0.0,sin(uT*(2.0+fract(fi)*2.0)+fi))*0.09*step(0.6,fract(fi*0.37));transformed.x+=sin(uT*1.3+fi)*0.02;');});
    for(const e of gradas){const l=[],cols=Math.floor(1.76*e.s/(alta?0.62:0.95)),co=Math.cos(e.r),si=Math.sin(e.r),b=r.tribuna.b;for(let q=0;q<10;q++)for(let c=0;c<cols;c++){if(az()>0.84)continue;const fz=0.285-q*0.0495,fy=-0.21+(0.30-fz)*0.485,fx=-0.88+(c+0.5)*1.76/cols+(az()-0.5)*0.008,X=fx*e.s,Z=fz*e.s;l.push({x:e.x+X*co+Z*si,z:e.z-X*si+Z*co,y:(fy-b.min.y)*e.s-0.45,r:e.r+(az()-0.5)*0.5,s:0.92+az()*0.16,c:cam[(az()*cam.length)|0],l:0.6+az()*0.5});}pon(instancias(pe,mp,l));}}

  // recta de meta: muro de boxes, edificio, camiones, aparcamiento y pórtico
  const plancha=(l,w,ra,y0,y1,be,x,c,t)=>{const h=new T.Shape(),a=l/2-ra,b=w/2-ra;h.moveTo(-a,-w/2);h.lineTo(a,-w/2);h.quadraticCurveTo(l/2,-w/2,l/2,-b);h.lineTo(l/2,b);h.quadraticCurveTo(l/2,w/2,a,w/2);h.lineTo(-a,w/2);h.quadraticCurveTo(-l/2,w/2,-l/2,b);h.lineTo(-l/2,-b);h.quadraticCurveTo(-l/2,-w/2,-a,-w/2);const g=new T.ExtrudeGeometry(h,{depth:Math.max(0.01,y1-y0-be),bevelEnabled:true,bevelThickness:be,bevelSize:be,bevelOffset:-be,bevelSegments:2,curveSegments:3});g.rotateX(-Math.PI/2);g.translate(x,y0,0);return pinta(g,c,t);},
   coche=une([plancha(4.4,1.8,0.45,0.28,0.88,0.12,0,'#fff',1),plancha(2.55,1.56,0.35,0.86,1.28,0.26,-0.2,'#0c1116',0),plancha(1.45,1.3,0.25,1.2,1.4,0.1,-0.28,'#fff',1),caja(0.05,0.03,1.4,1.28,0.9,0,'#15181b'),caja(0.12,0.1,0.35,2.12,0.72,0.62,'#e8eef2'),caja(0.12,0.1,0.35,2.12,0.72,-0.62,'#e8eef2'),caja(0.1,0.1,0.35,-2.14,0.76,0.62,'#a01512'),caja(0.1,0.1,0.35,-2.14,0.76,-0.62,'#a01512'),caja(0.16,0.12,0.18,0.62,0.98,0.98,'#fff',1),caja(0.16,0.12,0.18,0.62,0.98,-0.98,'#fff',1)]),mCo=matTinte({roughness:0.24,metalness:0.2}),CC=['#c8ccd2','#1b1d21','#8a1f1a','#2a4a86','#e8e8ea','#55595f','#b9b29a','#31553a'],aparc=[];
  const camion=une([caja(8.2,2.9,2.45,-1.2,2.0,0,'#fff',1),caja(1.9,2.6,2.4,4.2,1.75,0,'#fff',1),caja(0.06,1.0,2.1,5.17,2.3,0,'#10161c'),caja(10,0.5,2,0,0.6,0,'#1a1b1e'),...[-4.4,-3.2,3.9].flatMap(x=>[1,-1].map(z=>{const c=new T.CylinderGeometry(0.5,0.5,0.4,12);c.rotateX(Math.PI/2);c.translate(x,0.5,z);return pinta(c,'#0b0b0c');}))]);
  if(st){const muro=[[Rr*0.75+0,PI.L-Rr*0.75]],L=st.L,cj=(x,y,w,d,h,c,yy=0,e)=>{const p=L2(x+w/2,y+d/2);return {x:p[0],z:p[1],y:yy+h/2,sx:w*M,sy:h,sz:d*M,r:-aL(x+w/2),c,...e};},largo=(x,y,w,...q)=>{const N=Math.ceil(w/40),v=w/N;return Array.from({length:N},(_,i)=>cj(x+i*v-0.6,y,v+1.2,...q));},B=[],hor=[];
    // muro de boxes (blanco, con publicidad) y muro bajo la tribuna con su valla
    B.push(...largo(Rr*0.72+8,hw+10,L-16-Rr*1.44,3.4,1.05,'#dfe1e3'));{const p=[],q=[];for(let x=Rr*0.72+8;x<L-8-Rr*0.72;x+=20)p.push(L2(x,hw+9.8));mete(banda(p,0.12,0.95,3),1);}
    B.push(...largo(0,-hw-18,L,2.6,1.0,'#d4d6d8'));for(let x=10,k=0;x<L-90;x+=92,k++){const p=[];for(let q=0;q<=88;q+=22)p.push(L2(x+q,-hw-15.2));mete(banda(p,0.1,0.92,k),0);}
    const rp=[],ru=[],ri=[];for(let x=0,k=0;x<=L;x+=20,k++){const p=L2(x,-hw-18.5);rp.push(p[0],1,p[1],p[0],3.8,p[1]);ru.push(x*M/0.8,0,x*M/0.8,3.5);if(k)ri.push(k*2-2,k*2,k*2-1,k*2,k*2+1,k*2-1);}const q=geo(rp,ri,{uv:[ru,2]});q.computeVertexNormals();pon(new T.Mesh(q,reja),5);
    const ps=[];for(let x=0;x<=L;x+=28){const p=L2(x,-hw-18.5);ps.push({x:p[0],z:p[1],y:0.4});}pon(instancias(pReja,gris,ps,{som:1}));
    // explanadas
    const llano=(x,y,w,d,k,ord,c)=>{const v=[],ii=[],N=Math.ceil(w/30);for(let k=0;k<=N;k++){v.push(L2(x+w*k/N,y),L2(x+w*k/N,y+d));if(k){const a=k*2-2;ii.push(a,a+1,a+2,a+2,a+1,a+3);}}S0(geo(v.flatMap(p=>[p[0],0,p[1]]),ii,{normal:[v.flatMap(()=>[0,1,0]),3],uv:[v.flat(),2],aPis:[v.flatMap(()=>[0,0]),2]}),suelo(k,ord,{tam:3.5,gris:'0.85',c:gris1(k,c),man:0.18}));};
    llano(-20,hw+46,L+40,170,'escapatoria',-62,0.17);llano(-20,-hw-196,L+40,182,'escapatoria',-62,0.17);llano(Rr*0.8,hw+13,L-16-Rr*1.6,46,'asfalto',-61,0.085);
    // edificio
    const X0=90,X1=L-90,N=Math.max(1,Math.round((X1-X0)*M/40)),w=(X1-X0)*M/N,bx=[];for(let i=0;i<N;i++){const s=w/1.9,p=L2(X0+(i+0.5)*w/M,hw+59+0.232*s/M);const a=aL(X0+(i+0.5)*w/M);if(solo(p[0],p[1],40))bx.push({x:p[0],z:p[1],s,r:Math.atan2(Math.sin(a),-Math.cos(a))});}modelo('boxes',bx,conM('boxes',{roughness:0.9,envMapIntensity:1.5}));
    // interior de los garajes: fondo oscuro con el color de cada equipo, luz y rótulo encima
    G.CARS.forEach((t,i)=>{const b=PI.box[i%PI.box.length]+8;B.push(cj(b-17,hw+58.4,34,0.8,0.55,t.col,2.75),cj(b-17,hw+58.2,34,0.6,0.09,t.c2||'#fff',2.75));});
    // torre de control
    {const x=st.xs-28;B.push(cj(x,hw+62,40,34,17,'#c9ced4'),cj(x-3,hw+58,46,40,0.5,'#e8eaec',17));for(let k=0;k<4;k++)B.push(cj(x-0.8,hw+61,41.6,35.5,1.5,'#16222e',4+k*3.4));}
    porZonas(B,1e6,l=>pon(instancias(caja(1,1,1,0,0,0,'#fff',1),matTinte({roughness:0.55}),l,{som:1})));
    const ca=[];for(let x=100;x<L-120;x+=26){if(az()<0.15)continue;const p=L2(x,hw+160);ca.push({x:p[0],z:p[1],r:-aL(x)+Math.PI/2,c:G.CARS[(az()*G.CARS.length)|0].col});}pon(instancias(camion,matTinte({roughness:0.35,metalness:0.1}),ca,{som:1}));
    for(const [y,a] of [[-hw-180,1],[-hw-146,-1],[hw+206,1]])for(let x=52;x<L-50;x+=18){if(az()<0.25)continue;const p=L2(x,y);let li=1;for(let i=0;i<n&&li;i+=6)if(Math.hypot(C.x[i]*M-p[0],C.y[i]*M-p[1])<(hw+110)*M)li=0;if(!li)continue;aparc.push({x:p[0],z:p[1],r:-aL(x)+a*Math.PI/2,c:CC[(az()*8)|0]});}
    // pórtico con semáforos, mirando a la parrilla
    const gx=st.xs+20,PG=[],ag=aL(gx);for(const y of [-hw-14,hw+7]){PG.push(cj(gx,y,4,4,6.6,'#3a4048'));}PG.push(cj(gx,-hw-14,3.4,2*hw+25,0.9,'#22262c',5.7),cj(gx-0.4,-hw*0.62,3.4,hw*1.24,1.25,'#0d0e10',4.6));pon(instancias(caja(1,1,1,0,0,0,'#fff',1),matTinte({roughness:0.5,metalness:0.3}),PG,{som:1}));
    const ro=texLienzo(lienzo(2048,96,(c)=>{c.fillStyle='#101215';c.fillRect(0,0,2048,96);c.fillStyle=TH.ac==='#16181c'?'#c8102e':TH.ac;c.fillRect(0,88,2048,8);c.fillStyle='#fff';c.font='italic 800 70px "Barlow Condensed","Arial Narrow",Arial,sans-serif';c.textAlign='center';c.textBaseline='middle';c.fillText('MOTORSPORT DRIVER        '+String(G.nombre).toUpperCase()+'        MOTORSPORT DRIVER',1024,46,1700);emblema(c,84,44,72);emblema(c,1964,44,72);})),cp=L2(gx-1,-1.5),pl=new T.Mesh(new T.PlaneGeometry((2*hw+20)*M,0.85),new T.MeshStandardMaterial({map:ro,roughness:0.5,emissive:0xffffff,emissiveMap:ro,emissiveIntensity:0.25}));pl.position.set(cp[0],6.15,cp[1]);pl.rotation.y=Math.atan2(-Math.cos(ag),-Math.sin(ag));pon(pl);
    res.luces=[];for(let i=0;i<5;i++)for(let k=0;k<2;k++){const p=L2(gx-1.2,(i-2)*hw*0.23),m=new T.Mesh(new T.CircleGeometry(0.2,20),new T.MeshBasicMaterial({color:0x180403}));m.position.set(p[0],4.95+k*0.52,p[1]);m.rotation.y=pl.rotation.y;pon(m);m.userData.i=i;res.luces.push(m);}}
  else{// sin recta con edificio: carpas de cada equipo, su furgoneta y los semáforos en un poste
    const cono=new T.ConeGeometry(0.7071,1,4,1);cono.rotateY(Math.PI/4);cono.translate(0,0.5,0);const at=res.at,lista=[],post=[],fur=[],q=(d,l)=>at(sE+d,PI.side*l);
    G.CARS.forEach((t,i)=>{const b=PI.box[i%PI.box.length],p=q(b,PI.PB+28),a=G.sample(C,(sE+b)%C.len).a;lista.push({x:p[0],z:p[1],y:2.3,r:-a,sx:4.7,sy:1.1,sz:3.1,c:t.col});for(const [u,v] of [[-15,14],[15,14],[-15,34],[15,34]]){const e=q(b+u,PI.PB+v+4);post.push({x:e[0],z:e[1]});}if((PI.pad||0)>=48||PI.pad==null){const e=q(b,PI.PB+50);fur.push({x:e[0],z:e[1],r:-a,s:0.52,c:i%3?'#eceef0':t.col});}});
    pon(instancias(pinta(cono.toNonIndexed(),'#fff',1),matTinte({roughness:0.7,side:T.DoubleSide,flatShading:true}),lista,{som:1}));pon(instancias(caja(0.06,2.3,0.06,0,1.15,0,'#d5d8dc'),gris,post,{som:1}));pon(instancias(camion,matTinte({roughness:0.35}),fur,{som:1}));
    const s0=24,pA=at(s0,-hw-12),pB=at(s0,hw+6),an=G.sample(C,s0).a,PG=[pA,pB].map(p=>({x:p[0],z:p[1],y:2.6,sx:0.3,sy:5.2,sz:0.3,c:'#3a4048'}));PG.push({x:(pA[0]+pB[0])/2,z:(pA[1]+pB[1])/2,y:5,sx:0.35,sy:0.8,sz:Math.hypot(pA[0]-pB[0],pA[1]-pB[1]),r:-an,c:'#15171a'});pon(instancias(caja(1,1,1,0,0,0,'#fff',1),matTinte({roughness:0.5}),PG,{som:1}));
    const mu=[];for(let d=Rr+6;d<PI.L-Rr-6;d+=14){const p=q(d+7,PI.P-12),a=G.sample(C,(sE+d+7)%C.len).a;mu.push({x:p[0],z:p[1],y:0.4,sx:2.02,sy:0.8,sz:0.35,r:-a,c:((d/14)|0)%2?'#c8102e':'#e6e8ea'});}pon(instancias(caja(1,1,1,0,0,0,'#fff',1),matTinte(),mu,{som:1}));
    res.luces=[];const ry=Math.atan2(-Math.cos(an),-Math.sin(an));for(let i=0;i<5;i++){const p=at(s0-1.6,(i-2)*hw*0.25),m=new T.Mesh(new T.CircleGeometry(0.22,20),new T.MeshBasicMaterial({color:0x180403}));m.position.set(p[0],5,p[1]);m.rotation.y=ry;m.userData.i=i;pon(m);res.luces.push(m);}}
  if(PB2.idx.length){const q=geo(PB2.pos,PB2.idx,{uv:[PB2.uv,2]});q.computeVertexNormals();const o=pon(new T.Mesh(q,mPub));o.castShadow=o.receiveShadow=true;}
  // puestos de comisarios
  if(S.posts.length)pon(instancias(une([caja(1.5,0.1,1.5,0,1.3,0,'#6b7076'),caja(1.5,1.0,0.06,0,1.8,-0.72,'#e8842a'),caja(1.5,1.0,0.06,0,1.8,0.72,'#e8842a'),caja(0.06,1.0,1.5,-0.72,1.8,0,'#e8842a'),caja(1.6,0.08,1.6,0,3.3,0,'#f0f0ee'),...[[-.7,-.7],[.7,-.7],[-.7,.7],[.7,.7]].map(([x,z])=>caja(0.07,3.3,0.07,x,1.65,z,'#8f969d'))]),gris,S.posts.map(p=>({x:p[0]*M,z:p[1]*M,r:-p[2]})),{som:1}));

  // ---- ciudad, casas, naves y aparcamientos en sus parcelas ----
  {const ed=[],ca=[],na=[],bil=(p,u,v)=>[((p[0]*(1-u)+p[2]*u)*(1-v)+(p[6]*(1-u)+p[4]*u)*v)*M,((p[1]*(1-u)+p[3]*u)*(1-v)+(p[7]*(1-u)+p[5]*u)*v)*M],cu=['#cfc4b2','#d9d3c8','#b9a48c','#c9ccd0','#a9adb3','#dcd8ce','#b98a6c'],cs2=['#e6e0d4','#d8cdb8','#efece4','#c9b79c','#dfe0de'];
    const fl=S.fields.slice().sort((a,b)=>dist(a)-dist(b));function dist(f){return Math.hypot(f.cx*M-cx,f.cy*M-cz);}
    for(const f of fl){const z=f.k[0],p=f.p;if(!'usip'.includes(z))continue;const lx=Math.hypot(p[2]-p[0],p[3]-p[1])*M,ly=Math.hypot(p[6]-p[0],p[7]-p[1])*M,ry=-Math.atan2(p[3]-p[1],p[2]-p[0]),c=z==='u'?19:z==='s'?17:z==='i'?44:5.4,nx=Math.max(1,Math.floor(lx/c)),ny=Math.max(1,Math.floor(ly/(z==='p'?9:c)));
      if(z==='p'){if(aparc.length>(alta?750:350))continue;for(let i=0;i<nx*2;i++)for(let j=0;j<ny;j++)if(az()<0.5){const q=bil(p,(i+0.5)/(nx*2),(j+0.5)/ny);aparc.push({x:q[0],z:q[1],r:ry+Math.PI/2,c:CC[(az()*8)|0]});}continue;}
      if(ed.length+ca.length+na.length>(alta?2600:1200))break;
      for(let i=0;i<nx;i++)for(let j=0;j<ny;j++){if(az()<0.12)continue;const q=bil(p,(i+0.5)/nx,(j+0.5)/ny),e={x:q[0],z:q[1],r:ry};
        if(z==='u'){const h=(3+(az()*az()*(f.k[1]==='1'?16:8)|0))*3.1;ed.push({...e,y:h/2,sx:lx/nx*(0.6+az()*0.25),sy:h,sz:ly/ny*(0.6+az()*0.25),c:cu[(az()*7)|0]});}
        else if(z==='s')ca.push({...e,r:ry+(az()<0.5?Math.PI/2:0),sx:9+az()*4,sy:3.2+az()*2.6,sz:7+az()*2,c:cs2[(az()*5)|0]});
        else{const h=6+az()*5;na.push({...e,y:h/2,sx:lx/nx*0.75,sy:h,sz:ly/ny*0.6,c:['#d4d7da','#b9c2cb','#c9b9a0','#9fb0bf','#e2e0d8'][(az()*5)|0]});}}}
    const vent=(cw,ch,naves)=>matTinte({roughness:0.8},function facha(s){s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vL,vNl,vEs;varying float vIe;').replace('#include <begin_vertex>','#include <begin_vertex>\nvec3 es=vec3(length(instanceMatrix[0].xyz),length(instanceMatrix[1].xyz),length(instanceMatrix[2].xyz));vEs=es;vL=(position+vec3(0.5,0.5,0.5))*es;vNl=normal;vIe=float(gl_InstanceID);');
      s.uniforms.uRu=RU;s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vL,vNl,vEs;varying float vIe;float vVi=0.0,vId;'+RUIDO).replace('#include <color_fragment>',`#include <color_fragment>
vId=floor(vIe+0.5);
if(abs(vNl.y)<0.5){vec2 q=vec2(abs(vNl.x)>0.5?vL.z:vL.x,vL.y)/vec2(${cw.toFixed(1)},${ch.toFixed(1)}),c=floor(q),f=fract(q),w=fwidth(q);float lod=clamp(1.3-max(w.x,w.y)*1.6,0.0,1.0);
vVi=smoothstep(0.2-w.x,0.2+w.x,f.x)*(1.0-smoothstep(0.8-w.x,0.8+w.x,f.x))*smoothstep(0.28-w.y,0.28+w.y,f.y)*(1.0-smoothstep(0.82-w.y,0.82+w.y,f.y));vVi=mix(0.33,vVi,lod)*${naves?'step(1.0,c.y)*0.0':'1.0'};
diffuseColor.rgb*=0.85+0.2*vz(vL.xy*0.5+vId);diffuseColor.rgb=mix(diffuseColor.rgb,mix(vec3(0.03,0.045,0.06),vec3(0.2,0.19,0.17),step(0.72,hz(c+vId))*0.6),vVi);${naves?'diffuseColor.rgb*=mix(0.93,0.8+0.26*step(0.3,fract(q.x*8.0)),lod);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.06,0.07,0.08),step(0.55,q.y)*step(q.y,0.9)*step(0.3,hz(vec2(c.x,vId))));':''}}else{vec2 e=vEs.xz,q=vL.xz,b=min(q,e-q);float bo=min(b.x,b.y),w=fwidth(q.x)+0.02;diffuseColor.rgb=mix(diffuseColor.rgb,${naves?'diffuseColor.rgb':'mix(vec3(0.30,0.29,0.28),mix(vec3(0.42,0.40,0.37),vec3(0.34,0.17,0.11),step(0.72,hz(vec2(vId,4.0)))),step(0.35,hz(vec2(vId,1.0))))'},0.85)*${naves?'0.75':'1.0'};
diffuseColor.rgb*=0.72+0.5*fz(q*0.5+vId*3.0);diffuseColor.rgb*=0.88+0.2*vz(q*3.0);
float pe=1.0-smoothstep(0.42-w,0.42+w,bo);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.55,0.54,0.51),pe*0.8);diffuseColor.rgb*=1.0-0.45*(1.0-pe)*(1.0-smoothstep(0.42,1.0,bo));
${naves?`float ch=abs(fract(q.x/1.1)-0.5)*2.0;diffuseColor.rgb*=mix(0.93,0.84+0.2*ch,clamp(1.2-w*1.5,0.0,1.0));float cl=step(0.5,fract(q.x/9.0))*step(abs(fract(q.x/9.0)-0.75),0.08)*step(0.18,q.y/e.y)*step(q.y/e.y,0.82);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(0.5,0.56,0.6),cl*0.7);`
:`vec2 g=q/vec2(4.6,4.1),c=floor(g),f=(fract(g)-0.5)*vec2(4.6,4.1);float hh=hz(c+vId*1.7);vec2 tm=hh>0.86?vec2(1.1,0.9):hh>0.66?vec2(0.5,0.42):vec2(-1.0),d=abs(f)-tm;float ap=(1.0-smoothstep(-w,w,max(d.x,d.y)))*step(1.4,bo-0.2);vec2 ds=abs(f-vec2(0.35,0.35))-tm;float so=(1.0-smoothstep(-w,0.25,max(ds.x,ds.y)))*step(1.4,bo-0.2)*step(0.0,tm.x);diffuseColor.rgb*=1.0-0.5*so;diffuseColor.rgb=mix(diffuseColor.rgb,mix(vec3(0.5,0.51,0.52),vec3(0.2,0.22,0.24),step(0.45,length(f)*step(0.86,hh)<0.5?1.0:0.0)),ap);`}}`).replace('#include <roughnessmap_fragment>','float roughnessFactor=mix(roughness,0.12,vVi);');});
    const cubo=caja(1,1,1,0,0,0,'#fff',1),mE=vent(2.9,3.1,0),mN=vent(5,4,1);mE.customProgramCacheKey=()=>'fa1';mN.customProgramCacheKey=()=>'fa2';porZonas(ed,400,l=>pon(instancias(cubo,mE,l,{som:1})));porZonas(na,500,l=>pon(instancias(cubo,mN,l,{som:1})));
    if(ca.length){const te=geo([-.56,1,-.58,.56,1,-.58,.56,1.55,0,-.56,1.55,0,-.56,1,.58,.56,1,.58,-.5,1,-.5,-.5,1.5,0,-.5,1,.5,.5,1,-.5,.5,1.5,0,.5,1,.5],[0,3,1,1,3,2,4,5,3,3,5,2,6,8,7,9,10,11],{uv:[new Array(24).fill(0),2]}),tj=te.toNonIndexed();tj.computeVertexNormals();pinta(tj,'#6f4030');const mCa=matTinte({side:T.DoubleSide,roughness:0.85},function teja(s){s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vL;varying float vIe,vTe;').replace('#include <begin_vertex>','#include <begin_vertex>\nvL=position*vec3(length(instanceMatrix[0].xyz),1.0,length(instanceMatrix[2].xyz));vIe=float(gl_InstanceID);vTe=step(0.99,position.y)*step(0.2,abs(normal.y))*step(abs(normal.y),0.98);');s.uniforms.uRu=RU;s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vL;varying float vIe,vTe;'+RUIDO).replace('#include <color_fragment>','#include <color_fragment>\nfloat vId=floor(vIe+0.5);if(vTe>0.5){float w=fwidth(vL.x)*3.0,t=hz(vec2(vId,2.0));diffuseColor.rgb=mix(diffuseColor.rgb,t>0.7?vec3(0.13,0.12,0.12):vec3(0.24,0.13,0.08),0.6)*(0.65+0.6*fz(vL.xz*0.9+vId));float o=0.5+0.5*sin(vL.x*20.0);diffuseColor.rgb*=mix(1.0,0.6+0.7*o,clamp(1.0-w,0.0,1.0));diffuseColor.rgb*=1.0-0.35*smoothstep(0.75,0.95,fract(vL.z*2.6))*clamp(1.0-w,0.0,1.0);diffuseColor.rgb*=1.0-0.4*smoothstep(0.25,0.0,abs(vL.z))*0.5;}');});const casa=une([caja(1,1,1,0,0.5,0,'#fff',1),caja(0.14,0.3,1.01,-0.25,0.45,0,'#1c2530'),caja(0.14,0.3,1.01,0.25,0.45,0,'#1c2530'),caja(1.01,0.3,0.16,0,0.45,0.1,'#1c2530'),tj]);porZonas(ca,400,l=>pon(instancias(casa,mCa,l,{som:1})));}
    if(aparc.length)porZonas(aparc,220,l=>pon(instancias(coche,mCo,l,{som:1})));}

  // ---- árboles: tres planos cruzados con foto real; palmeras con geometría ----
  {const tip={arbol:[],pino:[],pinonero:[]},pal=[],CT={arbol:[1.06],pino:[0.78],pinonero:[1.0]},ord=S.trees.slice().sort((a,b)=>a[4]-b[4]);
    for(const t of ord.slice(0,alta?9000:4500)){const d=t[2]*M,x=t[0]*M,z=t[1]*M,q=az();if(t[3]===5){pal.push({x,z,r:q*6.3,s:0.8+az()*0.5});continue;}const k=t[3]===3?'pino':t[3]===4?'pinonero':'arbol',e=CT[k],w=d*e[0]*(0.85+az()*0.3),l=0.72+az()*0.45,c=t[3]===6?new T.Color(l*0.95,l*0.98,l*1.0):new T.Color(l*(0.9+az()*0.2),l,l*0.9);tip[k].push({x,z,r:q*6.3,sx:w,sz:w,sy:w*(0.85+az()*0.2),c});}
    // cada árbol es su copa real vista desde arriba: color y relieve calculados del modelo original sobre una malla con la altura de las ramas
    for(const k in tip){if(!tip[k].length)continue;const Q=r.copas[k],pa=alta?2:3,L=(Q.n-1)/pa+1,ps=[],uu=[],ix=[];for(let j=0;j<L;j++)for(let i=0;i<L;i++){const u=i/(L-1),v=j/(L-1);ps.push(u-0.5,0.62+0.26*Q.h[j*pa*Q.n+i*pa],v-0.5);uu.push(u,v);if(i&&j){const a=(j-1)*L+i-1,b=a+L;ix.push(a,b,a+1,a+1,b,b+1);}}
      for(const e of tip[k])e.sy*=Q.alto;const q=geo(ps,ix,{uv:[uu,2]});q.computeVertexNormals();
      const m=new T.MeshStandardMaterial({map:r[k],alphaTest:0.45,roughness:0.9,envMapIntensity:0.85,side:T.DoubleSide});m.onBeforeCompile=s=>{s.uniforms.uNm={value:r[k+'N']};
        s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec2 vGi;varying float vId;').replace('#include <begin_vertex>','#include <begin_vertex>\nvGi=normalize(instanceMatrix[0].xz);vId=fract(float(gl_InstanceID)*0.618);');
        s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec2 vGi;varying float vId;uniform sampler2D uNm;').replace('#include <map_fragment>','#include <map_fragment>\ndiffuseColor.a*=1.0+clamp(length(fwidth(vMapUv))*14.0,0.0,1.0);diffuseColor.rgb*=mix(vec3(1.0),vec3(1.28,1.08,0.8),vId*0.6);')
         .replace('#include <normal_fragment_maps>','{vec3 n=texture2D(uNm,vMapUv).xyz*2.0-1.0;n=vec3(n.x,n.z,-n.y);normal=normalize(mat3(viewMatrix)*vec3(vGi.x*n.x-vGi.y*n.z,n.y,vGi.y*n.x+vGi.x*n.z));}');};
      m.customProgramCacheKey=()=>'copa';m.shadowSide=T.DoubleSide;const md=new T.MeshDepthMaterial({depthPacking:T.RGBADepthPacking,map:r[k],alphaTest:0.4,side:T.DoubleSide});
      porZonas(tip[k],alta?90:120,l=>{const o=pon(instancias(q,m,l,{som:1}));o.customDepthMaterial=md;});if(!res.setos&&res.arbustos&&res.arbustos.length){res.setos=1;for(const e of res.arbustos)e.sy*=Q.alto;porZonas(res.arbustos,90,l=>{const o=pon(instancias(q,m,l,{som:1}),-94);o.customDepthMaterial=md;});}}
    // sombra blanda bajo las copas
    const so=[];for(const k in tip)for(const e of tip[k])so.push({x:e.x-0,z:e.z,s:e.sx*0.95});if(so.length){const d=new T.CircleGeometry(0.62,14);d.rotateX(-Math.PI/2);const m=mezcla(capa(new T.MeshBasicMaterial({color:0x0a1005,fog:true}),-35));m.onBeforeCompile=s=>{s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying float vR;').replace('#include <begin_vertex>','#include <begin_vertex>\nvR=length(position.xz)/0.62;');s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying float vR;').replace('#include <color_fragment>','diffuseColor.a*=0.45*(1.0-vR*vR);');};porZonas(so,220,l=>{pon(instancias(d,m,l,{rec:0}),-35);});}
    if(pal.length){const tr=new T.CylinderGeometry(0.13,0.24,7,7,4);tr.translate(0,3.5,0);const a=tr.attributes.position;for(let i=0;i<a.count;i++){const y=a.getY(i)/7;a.setX(i,a.getX(i)+y*y*0.7);}const ho=[pinta(tr,'#6d5a44')];
      const NF=alta?22:16;for(let k=0;k<NF;k++){const an=k*2.399,el=0.62-(k/NF)*1.0,L=2.7+0.5*((k*5)%4)/3,ce=Math.cos(el*0.6),cx=Math.cos(an),cz2=Math.sin(an),pp=[],ii=[],H=11,p0=t=>[0.7+cx*t*L*ce,7+Math.sin(el)*t*L-t*t*1.75,cz2*t*L*ce];
        for(let q=0;q<H;q++){const t=0.10+q/H*0.88,a=p0(t),b=p0(Math.min(1,t+0.085)),w=0.62*Math.sin(Math.min(1,t*0.95+0.16)*Math.PI*0.9)+0.12,av=0.30;for(const s of [1,-1]){const c=pp.length/3;pp.push(...a,...b,a[0]-cz2*w*s+cx*av,a[1]-w*0.42,a[2]+cx*w*s+cz2*av);s>0?ii.push(c,c+1,c+2):ii.push(c,c+2,c+1);}}
        const gg=geo(pp,ii,{uv:[new Array(pp.length/3*2).fill(0),2]});gg.computeVertexNormals();ho.push(pinta(gg,['#3f5c24','#557333','#4a6a2c','#6d8440'][k>NF*0.8?3:k%3]));}
      const gp=une(ho),mp=matTinte({side:T.DoubleSide,roughness:0.8});porZonas(pal,200,l=>pon(instancias(gp,mp,l,{som:1})));}}

  // ---- relieve a lo lejos ----
  {const R1=ext*1.45+260,seg=140,an=9,pos=[],cc=[],idx=[],mar=S.wat.filter(w=>w.C&&w.k>0).map(w=>Math.atan2(w.C.uy,w.C.ux)),base=verde.clone(),lej=new T.Color(0.10,0.13,0.12),f1=az()*9,f2=az()*9,alt=TH.key==='desierto'||TH.key==='urbano'?0.7:TH.key==='ovalo'?0.25:1;
    for(let k=0;k<=an;k++)for(let i=0;i<=seg;i++){const t=i/seg*Math.PI*2,u=k/an,rd=R1+Math.pow(u,1.4)*1900;let h=0;h+=Math.sin(t*3+f1)*0.5+Math.sin(t*7+f2)*0.3+Math.sin(t*13+f1*2+u*3)*0.16+Math.sin(t*29+f2+u*9)*0.06+Math.sin(t*53+f1+u*5)*0.03;h=(0.75+h*0.62)*Math.pow(u,1.25)*150*alt;let ma=1;for(const a of mar){const d=Math.abs(Math.atan2(Math.sin(t-a),Math.cos(t-a)));ma=Math.min(ma,suave((d-1.15)/0.5));}h=Math.max(0,h)*ma-(ma<0.02?30:0);
      pos.push(cx+Math.cos(t)*rd,h-0.6*(k===0),cz+Math.sin(t)*rd);const v=0.8+0.4*Math.sin(t*41+u*17)*Math.sin(t*23-u*31),c=base.clone().lerp(lej,Math.min(1,u*0.9)).multiplyScalar(v);cc.push(c.r,c.g,c.b);}
    for(let k=0;k<an;k++)for(let i=0;i<seg;i++){const a=k*(seg+1)+i,b=a+seg+1;idx.push(a,a+1,b,a+1,b+1,b);}
    const q=geo(pos,idx,{color:[cc,3]});q.computeVertexNormals();const m=new T.MeshStandardMaterial({vertexColors:true,roughness:1,side:T.DoubleSide});pon(new T.Mesh(q,m));}
  return res;}
function rgbs(c){const q=new T.Color(c);return [q.r,q.g,q.b].map(v=>v.toFixed(4)).join(',');}
