// Boxes de las categorías grandes (Fórmula Mundial, GT y Serie Americana): garaje de cada equipo abierto por delante, con su color, herramientas, neumáticos con mantas y pantallas;
// edificio detrás con el nombre en la azotea, puesto de mando en el muro, camión y zona de invitados. Se ve desde arriba, así que la parte de delante no lleva techo.
import {T,M,rng,lienzo,texLienzo,caja,cil,bola,une,matTinte,instancias,geo,pinta} from './util.js';
const FU='"Barlow Condensed","Arial Narrow",Arial,sans-serif';
// medidas en metros desde el centro del coche parado hacia fuera: puerta, fondo del garaje, fondo del edificio, fondo de la zona de camiones
export const ZG={puerta:3.5,fondo:9.9,edificio:17,camion:29};
export const grande=id=>id==='f1'||id==='gt'||id==='indy';

export function garajes(G,o){const {pon,at,solo,capa,mezcla,fin}=o,PI=G.pitInfo(),C=G.center,sd=PI.side,sE=PI.sE,gt=G.KL.id!=='f1',az=rng(77+G.opt.track),N=G.CARS.length,W=(PI.box[1]-PI.box[0])*M,q=(d,z)=>at(sE+d,sd*(PI.PB+z/M)),an=d=>G.sample(C,((sE+d)%C.len+C.len)%C.len).a,{puerta:ZD,fondo:ZI,edificio:ZT,camion:ZC}=ZG;
  const K=(w,h,d,x,y,z,c,t=0)=>caja(w,h,d,x,y,z*sd,c,t),R=(r1,r2,h,n,x,y,z,c,t=0)=>cil(r1,r2,h,n,x,y,z*sd,c,t),cabe=(z,u,m=5)=>[-W/2,0,W/2].every(x=>{const p=q(u+x/M,z);return solo(p[0],p[1],m);});
  // cada equipo tiene su garaje; a los lados, dependencias del circuito mientras haya sitio
  const L=G.CARS.map((t,i)=>({d:PI.box[i],t,i,c:t.col,c2:t.c2||'#f4f4f4',n:t.name}));if(!PI.gen){const EX=['CONTROL DE CARRERA','VERIFICACIONES','CENTRO MÉDICO','SALA DE PRENSA','COMISARIOS','NEUMÁTICOS'],s=PI.box[1]-PI.box[0];let k=0;for(let a=1;a<4;a++)for(const d of [PI.box[0]-s*a,PI.box[N-1]+s*a])if(d>90&&d<PI.L-90)L.push({d,c:'#5b6573',c2:'#d9dde3',n:EX[k++%6],ex:1});}
  for(const e of L){const p=q(e.d,0);e.x=p[0];e.z=p[1];e.a=an(e.d);e.r=-e.a;e.h=cabe(ZC,e.d)?3:cabe(ZT,e.d)?2:cabe(ZI+0.4,e.d,2)?1:0;}
  const V=L.filter(e=>e.h>0),EQ=V.filter(e=>!e.ex),de=(l,c)=>l.map(e=>({x:e.x,z:e.z,r:e.r,c:c?e[c]:'#fff'})),mt=(r=0.6,m=0.05)=>matTinte({roughness:r,metalness:m}),mete=(g,m,l,c,som=1)=>{if(l.length)pon(instancias(une(g),m,de(l,c),{som}));},luz=(g,l,k)=>{if(!l.length)return;const m=new T.MeshBasicMaterial({vertexColors:true});m.color.setScalar(k);pon(instancias(une(g),m,l.map(e=>({x:e.x,z:e.z,r:e.r})),{rec:0}));};
  const P=W/2-0.09,DI=ZI-ZD,zc=(ZD+ZI)/2,neg='#15171c',gri='#8d949e';
  // ---- suelo del garaje, paredes y viga de la puerta ----
  const obra=[K(W,0.04,DI,0,0.02,zc,'#c3c8cf'),K(W-0.5,0.012,0.16,0,0.046,ZD+0.25,'#fff',1),K(0.14,0.012,DI-0.5,-P+1.15,0.046,zc,'#fff',1),K(0.14,0.012,DI-0.5,P-1.15,0.046,zc,'#fff',1),K(W-2.5,0.012,0.14,0,0.046,ZI-1.45,'#fff',1),
    K(0.18,2.9,DI,-W/2,1.45,zc,'#e3e6ea'),K(0.18,2.9,DI,W/2,1.45,zc,'#e3e6ea'),K(0.3,0.1,DI+0.1,-W/2,2.95,zc,'#fff',1),K(0.3,0.1,DI+0.1,W/2,2.95,zc,'#fff',1),K(W,0.5,0.5,0,3.05,ZD,'#fff',1),K(W,0.1,0.16,0,2.78,ZD-0.24,'#eef1f4'),K(0.34,3.1,0.5,-W/2,1.55,ZD,'#fff',1),K(0.34,3.1,0.5,W/2,1.55,ZD,'#fff',1)];
  mete(obra,mt(0.45),V,'c');
  // ---- mobiliario ----
  {const g=[],lu=[],nc=Math.max(1,Math.floor((W-2.6)/2.7)),bx=Array.from({length:nc},(_,i)=>(i-(nc-1)/2)*((W-2.6)/nc));
    // carros de herramientas a un lado, con la bandeja a la vista
    for(let i=0;i<4;i++){const z=ZD+1.0+i*1.12;g.push(K(0.62,0.92,1.0,-P+0.42,0.5,z,'#fff',1),K(0.56,0.03,0.94,-P+0.42,0.975,z,'#22262d'));for(let k=0;k<5;k++)g.push(K(0.36-az()*0.16,0.03,0.05,-P+0.42,1.0,z-0.34+k*0.17,['#c9ced6','#8a9099','#e2b714','#d4101c','#c9ced6'][k]));}
    // torres de neumáticos al otro lado, unas con manta y otras con la banda de su compuesto
    const co=['#d4101c','#f0c400','#eef0f2','#1f9d4d'];for(let i=0;i<4;i++)for(let j=0;j<(W>7?2:1);j++){const z=ZD+0.95+i*0.98,x=P-0.44-j*0.78;if(j&&i>2)continue;if((i+j)%3===2)g.push(R(0.38,0.38,1.32,16,x,0.68,z,'#fff',1),R(0.2,0.2,0.02,12,x,1.35,z,neg));else g.push(R(0.35,0.35,1.3,16,x,0.67,z,'#111215'),R(0.30,0.30,0.02,18,x,1.33,z,co[(i+j*2)%4]),R(0.255,0.255,0.03,18,x,1.335,z,'#15161a'),R(0.17,0.17,0.04,12,x,1.34,z,'#8c939d'));}
    // mesa de telemetría al fondo con pantallas
    const mw=Math.min(W-1.6,6.4),np=Math.floor(mw/0.72);g.push(K(mw,0.06,0.72,0,0.95,ZI-0.55,neg),K(mw,0.9,0.05,0,0.48,ZI-0.86,'#fff',1),K(W-0.3,3.1,0.2,0,1.55,ZI,'#d5d9de'));for(let i=0;i<np;i++){const x=(i-(np-1)/2)*0.72;g.push(K(0.64,0.42,0.05,x,1.32,ZI-0.36,'#0c0d10'),K(0.42,0.03,0.16,x,0.99,ZI-0.72,'#3a3f48'));lu.push(K(0.58,0.05,0.10,x,1.545,ZI-0.40,i%3===1?'#7fe3b0':'#6fb6ff'));}
    // hueco de cada coche: alfombra, caballetes con alerón y morro de repuesto, gato y extintor
    for(const x of bx){g.push(K(2.2,0.012,DI-2.4,x,0.047,zc-0.35,'#6d747e'),K(0.06,0.014,DI-2.4,x-1.02,0.05,zc-0.35,'#eceef1'),K(0.06,0.014,DI-2.4,x+1.02,0.05,zc-0.35,'#eceef1'));
      if(gt&&G.KL.id==='gt')g.push(K(1.8,0.10,0.62,x,0.95,ZI-2.0,'#fff',1),K(1.7,0.06,0.1,x,1.02,ZI-1.76,neg),K(0.08,0.85,0.5,x-0.6,0.45,ZI-2.0,gri),K(0.08,0.85,0.5,x+0.6,0.45,ZI-2.0,gri),K(1.5,0.08,1.0,x,0.6,ZI-3.4,'#fff',1),K(0.08,0.55,0.8,x-0.5,0.3,ZI-3.4,gri),K(0.08,0.55,0.8,x+0.5,0.3,ZI-3.4,gri));
      else g.push(K(1.8,0.05,0.42,x,0.92,ZI-1.95,'#fff',1),K(0.05,0.22,0.5,x-0.9,0.98,ZI-1.95,neg),K(0.05,0.22,0.5,x+0.9,0.98,ZI-1.95,neg),K(1.75,0.03,0.12,x,1.0,ZI-1.72,neg),K(0.06,0.85,0.4,x-0.5,0.45,ZI-1.95,gri),K(0.06,0.85,0.4,x+0.5,0.45,ZI-1.95,gri),K(0.42,0.24,1.35,x,0.78,ZI-3.3,'#fff',1),K(0.2,0.14,0.5,x,0.72,ZI-4.15,'#fff',1),K(0.06,0.6,0.5,x-0.24,0.35,ZI-3.3,gri),K(0.06,0.6,0.5,x+0.24,0.35,ZI-3.3,gri));}
    // pórtico de luces que cruza el garaje, con mangueras de aire
    for(let i=0;i<3;i++){const z=ZD+1.35+i*1.75;g.push(K(W-0.4,0.10,0.13,0,2.86,z,'#4b525d'));lu.push(...[-1,0,1].map(k=>K((W-1.4)/3-0.5,0.03,0.07,k*(W-1.0)/3,2.925,z,'#fff4e0')));}
    for(const x of [-W*0.28,W*0.28])g.push(R(0.2,0.2,0.1,14,x,2.98,ZD+0.75,'#d4101c'),K(0.08,0.12,5.0,x,2.82,ZD+2.9,neg));
    // personal que se queda dentro
    for(const [x,z] of [[-W*0.16,ZI-1.25],[W*0.12,ZI-1.25],[-P+1.35,ZD+2.4]])g.push(R(0.15,0.19,0.55,8,x,1.12,z,'#fff',1),bola(0.115,8,6,x,1.58,z*sd,'#b98465'),bola(0.12,8,5,x,1.62,(z+0.02)*sd,'#241a13'));
    // surtidor de gasolina: solo donde se reposta
    if(gt)g.push(K(0.95,0.12,0.95,P-0.7,0.1,ZD-0.85,'#2a2e35'),R(0.42,0.42,1.25,18,P-0.7,1.35,ZD-0.85,'#c8102e'),R(0.3,0.42,0.2,18,P-0.7,2.07,ZD-0.85,'#e8eaec'),R(0.1,0.1,0.1,10,P-0.7,2.2,ZD-0.85,neg),K(0.08,0.08,1.5,P-0.7,2.5,ZD-1.5,neg),...[-0.4,0.4].flatMap(a=>[-0.4,0.4].map(b=>K(0.05,1.0,0.05,P-0.7+a,0.6,ZD-0.85+b,gri))));
    mete(g,mt(0.5,0.1),EQ,'c');luz(lu,EQ,1.5);
    // dependencias del circuito: mesas y armarios, sin color de equipo
    mete([K(W-1.4,0.06,0.8,0,0.95,ZI-0.6,neg),K(W-0.3,3.1,0.2,0,1.55,ZI,'#d5d9de'),K(0.6,1.9,DI-2,-P+0.4,0.95,zc,'#aeb5bf'),K(2.0,0.75,3.0,W*0.12,0.38,zc,'#dfe3e8'),K(W-0.4,0.10,0.13,0,2.86,zc,'#4b525d')],mt(0.6),V.filter(e=>e.ex),'c');}
  // ---- edificio: azotea con panel del color del equipo, terraza con cristal, claraboya y aire acondicionado ----
  const E2=V.filter(e=>e.h>1),DE=ZT-ZI,ze=(ZI+ZT)/2;{const g=[K(W+0.02,3.5,DE,0,1.75,ze,'#39404a'),K(W+0.02,0.32,0.25,0,3.6,ZI+0.12,'#e8ebee'),K(W+0.02,0.32,0.25,0,3.6,ZT-0.12,'#e8ebee'),K(0.14,0.3,DE,-W/2,3.6,ze,'#cfd4da'),K(0.14,0.3,DE,W/2,3.6,ze,'#cfd4da'),K(W-1.1,0.06,DE-1.5,0,3.53,ze+0.1,'#fff',1),
      K(1.0,0.75,0.8,W/2-1.2,3.95,ZT-0.9,'#c4c9d0'),R(0.3,0.3,0.05,14,W/2-1.2,4.35,ZT-0.9,'#3b4048'),K(1.0,0.75,0.8,W/2-2.5,3.95,ZT-0.9,'#c4c9d0'),R(0.3,0.3,0.05,14,W/2-2.5,4.35,ZT-0.9,'#3b4048'),K(0.3,0.3,1.6,-W/2+0.7,3.75,ZT-1.4,'#aab0b9')];mete(g,mt(0.65),E2,'c');{const b=(W-1.1)/2;mete([K(0.5,0.02,DE-1.5,b-0.45,3.565,ze+0.1,'#fff',1),K(0.18,0.02,DE-1.5,b-1.0,3.565,ze+0.1,'#fff',1),K(0.5,0.02,DE-1.5,-b+0.45,3.565,ze+0.1,'#fff',1),K(0.18,0.02,DE-1.5,-b+1.0,3.565,ze+0.1,'#fff',1)],mt(0.65),E2,'c2',0);}
    luz([K(W-0.6,0.05,0.10,0,3.79,ZI+0.12,'#fff1d8')],E2,1.3);}
  // rótulos: azotea (nombre y siglas) y suelo delante de la puerta
  {const AL=128,NV=V.length,cw=1024,rh=Math.min(2048,AL*NV),tx=texLienzo(lienzo(cw,rh*1,g=>{V.forEach((e,i)=>{const y=i*rh/NV,h=rh/NV;g.fillStyle=e.c;g.fillRect(0,y,cw,h);const ne=lum(e.c)>0.55;g.fillStyle=ne?'#0d0f13':'#ffffff';g.textAlign='center';g.textBaseline='middle';let z=h*0.86;const n=e.n.toUpperCase();do{g.font='italic 800 '+z+'px '+FU;z-=2;}while(g.measureText(n).width>cw*0.92&&z>12);g.fillText(n,cw/2,y+h*0.54);g.fillStyle=e.c2;g.fillRect(0,y+h*0.93,cw,h*0.07);});}),{});
    // u crece con x (a lo largo del carril) y el texto se lee desde la pista
    const pl=(l,x0,x1,z0,z1,y,giro,v0=0,v1=1)=>{const p=[],uv=[],ix=[];l.forEach(e=>{const i=V.indexOf(e),k=p.length/3,co=Math.cos(e.a),si=Math.sin(e.a),pt=(x,z)=>{const s=z*sd;p.push(e.x+co*x-si*s,y,e.z+si*x+co*s);},a=1-(i+v0)/NV-0.0006,b=1-(i+v1)/NV+0.0006;
        if(giro){pt(x1,z0);pt(x1,z1);pt(x0,z0);pt(x0,z1);const f=sd>0?[0,1]:[1,0];uv.push(f[0],a,f[1],a,f[0],b,f[1],b);}else{pt(x0,z1);pt(x1,z1);pt(x0,z0);pt(x1,z0);const f=sd>0?[1,0]:[0,1];sd>0?uv.push(f[0],a,f[1],a,f[0],b,f[1],b):uv.push(f[0],a,f[1],a,f[0],b,f[1],b);}const ab=(p[k*3+6]-p[k*3])*(p[k*3+5]-p[k*3+2])-(p[k*3+8]-p[k*3+2])*(p[k*3+3]-p[k*3]);ab<0?ix.push(k,k+2,k+1,k+1,k+2,k+3):ix.push(k,k+1,k+2,k+1,k+3,k+2);});return geo(p,ix,{uv:[uv,2],normal:[p.map((_,i)=>i%3===1?1:0),3]});};
    const DA=DE-1.9,al=Math.min(W-1.6,DA*0.36);if(E2.length){const m=pon(new T.Mesh(pl(E2,-al/2,al/2,ze+0.1-DA/2,ze+0.1+DA/2,3.575,1),new T.MeshStandardMaterial({map:tx,roughness:0.65})));m.receiveShadow=true;}
    const sm=mezcla(capa(new T.MeshStandardMaterial({map:tx,roughness:0.7}),-39)),wq=Math.min(W*0.62,6.2);const s=pon(new T.Mesh(pl(V,-wq/2,wq/2,2.35,3.12,0.004,0),sm),-39);s.receiveShadow=true;
    o.basura&&o.basura.push(tx);}
  // ---- puesto de mando en el muro: pantallas bajo un techo del color del equipo e ingenieros mirando la pista ----
  {const zm=-(PI.PB-PI.P+(PI.gen?13:13))*M,g=[],lu=[],w=Math.min(4.6,W-2.6),n=Math.max(3,Math.floor(w/0.78));g.push(K(w+0.3,0.25,1.15,0,0.125,zm,'#2a2f37'),K(w+0.3,0.05,0.12,0,0.27,zm+0.55,'#fff',1),K(w,0.07,0.36,0,1.2,zm-0.24,neg),K(w,0.9,0.06,0,0.75,zm-0.42,'#fff',1),K(w+0.5,0.10,0.62,0,2.45,zm-0.42,'#fff',1),K(w+0.5,0.14,0.06,0,2.46,zm-0.10,'#e9ecef'),K(0.08,2.2,0.08,-w/2,1.3,zm-0.45,gri),K(0.08,2.2,0.08,w/2,1.3,zm-0.45,gri));
    for(let i=0;i<n;i++){const x=(i-(n-1)/2)*(w/n);g.push(R(0.17,0.17,0.06,12,x,0.86,zm+0.22,neg),R(0.03,0.03,0.6,6,x,0.55,zm+0.22,gri),R(0.15,0.2,0.56,8,x,1.17,zm+0.2,'#fff',1),K(0.32,0.13,0.36,x,0.93,zm+0.04,'#20242b'),bola(0.115,8,6,x,1.6,(zm+0.17)*sd,'#b98465'),bola(0.12,8,5,x,1.635,(zm+0.2)*sd,'#241a13'),K(0.05,0.12,0.12,x-0.13,1.6,zm+0.17,neg),K(0.05,0.12,0.12,x+0.13,1.6,zm+0.17,neg));lu.push(K(w/n-0.1,0.04,0.17,x,1.255,zm-0.17,i%3===1?'#7fe3b0':'#6fb6ff'));}
    mete(g,mt(0.5),EQ,'c');luz(lu,EQ,1.35);}
  // ---- camión y zona de invitados detrás ----
  {const E3=V.filter(e=>e.h>2),zk=ZT+1.2,g=[K(2.6,2.7,8.6,-W/2+1.9,2.3,zk+4.3,'#fff',1),K(2.5,0.5,10.8,-W/2+1.9,0.65,zk+5.4,'#17191d'),K(2.5,2.7,1.9,-W/2+1.9,1.9,zk+9.9,'#fff',1),K(2.2,1.0,0.06,-W/2+1.9,2.45,zk+10.86,'#10161c'),K(0.5,0.02,8.2,-W/2+1.9,3.66,zk+4.3,'#f2f3f5'),K(0.12,0.02,8.2,-W/2+1.4,3.66,zk+4.3,neg),K(0.12,0.02,8.2,-W/2+2.4,3.66,zk+4.3,neg),...[1.2,2.4,9.6].flatMap(z=>[-1,1].map(s=>K(0.34,0.95,0.95,-W/2+1.9+s*1.15,0.48,zk+z,'#0b0b0c')))];
    if(W>7.4){const x=-W/2+3.7,w=W-4.3,c=x+w/2;g.push(K(w,3.4,7.4,c,1.7,zk+3.9,'#eef0f3'),K(w+0.2,0.16,7.6,c,3.46,zk+3.9,'#dfe3e8'),K(w-0.9,0.06,2.2,c,3.57,zk+1.6,'#fff',1),K(w-1.0,0.10,3.6,c,3.56,zk+5.2,'#263444'),K(0.08,0.12,3.6,c,3.6,zk+5.2,'#e6e9ed'),K(w-1.0,0.12,0.08,c,3.6,zk+5.2,'#e6e9ed'),K(w,0.08,2.1,c,2.7,zk+8.7,'#fff',1),K(0.07,2.7,0.07,c-w/2+0.1,1.35,zk+9.6,gri),K(0.07,2.7,0.07,c+w/2-0.1,1.35,zk+9.6,gri));}
    mete(g,mt(0.42,0.1),E3,'c');}
  // pintura del cajón y zona de trabajo: la hace pista.js con estos trazos (metros respecto al centro del coche)
  // rectángulos ocupados, para que no caiga encima nada de lo que se reparte al azar
  return {hay:V.length,hondo:Math.min(...L.filter(e=>!e.ex).map(e=>[0,ZI,ZT,ZC][e.h])),ocupa(x,z,m=0.5){for(const e of V){const dx=x-e.x,dz=z-e.z,co=Math.cos(e.a),si=Math.sin(e.a),u=dx*co+dz*si,v=(-dx*si+dz*co)*sd;if(Math.abs(u)<W/2+m&&v>1-m&&v<(e.h>2?ZC:e.h>1?ZT:ZI)+m)return true;}return false;}};}
const lum=c=>{const k=new T.Color(c).convertLinearToSRGB();return k.r*0.3+k.g*0.59+k.b*0.11;};
