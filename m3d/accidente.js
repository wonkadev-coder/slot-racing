// Lo que queda de un accidente: alerones, placas y fibra por el suelo, neumáticos de la barrera, los comisarios que acuden y el piloto que baja del coche. index.html mueve los trozos (PZS); aquí se dibujan.
import {T,M,lim,suave,rng} from './util.js';
import {grupo,FASES,zancada} from './gente.js';
import {POS} from './parada.js';
const P={quieto:POS.quieto,...FASES,extintor:{cad:[0,0.86,-0.12],esp:[0,1,0.32],cab:[0,-0.35,1],mi:[0.10,0.92,0.48],md:[-0.16,0.78,0.30],pi:[0.16,0.09,0.22],pd:[-0.16,0.09,-0.26],puno:1},agacha:POS.sostiene,brazos:{mi:[0.55,1.55,0.10],md:[-0.55,1.55,0.10],ci:[1,-0.2,0],cd:[-1,-0.2,0],puno:0.2},alto:{mi:[0.40,1.95,0.10],md:[-0.40,1.95,0.10],ci:[1,0,0.2],cd:[-1,0,0.2],puno:0.2},cabeza:POS.cabeza};
const K=Object.fromEntries(Object.keys(P).map((k,i)=>[k,i]));
export async function restos(){const g=new T.Group(),NG=26,q=await grupo(NG,Object.values(P),['cabeza','gorra','visera_gorra','pelo','ojos']);g.add(q);
  const une=l=>T.mergeGeometries(l.map(x=>{x.deleteAttribute("uv");return x.index?x.toNonIndexed():x;})),cj=(w,h,d,x,y,z,ry=0)=>new T.BoxGeometry(w,h,d).rotateY(ry).translate(x,y,z),mat=(r,m,o)=>new T.MeshStandardMaterial({color:'#fff',roughness:r,metalness:m,...o});
  const inst=(ge,ma,n)=>{const o=new T.InstancedMesh(ge,ma,n);o.frustumCulled=false;o.castShadow=o.receiveShadow=true;o.count=0;o.setColorAt(0,new T.Color(1,1,1));o.instanceMatrix.setUsage(T.DynamicDrawUsage);g.add(o);return o;};
  // placa partida: borde irregular y algo combada
  const pl=(()=>{const h=new T.Shape(),r=rng(5);[0,1,2,3,4,5,6].forEach(i=>{const a=i/7*6.283,k=0.75+r()*0.45;h[i?'lineTo':'moveTo'](Math.cos(a)*0.34*k,Math.sin(a)*0.2*k);});const e=new T.ExtrudeGeometry(h,{depth:0.018,bevelEnabled:false});e.rotateX(-Math.PI/2);const p=e.attributes.position;for(let i=0;i<p.count;i++)p.setY(i,p.getY(i)+p.getX(i)*p.getX(i)*0.45);e.computeVertexNormals();return une([e]);})();
  const pla=inst(pl,mat(0.35,0.1,{side:T.DoubleSide}),220);
  const ala=inst(une([cj(0.34,0.03,1.78,0,0.06,0),cj(0.16,0.025,0.70,-0.18,0.13,0.50),cj(0.16,0.025,0.70,-0.18,0.13,-0.50),cj(0.52,0.22,0.03,-0.06,0.13,0.89),cj(0.52,0.22,0.03,-0.06,0.13,-0.89),cj(0.22,0.05,0.10,-0.18,0.07,0.16,0.3),cj(0.22,0.05,0.10,-0.18,0.07,-0.16,-0.3)]),mat(0.3,0.15),24);
  const neu=inst(une([new T.TorusGeometry(0.25,0.10,8,20).rotateX(Math.PI/2)]),mat(0.85,0),40),ext=inst(une([new T.CylinderGeometry(0.075,0.075,0.42,10)]),mat(0.3,0.2),NG);
  const m4=new T.Matrix4(),p=new T.Vector3(),s=new T.Vector3(),qt=new T.Quaternion(),e=new T.Euler(0,0,0,'YXZ'),cc=new T.Color(),pon=q.userData.pon,NEG=new T.Color('#0d0e10');
  const mete=(o,i,x,y,z,ry,rx,rz,k,c)=>{m4.compose(p.set(x,y,z),qt.setFromEuler(e.set(rx,ry,rz)),s.setScalar(k));o.setMatrixAt(i,m4);if(c)o.setColorAt(i,c);};
  g.userData={q,sin:new Set(),tira(){q.userData.tira();for(const o of [pla,ala,neu,ext]){o.geometry.dispose();o.material.dispose();o.dispose();}},
    actualiza(G,t,dt,V){let np=0,na=0,ne=0,n=0,nx=0;const C=G.center,ve=(x,z)=>Math.hypot(x-V.x,z-V.z)<V.R+6,al=l=>lim(l/2,0.01,1);
      for(const d of G.PZS){if(d.k==='r')continue;const x=d.x*M,z=d.y*M;if(!ve(x,z))continue;const y=d.z*M;if(d.k==='a'){if(na<24)mete(ala,na++,x,Math.max(0,y-0.06),z,-d.h,0,d.t,al(d.l)*(d.w===2?0.62:1),cc.set(d.col));}else if(d.k==='n'){if(ne<40)mete(neu,ne++,x,Math.max(0.1,y-0.2),z,-d.h,d.t,0,al(d.l),cc.set(d.col).lerp(NEG,1));}
        else if(np<220)mete(pla,np++,x,Math.max(0.01,y-0.06),z,-d.h,d.t,0,(d.k==='c'?0.62:0.9)*d.r*al(d.l),d.k==='c'?NEG:cc.set(d.col));}
      for(const o of G.DEB){const r=rng((o.s*31)|0),c0=G.sample(C,(o.s+17)%C.len);if(!ve(c0.x*M,c0.y*M)&&Math.hypot(c0.x*M-V.x,c0.y*M-V.z)>V.R+30)continue;for(let i=0;i<16&&np<220;i++){const u=G.sample(C,(o.s+r()*34)%C.len),l=o.lat+(r()-0.5)*17;mete(pla,np++,(u.x-Math.sin(u.a)*l)*M,0.012,(u.y+Math.cos(u.a)*l)*M,r()*6,0,0,(0.5+r()*0.6)*al(o.t),i%3?NEG:cc.set(o.col||'#c33'));}}
      // comisarios: dos con extintor y uno que avisa; el piloto baja y se va tras la barrera
      const S=g.userData.sin;S.clear();for(const c of G.cars){if(!c.out||c.state!=='out'||c.oi==null)continue;const Q=c.oQ=(c.oQ||0)+dt,cx=c.x*M,cz=c.y*M,ro=c.out==='Accidente';const kart=G.KL.id==='kart';if(ro&&Q>3.6&&!kart)S.add(c);if(!ve(cx,cz)||n>NG-5)continue;
        const X=C.nx[c.oi],Z=C.ny[c.oi],la=(c.x-C.x[c.oi])*X+(c.y-C.y[c.oi])*Z,sg=la<0?-1:1,D=G.barrera(c.oi,sg)[0],ux=X*sg,uz=Z*sg,bx=cx+ux*(D-Math.abs(la)+9)*M,bz=cz+uz*(D-Math.abs(la)+9)*M,tx=-uz,tz=ux;
        const anda=(x0,z0,x1,z1,t0,T0,fin,fin2,mx,ox,oz,k1,k2,cara)=>{const u=lim((Q-t0)/T0,0,1),x=x0+(x1-x0)*u,z=z0+(z1-z0)*u;if(u<=0)return null;if(u<1)pon(n++,x,z,Math.atan2(x1-x0,z1-z0),...zancada(u*Math.hypot(x1-x0,z1-z0),K.cor0),k1,k2);else pon(n++,x,z,Math.atan2(ox-x,oz-z),K[fin],K[fin2||fin],mx,k1,k2);return [x,z,u];};
        const N1='#ff6a13',N2='#f4f4f4',L=G.KL.clen*M;
        for(const h of [-1,1]){const x1=cx+tx*h*L*0.42+ux*1.75,z1=cz+tz*h*L*0.42+uz*1.75,r=anda(bx+tx*h*3.5,bz+tz*h*3.5,x1,z1,1.0+(h>0?0.35:0),1.9,'extintor','extintor',0,cx,cz,N1,N2);if(r&&nx<NG){const w=Math.atan2(cx-r[0],cz-r[1]);mete(ext,nx++,r[0]+Math.sin(w)*0.42,0.82,r[1]+Math.cos(w)*0.42,w,0.5,0,1,cc.set('#c4120e'));if(r[2]>=1&&Q<7.5&&Math.random()<dt*22&&G.smoke.length<220)G.smoke.push({x:(r[0]+(cx-r[0])*0.6)/M,y:(r[1]+(cz-r[1])*0.6)/M,r:4,l:0.9,vx:(cx-r[0])*6,vy:(cz-r[1])*6});}}
        {const f=0.5+0.5*Math.sin(t*7);anda(bx-tx*9,bz-tz*9,cx-Math.cos(C.ang[c.oi])*8+ux*2.6,cz-Math.sin(C.ang[c.oi])*8+uz*2.6,1.4,1.8,'brazos','alto',f,cx-Math.cos(C.ang[c.oi])*30,cz-Math.sin(C.ang[c.oi])*30,'#ffd21a','#ff6a13');}
        if(Q>3.6&&n<NG&&!kart){const x0=cx+ux*0.9,z0=cz+uz*0.9;if(Q<5.4)pon(n++,x0,z0,Math.atan2(cx-x0,cz-z0),K.quieto,K.cabeza,ro?suave((Q-4)/0.6):0,c.color,(G.CARS[c.liv]||{}).c2||'#fff');else anda(x0,z0,bx+tx*2,bz+tz*2,5.4,4.5,'quieto','cabeza',0,cx,cz,c.color,(G.CARS[c.liv]||{}).c2||'#fff');}}
      q.userData.sube(n);pla.count=np;ala.count=na;neu.count=ne;ext.count=nx;for(const o of [pla,ala,neu,ext]){if(o.count){o.instanceMatrix.needsUpdate=true;if(o.instanceColor)o.instanceColor.needsUpdate=true;}}g.visible=np+na+ne+n>0;}};
  g.visible=false;return g;}
