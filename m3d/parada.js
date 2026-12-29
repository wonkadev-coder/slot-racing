// La parada en boxes: qué hace cada mecánico en cada momento, por dónde van las ruedas y cuánto levanta el gato. Medidas en metros alrededor del coche parado
// (x: hacia el morro, z: a su derecha). index.html solo dice cuánto va de parada; aquí se reparte ese tiempo.
import {grande} from './garajes.js';
import {T,M,lim,suave,wrapA} from './util.js';
import {grupo,FASES,zancada} from './gente.js';
export const POS={quieto:{},jarras:{mi:[0.25,0.98,0.04],md:[-0.25,0.98,0.04],ci:[1,0,-0.3],cd:[-1,0,-0.3],puno:1},
  rodilla:{cad:[0,0.50,-0.05],esp:[0,1,0.22],cab:[0,-0.35,1],mi:[0.10,0.46,0.42],md:[-0.05,0.52,0.30],pi:[0.17,0.09,0.24],pd:[-0.15,0.13,-0.44],ri:[0.25,0.4,1],rd:[-0.2,-0.3,1],puno:1},
  pistola:{cad:[0,0.50,0.03],esp:[0,1,0.5],cab:[0,-0.4,1],mi:[0.10,0.37,0.66],md:[-0.05,0.42,0.53],pi:[0.17,0.09,0.28],pd:[-0.15,0.13,-0.40],ri:[0.25,0.4,1],rd:[-0.2,-0.3,1],puno:1},
  sostiene:{esp:[0,1,0.12],cab:[0,-0.2,1],mi:[0.27,0.70,0.38],md:[-0.27,0.70,0.38],pi:[0.17,0.09,0.12],pd:[-0.17,0.09,-0.1],puno:0.6},
  empuja:{cad:[0,0.70,-0.22],esp:[0,0.8,0.62],cab:[0,-0.3,1],mi:[0.27,0.36,0.50],md:[-0.27,0.36,0.50],pi:[0.2,0.09,0.18],pd:[-0.2,0.12,-0.42],puno:0.6},
  gato:{cad:[0,0.9,-0.1],esp:[0,1,0.42],cab:[0,-0.4,1],mi:[0.10,0.88,0.52],md:[-0.10,0.88,0.52],pi:[0.14,0.09,0.2],pd:[-0.14,0.09,-0.25],puno:1},
  palanca:{cad:[0,0.76,-0.24],esp:[0,0.78,0.62],cab:[0,-0.2,1],mi:[0.10,0.46,0.38],md:[-0.10,0.46,0.38],pi:[0.17,0.09,0.16],pd:[-0.17,0.09,-0.32],puno:1},
  brazo:{mi:[0.34,1.86,0.12],ci:[1,0,0.2],cab:[0,0,1],puno:1},apoya:{cad:[0,0.9,-0.12],esp:[0,0.9,0.42],mi:[0.24,0.80,0.52],md:[-0.24,0.80,0.52],pi:[0.16,0.09,0.12],pd:[-0.16,0.09,-0.3],puno:0.1},
  palma1:{ap:[0.24,1.24,0.33]},palma2:{ap:[0,1.24,0.34]},
  viva1:{mi:[0.36,1.88,0.06],md:[-0.36,1.88,0.06],ci:[1,0,0],cd:[-1,0,0],puno:1,cad:[0,0.93,0]},viva2:{cad:[0,1.02,0],pi:[0.14,0.16,-0.05],pd:[-0.14,0.16,-0.05],mi:[0.30,2.02,0.12],md:[-0.30,2.02,0.12],ci:[1,0,0],cd:[-1,0,0],puno:1},
  paso1:{cad:[0,0.92,0],pi:[0.1,0.09,0.32],pd:[-0.1,0.18,-0.34],mi:[0.27,0.92,-0.22],md:[-0.27,0.98,0.28],puno:0.6},paso2:{cad:[0,0.92,0],pi:[0.1,0.18,-0.34],pd:[-0.1,0.09,0.32],mi:[0.27,0.98,0.28],md:[-0.27,0.92,-0.22],puno:0.6},
  caido:{cad:[0,0.17,0],esp:[0.05,0.08,-1],cab:[0.2,0.9,0.4],mi:[0.62,0.12,-0.42],md:[-0.50,0.12,-0.12],pi:[0.24,0.10,0.86],pd:[-0.10,0.30,0.62],ri:[0.4,0.6,0.4],rd:[-0.3,1,0.4],puno:0.3},
  suelo:{cad:[0,0.17,0],esp:[0,1,-0.42],cab:[0,0,1],mi:[0.34,0.10,-0.36],md:[-0.10,0.60,0.34],pi:[0.20,0.10,0.86],pd:[-0.12,0.10,0.56],ri:[0.2,1,0.3],rd:[-0.2,1,0.3],puno:0.2},
  cabeza:{mi:[0.13,1.70,0.02],md:[-0.13,1.70,0.02],ci:[1,0,0],cd:[-1,0,0],puno:0.3}};
const TODAS={...POS,...FASES},K=Object.fromEntries(Object.keys(TODAS).map((k,i)=>[k,i])),pasoDe=s=>{const [a,b,m]=zancada(s,0);return ['cor'+a,'cor'+b,m];};

// momentos de la parada, en tanto por uno: gato arriba, tuerca fuera, rueda fuera, rueda nueva dentro, tuerca puesta, gato abajo
export const TP={ga:0.07,t0:0.05,t1:0.20,f0:0.19,f1:0.36,n0:0.33,n1:0.55,p0:0.54,p1:0.80,gb:0.86,fin:0.95};
const PIT=2.5;
// estado de la parada de un coche: r[w] = avance de cada rueda, g = avance del gato. Si una rueda da problemas, las otras tres terminan a su tiempo y esa se alarga
export function avance(c,G){const s=c.pph===1||c.pph===3,T0=c.pitT0||PIT,e=s?T0-c.pitT:0,b=Math.min(T0,PIT+0.55),mal=T0>b+0.4?(c.liv*7+c.stops)%4:-1;
  return {s,sale:c.pph===2,golpe:c.pph===3?c.at:0,e,b,mal,r:[0,1,2,3].map(w=>!s?(c.pph===2?1:0):w===mal?(e/b<0.5?lim(e/b,0,1):lim(0.5+(e-b*0.5)/(T0-b*0.5)*0.5,0,1)):lim(e/b,0,1)),g:!s?(c.pph===2?1:0):lim(e/b<TP.p1?e/b*0.999:TP.p1+(e-b*TP.p1)/Math.max(0.05,T0-b*TP.p1)*(1-TP.p1),0,1)};}
const tr=(t,a,b)=>suave((t-a)/(b-a));
export const sube=g=>0.075*tr(g,0,TP.ga)*(1-tr(g,TP.gb,TP.fin));
// dónde está cada rueda respecto a su sitio en el coche: [hacia el morro, hacia fuera, arriba, tumbada]
const VIEJA=(t,f)=>{const a=tr(t,TP.f0,TP.f0+0.07),b=tr(t,TP.f0+0.05,TP.f1);return [-f*0.75*b,0.42*a+0.85*b,0.30*b,0.35*b];},NUEVA=(t,f)=>{const a=tr(t,TP.n0,TP.n0+0.14),b=tr(t,TP.n0+0.11,TP.n1);return [f*0.72*(1-a),1.05*(1-a)+0.35*(1-b)*a,0.30*(1-a),0.35*(1-a)];};

export async function equipos(G){const kart=G.KL.id==='kart',pro=grande(G.KL.id),N=G.CARS.length*(kart?8:19)+4,q=await grupo(N,Object.values(TODAS),['cabeza','gorra','visera_gorra','pelo','ojos']),pon=q.userData.pon,g=new T.Group();g.add(q);
  const mat=(c,r=0.5,m=0.3)=>new T.MeshStandardMaterial({color:c,roughness:r,metalness:m}),une=l=>T.mergeGeometries(l.map(x=>{x.deleteAttribute('uv');return x.toNonIndexed();}));
  const cj=(w,h,d,x,y,z)=>new T.BoxGeometry(w,h,d).translate(x,y,z),cy=(r,h,x,y,z,ex)=>{const k=new T.CylinderGeometry(r,r,h,10);if(ex==='z')k.rotateX(Math.PI/2);if(ex==='x')k.rotateZ(Math.PI/2);return k.translate(x,y,z);};
  const inst=(ge,ma,n)=>{const o=new T.InstancedMesh(ge,ma,n);o.frustumCulled=false;o.castShadow=true;o.count=0;o.setColorAt(0,new T.Color(1,1,1));g.add(o);return o;};
  // pistola neumática (apunta a +z), gato (el morro en +z), semáforo del cajón
  const pis=inst(une([cy(0.045,0.30,0,0,0,'z'),cy(0.03,0.12,0,0,0.19,'z'),cj(0.04,0.16,0.05,0,-0.09,-0.07)]),mat('#d9dde2',0.35,0.7),64),gat=inst(une([cj(0.44,0.05,0.9,0,0.07,0.1),cj(0.5,0.05,0.1,0,0.13,0.5),cj(0.05,0.05,0.8,0.14,0.42,-0.5),cj(0.05,0.05,0.8,-0.14,0.42,-0.5),cj(0.36,0.05,0.05,0,0.46,-0.88),cy(0.06,0.5,0.26,0.07,0.32,'x')]),mat('#c9ced6',0.4,0.6),24);
  const LZ=G.CARS.length,pal=inst(une([cj(0.5,0.12,1.0,0,0,0),cj(0.06,0.06,4.6,0,0.04,-2.6)]),mat('#15181d',0.6,0.2),LZ),len=inst(new T.CylinderGeometry(0.15,0.15,0.06,16),new T.MeshBasicMaterial({toneMapped:false}),LZ*2);len.castShadow=false;
  const m4=new T.Matrix4(),p=new T.Vector3(),s=new T.Vector3(1,1,1),e=new T.Euler(0,0,0,'YXZ'),qt=new T.Quaternion(),cc=new T.Color();const mete=(o,i,x,y,z,ry,rx=0)=>{m4.compose(p.set(x,y,z),qt.setFromEuler(e.set(rx,ry,0)),s);o.setMatrixAt(i,m4);};
  let RU4=null;g.userData={q,ruedas:v=>{RU4=v;},tira(){q.userData.tira();for(const o of [pis,gat,pal,len]){o.geometry.dispose();o.material.dispose();o.dispose();}},
    // luces(x,y,z,rojo/verde) pinta el resplandor; t es el reloj
    actualiza(G,t,luz){const PI=G.pitInfo(),C=G.center;let n=0,np=0,ng=0,nl=0;const W=RU4||[[1.6,0.78],[1.6,0.78],[-1.6,0.78],[-1.6,0.78]];
      G.CARS.forEach((eq,i)=>{const b=PI.box[i%PI.box.length],bo=G.sample(C,(PI.sE+b)%C.len),car=G.cars.filter(c=>c.state==='pit'&&c.liv===i&&!c.esp&&(c.pph<2&&c.pbx-c.pd<(pro?430:230)||c.pph===3&&!(c.gar>0)||c.pph===2&&c.pd-c.pbx<(pro?330:60))).sort((a,b)=>(a.pph===2)-(b.pph===2)||b.pd-a.pd)[0],A=car?avance(car,G):null,co=Math.cos(bo.a),si=Math.sin(bo.a),of=G.KL.off*M,ld=PI.side;
        const X0=(bo.x-si*ld*PI.PB)*M-co*of,Z0=(bo.y+co*ld*PI.PB)*M-si*of,mun=(x,z)=>[X0+co*x-si*z,Z0+si*x+co*z],dir=(dx,dz)=>Math.atan2(co*dx-si*dz,si*dx+co*dz);
        // figura en (x,z) del coche mirando hacia (dx,dz)
        let fk=0;const an=pro&&car?car.pph===0?suave(1-(car.pbx-car.pd-150)/230):car.pph===2?1-suave((car.pd-car.pbx-70)/230):1:1,mov=an>0.001&&an<0.999;
        // en los equipos grandes esperan dentro del garaje, salen corriendo cuando el coche asoma por la calle y vuelven al terminar
        const sit=j=>{const f=j<7?0:j<13?1:2,k=j<7?j-3:j<13?j-9.5:j-15.5;return [k*(f?0.82:0.74)+of,ld*(4.15+f*0.95)];};
        const fig=(x,z,dx,dz,a,b2,m)=>{if(pro){const j=fk++;if(an<0.999){const [xi,zi]=sit(j),q=lim(an*1.25-(j%5)*0.05,0,1),x1=xi+(x-xi)*q,z1=zi+(z-zi)*q;if(q<0.02){dx=0.2*Math.sin(j*3+i);dz=-ld;a=j%3===1?'jarras':'quieto';b2=j%3===1?'quieto':'jarras';m=j%4===2?vv(j):0;}else if(q<0.97){const s=car.pph===0?1:-1;dx=(x-xi)*s;dz=(z-zi)*s;[a,b2,m]=pasoDe((s>0?q:1-q)*Math.hypot(x-xi,z-zi)+j*0.37);}x=x1;z=z1;}}const [u,v]=mun(x,z);pon(n++,u,v,dir(dx,dz),K[a],K[b2??a],m||0,eq.col,eq.c2);},ob=(o,k,x,y,z,dx,dz,rx)=>{const [u,v]=mun(x,z);mete(o,k,u,y,v,dir(dx,dz),rx);},vv=j=>Math.sin(t*1.3+j*2.1+i)*0.5+0.5;
        const ent=car&&car.pph===0?suave(1-(car.pbx-car.pd-60)/170):car?1:0,PO=13.5*M;   // salen del garaje cuando el coche asoma
        if(pro&&(!car||an<=0.001)){const v=G.vista,le=Math.hypot(bo.x-v.x,bo.y-v.y)>260+0.6*Math.hypot(innerWidth,innerHeight)/Math.max(0.05,v.sc);for(let j=0,m=le?0:v.sc<1?7:innerWidth<700?13:19;j<m;j++){const [x,z]=sit(j);fk=-1e3;const [u,v]=mun(x,z);pon(n++,u,v,dir(0.2*Math.sin(j*3+i),-ld),K[j%3===1?'jarras':'quieto'],K[j%3===1?'quieto':'jarras'],j%4===2?vv(j):0,eq.col,eq.c2);}}
        else if(!car||ent<=0&&!pro){for(let j=0;j<(kart?4:6);j++)fig(-1.9+j*0.76+of,ld*9*M,0.2*Math.sin(j*3+i),-ld,j%3===1?'jarras':'quieto',j%3===1?'quieto':'jarras',j%4===2?vv(j):0);}
        else{const sal=A.sale?suave((car.pd-car.pbx-6)/40):0,k=(1-ent);
          const Q=A.golpe,qh=Q?suave((Q-0.14)/0.34):0,qs=Q?suave((Q-4.4)/0.9):0,qa=Q?suave((Q-0.7)/1.5):0;
          for(let w=0;w<4;w++){const f=w<2?1:-1,z0=w%2?1:-1,t1=A.r[w],[wx,wz]=W[w],o=k*0.9+sal*0.35+(Q?0.45*suave(Q/0.3):0),at=lim((t1-0)*14,0,1);
            // pistola: de rodillas, aprieta, espera con ella fuera mientras cambian la rueda y vuelve
            const fu=tr(t1,TP.t1,TP.t1+0.05)*(1-tr(t1,TP.p0-0.05,TP.p0)),li=tr(t1,TP.p1,TP.p1+0.06),mp=Math.min(at,1-fu,1-li),zg=wz+0.72+0.16*fu+0.12*li+o,vib=mp>0.9?Math.sin(t*90+w)*0.006:0;
            if(Q>0.5)fig(wx,z0*zg,0.5,-z0*0.6,'cabeza','quieto',suave((Q-4.5-w*0.3)/0.6));else if(li>0.5&&A.s)fig(wx,z0*zg,0,-z0,'rodilla','brazo',tr(t1,TP.p1+0.03,TP.p1+0.11));else fig(wx,z0*zg,0,-z0,A.sale?'brazo':'rodilla',A.sale?'jarras':'pistola',A.sale?sal:mp);
            if(np<64&&!(li>0.5)&&an>0.97)ob(pis,np++,wx,0.42-0.08*mp+vib,z0*(zg-0.40-0.20*mp),0,-z0);
            if(!kart){// quita la vieja
              const v=VIEJA(t1,f),aq=tr(t1,TP.f0-0.12,TP.f0);fig(wx-f*(0.55+0.28*Math.min(1,v[1])),z0*(wz+0.50+0.62*tr(t1,TP.f0+0.05,TP.f1)+o),f*0.75,-z0*0.7,aq<0.5?'sostiene':'empuja','sostiene',aq<0.5?0:tr(t1,TP.f0+0.05,TP.f1));
              // trae la nueva
              const u=NUEVA(t1,f),d=tr(t1,TP.n0,TP.n0+0.14),r=tr(t1,TP.n1,TP.n1+0.12);fig(wx+f*(0.80-0.18*d+0.12*r),z0*(wz+1.28-0.68*d+0.5*r+o),-f*(0.2+0.6*d),-z0*(1-0.35*d),'sostiene',r>0.5?'jarras':'empuja',r>0.5?(r-0.5)*2:d*(1-r*2));}}
          // gatos delante y detrás; se apartan al terminar
          const L0=G.KL.clen*M*0.5*(kart?0.92:0.985),dt2=Math.max(0,...G.cars.filter(c=>c.state==='pit'&&c.liv===i&&c.esp).map(c=>suave(1-(c.pbx-c.pd-PI.esp)/70)));   // dt2: el compañero espera pegado detrás; el del gato trasero trabaja por el lado libre
          for(const f of [1,-1]){if(kart&&f>0&&!Q)continue;const L=L0,up=tr(A.g,0,TP.ga),dn=tr(A.g,TP.gb,TP.fin),ap=f>0?tr(A.g,TP.fin-0.03,1)*(A.s?1:1):0,x=f*(L+1.18+k*0.8)+(f>0?2.3*qh:0),z=ap*1.15*ld+(f<0?(pro?0.7:-1.2)*ld*dt2:0);
            if(f>0&&Q>0){fig(L+1.18+2.5*qh,z+ld*1.75*qh,-0.75,-ld*0.5*qh,qs>0?'caido':'gato',qs>0?'suelo':'caido',qs>0?qs:qh);ob(gat,ng++,L+0.3+3.3*qh,0.02,z-ld*0.9*qh,-0.6,ld*0.8*qh,0);continue;}
            fig(x+(kart?0.1:0),z,-f,0,'gato','palanca',up*(1-dn));if(ng<24&&an>0.9)ob(gat,ng++,x-f*0.86,0,z,-f,0,-0.16*(1-up*(1-dn)));}
          // dos que sujetan el coche y el jefe de parada, que mira el semáforo
          if(!kart)for(const z0 of [-1,1])if(Q>0.7){const X=L0+3.75+(z0>0?0.55:-0.95),Z=ld*(1.75+(z0>0?0.75:0.55)),x0=-0.15,z1=z0*0.95,u=qa,xx=x0+(X-x0)*u,zz=z1+(Z-z1)*Math.min(1,u*2.2);qa<1?fig(xx,zz,1,0,...pasoDe(u*(X-x0)+z0)):fig(X,Z,z0>0?-0.4:0.8,-ld*0.7,'rodilla','quieto',suave((Q-6)/0.8));}else fig(-0.15,z0*(0.95+k*0.8+sal*0.4),0,-z0,'quieto','apoya',Math.min(1-k,1-tr(A.g,TP.gb,TP.fin)));
          fig(G.KL.clen*M*0.5+0.5,-ld*(1.75+k*0.3),-0.6,ld,Q>0.4?'cabeza':A.sale||car.vd?'brazo':'jarras',null,0);}
        // semáforo del cajón: rojo mientras se trabaja, verde cuando puede salir
        const lx=G.KL.clen*M*0.5+1.7,verde=car&&(A.sale||car.vd),rojo=car&&!verde,y=2.9;[0,1].forEach(j=>{const [u,v]=mun(lx,ld*(0.05+(j?-0.24:0.24)));mete(len,nl*2+j,u,y+0.08,v,0);const on=j?verde:rojo;cc.setRGB(j?0.02:on?1:0.10,j?(on?1:0.10):on?0.07:0.012,j?(on?0.25:0.03):0.01);if(on&&!j&&A.s)cc.multiplyScalar(0.8+0.2*Math.sin(t*8));len.setColorAt(nl*2+j,cc);if(on)luz(u,y+0.2,v,j,1);});
        {const [u,v]=mun(lx,ld*0.05);mete(pal,nl,u,y,v,dir(0,-ld));}nl++;});
      q.userData.sube(n);pis.count=np;gat.count=ng;pal.count=nl;len.count=nl*2;for(const o of [pis,gat,pal,len])o.instanceMatrix.needsUpdate=true;len.instanceColor.needsUpdate=true;}};
  g.count=0;return g;}

// ruedas sueltas: para coches.js. Devuelve, para una rueda, su desplazamiento y su giro; v=0 la que estaba puesta, v=1 la otra
export function rueda(c,G,w,v){const A=c._av||avance(c,G),f=w<2?1:-1,t=A.r[w];return v===(c.pph===2?0:1)?(c.pph===2?[0,0,0,0]:NUEVA(t,f)):(c.pph===2?VIEJA(1,f):VIEJA(t,f));}
