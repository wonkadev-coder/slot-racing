// Lo que queda de un accidente: alerones, placas y fibra por el suelo, piedras y tierra, neumáticos de la barrera, los comisarios que acuden (extintores y bandera) y el piloto, que sale del coche por su pie.
// index.html mueve los trozos (PZS) y las piedras (TIE); aquí se dibujan.
import {T,M,lim,suave,mez,rng} from './util.js';
import {grupo,FASES,zancada,anda,pista} from './gente.js';
import {POS} from './parada.js';
// ---- el piloto sale del coche: posturas de una sola animación, muestreadas en los instantes TS ----
const A=(o)=>({puno:0.3,...o}),
 borde=(y,z=0.06)=>({mi:[0.34,y,z],md:[-0.34,y,z],ci:[1,0.1,-0.6],cd:[-1,0.1,-0.6],puno:0.7}),
 SALE=pista([[0,A({cad:[0,0.42,-0.13],esp:[0,1,0.34],cab:[0,-0.2,1],...borde(0.60),pi:[0.11,0.09,0.10],pd:[-0.11,0.09,0.08]})],
  [0.35,A({cad:[0,0.44,-0.10],esp:[0,1,0.52],cab:[0,-0.25,1],...borde(0.60),pi:[0.11,0.09,0.06],pd:[-0.11,0.09,0.04]})],
  [0.85,A({cad:[0,0.80,-0.02],esp:[0,1,0.34],cab:[0,-0.15,1],...borde(0.72,0.12),pi:[0.11,0.09,0.05],pd:[-0.11,0.09,0.03]})],
  [1.15,A({cad:[0.03,0.90,0],esp:[0.05,1,0.20],cab:[0.2,-0.3,1],mi:[0.42,1.02,0.14],md:[-0.40,0.94,0.10],pi:[0.16,0.24,0.10],pd:[-0.10,0.09,0.02]})],
  [1.45,A({cad:[0.02,0.80,-0.03],esp:[0.04,1,0.40],cab:[0,-0.5,1],mi:[0.44,0.92,0.22],md:[-0.42,0.98,0.16],pi:[0.13,0.09,0.08],pd:[-0.12,0.10,-0.04]})],
  [1.68,A({cad:[0,0.98,0.05],esp:[0,1,0.16],cab:[0,-0.4,1],mi:[0.50,1.30,0.20],md:[-0.50,1.28,0.18],pi:[0.12,0.14,-0.06],pd:[-0.12,0.16,-0.10]})],
  [1.88,A({cad:[0,0.93,0],esp:[0,1,0.14],cab:[0,-0.4,1],mi:[0.54,1.38,0.12],md:[-0.54,1.36,0.10],pi:[0.14,0.11,0.06],pd:[-0.14,0.11,0.02]})],
  [2.06,A({cad:[0,0.60,-0.12],esp:[0,1,0.56],cab:[0,-0.2,1],mi:[0.42,0.80,0.20],md:[-0.42,0.78,0.18],pi:[0.17,0.09,0.04],pd:[-0.17,0.09,-0.02]})],
  [2.50,A({cad:[0,0.86,-0.10],esp:[0,1,0.56],cab:[0,-0.35,1],mi:[0.17,0.60,0.20],md:[-0.17,0.60,0.16],pi:[0.17,0.09,0.03],pd:[-0.17,0.09,-0.02]})],
  [3.20,A({cad:[0,0.84,-0.10],esp:[0,1,0.60],cab:[0.05,-0.5,1],mi:[0.17,0.59,0.20],md:[-0.17,0.59,0.16],pi:[0.17,0.09,0.03],pd:[-0.17,0.09,-0.02]})],
  [3.75,A({cad:[0,0.94,0],esp:[0,1,0.04],cab:[-0.1,0,1],mi:[0.30,0.96,0.12],md:[-0.30,0.96,0.12],pi:[0.14,0.09,0.03],pd:[-0.14,0.09,-0.03]})],
  [4.20,A({cad:[0,0.95,0],esp:[0,1,-0.05],cab:[0,-0.12,1],mi:[0.17,1.70,0.04],md:[-0.17,1.70,0.04],ci:[1,0,0],cd:[-1,0,0],pi:[0.14,0.09,0.03],pd:[-0.14,0.09,-0.03]})],
  [4.95,A({cad:[0.02,0.945,0],esp:[0,1,0.02],cab:[0.12,-0.3,1],mi:[0.17,1.69,0.05],md:[-0.17,1.69,0.05],ci:[1,0,0],cd:[-1,0,0],pi:[0.14,0.09,0.03],pd:[-0.14,0.09,-0.03]})],
  [5.30,A({cad:[0,0.92,0.02],esp:[0,1,0.22],cab:[0,-0.4,1],mi:[0.34,0.86,0.40],md:[-0.34,0.84,0.38],pi:[0.14,0.09,0.03],pd:[-0.14,0.09,-0.03],puno:0.9})],
  [5.70,A({cad:[0,0.94,0],esp:[0,1,0.08],cab:[0,-0.25,1],mi:[0.28,0.88,0.10],md:[-0.28,0.88,0.10],pi:[0.12,0.09,0.02],pd:[-0.12,0.09,-0.02]})]]),
 TS=[0,0.18,0.35,0.52,0.68,0.85,1.0,1.15,1.3,1.45,1.57,1.68,1.78,1.88,1.97,2.06,2.2,2.35,2.5,2.85,3.2,3.45,3.75,3.95,4.2,4.6,4.95,5.12,5.3,5.5,5.7],TFIN=5.7,
 PASO=1.28,NW=8,
 P={quieto:POS.quieto,...FASES,...Object.fromEntries(TS.map((t,i)=>['s'+i,SALE(t)])),...Object.fromEntries(Array.from({length:NW},(_,i)=>['a'+i,anda(i/NW*PASO,0.9)])),
  gatea1:{cad:[0,0.40,-0.24],esp:[0,0.42,1],cab:[0,0.3,1],mi:[0.20,0.06,0.42],md:[-0.20,0.06,0.18],pi:[0.14,0.10,-0.50],pd:[-0.14,0.10,-0.72],ri:[0.2,-1,0.3],rd:[-0.2,-1,0.3],puno:0},gatea2:{cad:[0,0.40,-0.24],esp:[0,0.42,1],cab:[0,0.3,1],mi:[0.20,0.06,0.18],md:[-0.20,0.06,0.42],pi:[0.14,0.10,-0.72],pd:[-0.14,0.10,-0.50],ri:[0.2,-1,0.3],rd:[-0.2,-1,0.3],puno:0},
  ext1:{cad:[0.02,0.86,-0.12],esp:[0.03,1,0.34],cab:[0,-0.35,1],mi:[0.16,0.92,0.48],md:[-0.16,0.78,0.30],pi:[0.16,0.09,0.24],pd:[-0.18,0.09,-0.26],puno:1},ext2:{cad:[-0.02,0.85,-0.12],esp:[-0.03,1,0.36],cab:[0,-0.38,1],mi:[-0.02,0.88,0.50],md:[-0.20,0.76,0.30],pi:[0.16,0.09,0.24],pd:[-0.18,0.09,-0.26],puno:1},
  ban1:{mi:[0.66,1.62,0.14],md:[-0.28,0.92,0.08],ci:[1,-0.4,-0.2],esp:[0.05,1,0],puno:1},ban2:{mi:[0.04,1.98,0.22],md:[-0.28,0.92,0.08],ci:[1,0,0.1],esp:[-0.02,1,0],puno:1},
  guia1:{mi:[0.30,1.05,0.34],md:[-0.42,1.42,0.36],cab:[-0.3,0,1],puno:0},guia2:{mi:[0.28,0.92,0.14],md:[-0.62,1.30,0.16],cab:[-0.4,0,1],puno:0}};
const K=Object.fromEntries(Object.keys(P).map((k,i)=>[k,i]));
// por categoría: dónde se pone de pie dentro del coche (lado, alto, adelante) y desde qué punto salta. En los GT sale por la puerta.
const SUBE={f1:{c:[0.80,-0.37,0.24],pie:[0,0.41,0.03],lado:[0.60,-0.46],al:0.60},f4:{c:[0.80,-0.49,0.23],pie:[0,0.40,-0.15],lado:[0.60,-0.46],al:0.56},indy:{c:[1.06,-0.17,0.28],pie:[0,0.42,0.22],lado:[0.62,-0.60],al:0.60}};
export async function restos(){const g=new T.Group(),NG=30,q=await grupo(NG,Object.values(P),['cabeza','gorra','visera_gorra','pelo','ojos']);g.add(q);
  const une=l=>T.mergeGeometries(l.map(x=>{x.deleteAttribute("uv");return x.index?x.toNonIndexed():x;})),cj=(w,h,d,x,y,z,ry=0)=>new T.BoxGeometry(w,h,d).rotateY(ry).translate(x,y,z),mat=(r,m,o)=>new T.MeshStandardMaterial({color:'#fff',roughness:r,metalness:m,...o});
  const inst=(ge,ma,n)=>{const o=new T.InstancedMesh(ge,ma,n);o.frustumCulled=false;o.castShadow=o.receiveShadow=true;o.count=0;o.setColorAt(0,new T.Color(1,1,1));o.instanceMatrix.setUsage(T.DynamicDrawUsage);g.add(o);return o;};
  // tres formas de placa partida: borde irregular y algo combada
  const pl=k=>{const h=new T.Shape(),r=rng(5+k*13),n=[7,5,9][k];for(let i=0;i<n;i++){const a=i/n*6.283,q=0.55+r()*0.7;h[i?'lineTo':'moveTo'](Math.cos(a)*[0.34,0.44,0.26][k]*q,Math.sin(a)*[0.2,0.13,0.22][k]*q);}const e=new T.ExtrudeGeometry(h,{depth:0.018,bevelEnabled:false});e.rotateX(-Math.PI/2);const p=e.attributes.position;for(let i=0;i<p.count;i++)p.setY(i,p.getY(i)+p.getX(i)*p.getX(i)*[0.45,0.7,-0.5][k]+p.getZ(i)*p.getX(i)*0.5);e.computeVertexNormals();return une([e]);};
  const pla=[0,1,2].map(k=>inst(pl(k),mat(0.35,0.1,{side:T.DoubleSide}),90));
  const ala=inst(une([cj(0.34,0.03,1.78,0,0.06,0),cj(0.16,0.025,0.70,-0.18,0.13,0.50),cj(0.16,0.025,0.70,-0.18,0.13,-0.50),cj(0.52,0.22,0.03,-0.06,0.13,0.89),cj(0.52,0.22,0.03,-0.06,0.13,-0.89),cj(0.22,0.05,0.10,-0.18,0.07,0.16,0.3),cj(0.22,0.05,0.10,-0.18,0.07,-0.16,-0.3)]),mat(0.3,0.15),24);
  const neu=inst(une([new T.TorusGeometry(0.25,0.10,8,20).rotateX(Math.PI/2)]),mat(0.85,0),40);
  const ext=inst(une([new T.CylinderGeometry(0.075,0.075,0.42,10),new T.CylinderGeometry(0.03,0.05,0.07,8).translate(0,0.24,0),cj(0.03,0.03,0.16,0,0.28,0.05)]),mat(0.3,0.2),NG);
  const pie=inst(une([(()=>{const o=new T.IcosahedronGeometry(1,0),p=o.attributes.position,r=rng(9),c={};for(let i=0;i<p.count;i++){const k=[p.getX(i),p.getY(i),p.getZ(i)].map(v=>v.toFixed(2)).join(),f=c[k]||(c[k]=0.7+r()*0.5);p.setXYZ(i,p.getX(i)*f*1.2,p.getY(i)*f*0.7,p.getZ(i)*f);}o.computeVertexNormals();return o;})()]),mat(0.95,0,{flatShading:true}),340);pie.castShadow=false;
  // bandera amarilla: tela con ondas que se mueven, igual para todos los comisarios
  const BX=9,BY=5,bg=new T.PlaneGeometry(0.85,0.62,BX,BY).translate(0.425,0,0),b0=bg.attributes.position.clone(),ban=inst(bg,mat(0.75,0,{side:T.DoubleSide}),6),palo=inst(une([new T.CylinderGeometry(0.014,0.014,1.05,6).translate(0,0.18,0)]),mat(0.5,0.2),6);
  const hue=inst(une([new T.SphereGeometry(1,16,10)]),new T.MeshBasicMaterial({color:'#060607'}),8);hue.castShadow=hue.receiveShadow=false;   // el asiento vacío: tapa el casco que va fundido en el modelo
  const m4=new T.Matrix4(),p=new T.Vector3(),s=new T.Vector3(),qt=new T.Quaternion(),e=new T.Euler(0,0,0,'YXZ'),cc=new T.Color(),pon=q.userData.pon,NEG=new T.Color('#0d0e10'),CT=['#b7a689','#5a4630','#5d6b2c','#15161a'].map(c=>new T.Color(c));
  const mete=(o,i,x,y,z,ry,rx,rz,k,c)=>{m4.compose(p.set(x,y,z),qt.setFromEuler(e.set(rx,ry,rz)),s.setScalar(k));o.setMatrixAt(i,m4);if(c)o.setColorAt(i,c);};
  const TOD=[...pla,ala,neu,ext,pie,ban,palo,hue];
  g.userData={q,sin:new Set(),tira(){q.userData.tira();for(const o of TOD){o.geometry.dispose();o.material.dispose();o.dispose();}},
    actualiza(G,t,dt,V){const np=[0,0,0];let na=0,ne=0,n=0,nx=0,ni=0,nb=0,nh=0;const C=G.center,ve=(x,z)=>Math.hypot(x-V.x,z-V.z)<V.R+6,al=l=>lim(l/2,0.01,1);
      const placa=(k,...a)=>{if(np[k]<90)mete(pla[k],np[k]++,...a);};
      for(const d of G.PZS){if(d.k==='r')continue;const x=d.x*M,z=d.y*M;if(!ve(x,z))continue;const y=d.z*M;if(d.k==='a'){if(na<24)mete(ala,na++,x,Math.max(0,y-0.06),z,-d.h,d.t2||0,d.t,al(d.l)*(d.w===2?0.62:1),cc.set(d.col));}else if(d.k==='n'){if(ne<40)mete(neu,ne++,x,Math.max(0.1,y-0.2),z,-d.h,d.t,0,al(d.l),cc.set(d.col).lerp(NEG,1));}
        else placa(((d.r*997)|0)%3,x,Math.max(0.012,y-0.06),z,-d.h,d.t,d.t2||0,(d.k==='c'?0.62:0.9)*d.r*al(d.l),d.k==='c'?NEG:cc.set(d.col));}
      for(const d of G.TIE){if(ni>=340)break;const x=d.x*M,z=d.y*M;if(!ve(x,z))continue;mete(pie,ni++,x,d.z*M+0.02,z,d.h,d.q?0:d.h*1.7,0,d.r*0.115*lim(d.l,0.01,1),CT[d.c]);}
      for(const o of G.DEB){const r=rng((o.s*31)|0),c0=G.sample(C,(o.s+17)%C.len);if(!ve(c0.x*M,c0.y*M)&&Math.hypot(c0.x*M-V.x,c0.y*M-V.z)>V.R+30)continue;for(let i=0;i<16;i++){const u=G.sample(C,(o.s+r()*34)%C.len),l=o.lat+(r()-0.5)*17;placa(i%3,(u.x-Math.sin(u.a)*l)*M,0.012,(u.y+Math.cos(u.a)*l)*M,r()*6,0,0,(0.5+r()*0.6)*al(o.t),i%3?NEG:cc.set(o.col||'#c33'));}}
      // comisarios: dos con extintor, uno con la bandera y otro que acompaña al piloto
      const S=g.userData.sin;S.clear();for(const c of G.cars){if(!c.out||c.state!=='out'||c.oi==null)continue;const Q=c.oQ||0,cx=(c.x-Math.cos(c.h)*G.KL.off)*M,cz=(c.y-Math.sin(c.h)*G.KL.off)*M,ro=c.out==='Accidente',id=G.KL.id,kart=id==='kart',vu=c.q3?Math.abs(Math.atan2(Math.sin(c.q3.r),Math.cos(c.q3.r))):0,T0=ro?2.2:1.2;
        if(!kart&&Q>T0+0.3)S.add(c);if(!ve(cx,cz)||n>NG-6)continue;
        const X=C.nx[c.oi],Z=C.ny[c.oi],la=(c.x-C.x[c.oi])*X+(c.y-C.y[c.oi])*Z,sg=la<0?-1:1,D=G.barrera(c.oi,sg)[0],ux=X*sg,uz=Z*sg,bx=cx+ux*(D-Math.abs(la)+9)*M,bz=cz+uz*(D-Math.abs(la)+9)*M,tx=-uz,tz=ux;
        const BA=(D-Math.abs(la))*M,ho=Math.min(1.9,Math.max(0.2,BA-0.55)),salta=(x,z)=>{const k=1-Math.abs((x-cx)*ux+(z-cz)*uz-BA)/1.1;return k>0?0.72*k*k*(3-2*k):0;};   // para pasar la barrera hay que saltarla
        const LC=G.KL.clen*M*0.5+0.55,WC=G.KL.clen*M*0.21+0.55,CO=Math.cos(c.h),SI=Math.sin(c.h),libre=(x,z)=>{const f=(x-cx)*CO+(z-cz)*SI,l=-(x-cx)*SI+(z-cz)*CO,a=LC-Math.abs(f),b=WC-Math.abs(l);if(a<=0||b<=0)return [x,z];const F=a<b?Math.sign(f)*LC:f,E=a<b?l:Math.sign(l)*WC;return [cx+F*CO-E*SI,cz+F*SI+E*CO];};   // nadie se queda metido en el coche
        // va corriendo de un sitio a otro y al llegar hace lo suyo (dos posturas que se mezclan)
        const corre=(x0,z0,x1,z1,t0,T1,fin,fin2,mx,ox,oz,k1,k2)=>{const u=lim((Q-t0)/T1,0,1);if(Q<t0)return null;const e=u<0.8?u*1.125:0.9+0.1*suave((u-0.8)/0.2),x=mez(x0,x1,e),z=mez(z0,z1,e),l=Math.hypot(x1-x0,z1-z0);let r;if(u<1)pon(n++,x,z,r=Math.atan2(x1-x0,z1-z0),...zancada(e*l,K.cor0),k1,k2,salta(x,z));else pon(n++,x,z,r=Math.atan2(ox-x,oz-z),K[fin],K[fin2||fin],mx,k1,k2);return [x,z,u,r];};
        const N1='#ff6a13',N2='#f4f4f4',L=G.KL.clen*M,hu=(c.smk>0||Q<5.5)&&ro;
        for(const h of ro?[-1,1]:[1]){const [x1,z1]=libre(cx+tx*h*(L*0.46+(1.9-ho)*0.5)+ux*ho,cz+tz*h*(L*0.46+(1.9-ho)*0.5)+uz*ho),ba=0.5+0.5*Math.sin(t*2.6+h),r=corre(bx+tx*h*3.5,bz+tz*h*3.5,x1,z1,0.7+(h>0?0.35:0),1.9,'ext1','ext2',ba,cx,cz,N1,N2);
          if(r&&nx<NG){const w=r[3];mete(ext,nx++,r[0]+Math.sin(w)*0.40-Math.cos(w)*0.16,0.80,r[1]+Math.cos(w)*0.40+Math.sin(w)*0.16,w,0.5,0,1,cc.set('#c4120e'));
            if(r[2]>=1&&hu&&Q<4.4&&Math.random()<dt*17&&G.smoke.length<225){const a=w+(ba-0.5)*0.9,f=34+Math.random()*16;G.smoke.push({x:(r[0]+Math.sin(w)*0.7)/M,y:(r[1]+Math.cos(w)*0.7)/M,z:5,r:1.6,l:1,k:0.85,e:9,d:3,vx:Math.sin(a)*f,vy:Math.cos(a)*f});}}}
        {const a=C.ang[c.oi],f=0.5+0.5*Math.sin(t*6.5),r=corre(bx-Math.cos(a)*10,bz-Math.sin(a)*10,cx-Math.cos(a)*9+ux*ho,cz-Math.sin(a)*9+uz*ho,1.0,1.8,'ban1','ban2',f,cx-Math.cos(a)*34,cz-Math.sin(a)*34,'#ffd21a','#ff6a13');
          if(r&&nb<6){const u=r[2]<1,w=r[3],hx=u?0.30:mez(0.66,0.04,f),hy=u?1.0:mez(1.62,1.98,f),hz=0.18,X0=r[0]+Math.cos(w)*hx+Math.sin(w)*hz,Z0=r[1]-Math.sin(w)*hx+Math.cos(w)*hz,in1=u?0.5:mez(-1.05,0.75,f);
            qt.setFromEuler(e.set(0.25,w,in1));m4.compose(p.set(X0,hy,Z0),qt,s.setScalar(1));palo.setMatrixAt(nb,m4);palo.setColorAt(nb,cc.set('#d8d8d8'));p.set(0,0.42,0).applyQuaternion(qt).add(s.set(X0,hy,Z0));m4.compose(p,qt,s.setScalar(1));ban.setMatrixAt(nb,m4);ban.setColorAt(nb++,cc.set('#ffd400'));}}
        // el piloto
        if(!kart&&Q>T0&&n<NG-1){const q0=Q-T0,c2=(G.CARS[c.liv]||{}).c2||'#fff',B=SUBE[id],co=Math.cos(c.h),si=Math.sin(c.h);
          // lado por el que baja: el de la barrera. d: +1 a la derecha del coche en pantalla
          const d=-si*ux+co*uz>0?1:-1,pt=(f,l)=>[cx+co*f-si*l*d,cz+si*f+co*l*d],cara=Math.atan2(co,si),fuera=Math.atan2(-si*d,co*d);
          const sal=(T,x,z,y,r)=>{let i=0;while(i<TS.length-2&&TS[i+1]<=T)i++;pon(n++,x,z,r,K['s'+i],K['s'+(i+1)],lim((T-TS[i])/(TS[i+1]-TS[i]),0,1),c.color,c2,y);};
          let te,xe,ze,re;if(B&&vu<0.7&&q0>0.3&&nh<8){const [x,z]=pt(B.c[1],0);m4.compose(p.set(x,B.c[0]+(c.q3?c.q3.z*M:0),z),qt.identity(),s.set(B.c[2],0.27,B.c[2]));hue.setMatrixAt(nh++,m4);}
          if(vu>0.7){// volcado: sale gateando por debajo y se pone de pie
            const u=lim((q0-0.6)/2.4,0,1),[x,z]=pt(0,mez(0.35,2.3,u)),g2=0.5+0.5*Math.sin(u*15);[xe,ze]=pt(0,2.3);te=3.0;re=fuera;if(q0<0.6)continue;if(u<1)pon(n++,x,z,fuera,K.gatea1,K.gatea2,g2,c.color,c2);else{const T=2.06+(q0-3)*1;if(T<TFIN)sal(T,xe,ze,0,mez(fuera,fuera+Math.PI*0.9,suave((T-3)/0.8)));}te=3+TFIN-2.06;re=fuera+Math.PI*0.9;}
          else if(B){// monoplaza: se levanta, pasa al pontón y salta
            const sa=suave((q0-1.0)/0.45),v=lim((q0-1.68)/0.36,0,1),f=mez(B.pie[2],B.lado[1],sa),l=mez(mez(0,B.lado[0]*0.8,sa),1.55,v),y=mez(B.pie[1],B.al-0.09,sa)*(1-v*v)+(v>0&&v<1?0.22*v*(1-v)*4*(1-v):0),[x,z]=pt(f,l),gi=suave((q0-1.0)/0.5),r1=cara+Math.atan2(Math.sin(fuera-cara),Math.cos(fuera-cara))*gi,r2=r1+Math.PI*0.86*suave((q0-3.1)/0.8);[xe,ze]=[x,z];re=r2;te=TFIN;if(q0<TFIN)sal(q0,x,z,Math.max(0,y),r2);}
          else{// GT: por la puerta, agachado, y se incorpora
            const u=suave(q0/1.3),[x,z]=pt(-0.2,mez(0.55,1.65,u)),T=2.06+Math.max(0,q0-0.9);[xe,ze]=[x,z];const r2=fuera+Math.PI*0.86*suave((T-3.1)/0.8);re=r2;te=0.9+TFIN-2.06;if(q0<te)sal(T,x,z,0,r2);}
          // se va andando con un comisario
          const la2=(xe-cx)*tx+(ze-cz)*tz<0?-1:1,q1=q0-te,x2=bx+tx*2*la2,z2=bz+tz*2*la2,l=Math.hypot(x2-xe,z2-ze),VA=1.35,di=Math.atan2(x2-xe,z2-ze);
          if(q1>=0){const s0=Math.min(q1*VA*Math.min(1,0.4+q1),l),r=re+Math.atan2(Math.sin(di-re),Math.cos(di-re))*suave(q1/0.6);if(s0<l-0.05){const f=(s0/PASO%1)*NW,i=f|0;pon(n++,xe+(x2-xe)*s0/l,ze+(z2-ze)*s0/l,r,K['a'+i],K['a'+(i+1)%NW],f-i,c.color,c2,salta(xe+(x2-xe)*s0/l,ze+(z2-ze)*s0/l));}}
          if(ro&&Q>T0+0.6&&n<NG){const [gx,gz]=libre(xe+ux*1.0+tx*0.7*la2,ze+uz*1.0+tz*0.7*la2),s0=q1>0?Math.min(q1*VA*Math.min(1,0.4+q1),l):0;if(s0<l-0.05){if(s0>0.02){const f=((s0+0.4)/PASO%1)*NW,i=f|0;pon(n++,gx+(x2-xe)*s0/l,gz+(z2-ze)*s0/l,di,K['a'+i],K['a'+(i+1)%NW],f-i,N1,N2,salta(gx+(x2-xe)*s0/l,gz+(z2-ze)*s0/l));}else corre(bx+tx*1.2,bz+tz*1.2,gx,gz,T0+0.6,1.8,'guia1','guia2',0.5+0.5*Math.sin(t*2.2),xe,ze,N1,N2);}}}}
      if(nb){const P0=bg.attributes.position;for(let i=0;i<P0.count;i++){const x=b0.getX(i),y=b0.getY(i),k=x/0.85;P0.setXYZ(i,x*(1-0.06*k),y-0.10*k*k+0.03*k*Math.sin(t*11-x*7),0.13*k*Math.sin(t*13-x*8+y*2)+0.05*k*Math.sin(t*21-x*14));}P0.needsUpdate=true;bg.computeVertexNormals();}
      q.userData.sube(n);pla.forEach((o,k)=>{o.count=np[k];});ala.count=na;neu.count=ne;ext.count=nx;pie.count=ni;ban.count=palo.count=nb;hue.count=nh;for(const o of TOD){if(o.count){o.instanceMatrix.needsUpdate=true;if(o.instanceColor)o.instanceColor.needsUpdate=true;}}g.visible=np[0]+np[1]+np[2]+na+ne+n+ni>0;}};
  g.visible=false;return g;}
