// Prepara los modelos 3D del juego web a partir de los de godot/assets: varios niveles de detalle, geometría comprimida y texturas WebP.
// Uso: node modelos.mjs entrada.glb salida(sin extensión) '{"lod":[[carroceria,rueda],…],"tex":[color,normal,orm]}'
import {NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {weld,quantize,reorder,meshopt,prune,dedup} from '@gltf-transform/functions';
import {MeshoptSimplifier,MeshoptEncoder,MeshoptDecoder} from 'meshoptimizer';import sharp from 'sharp';import fs from 'fs';
MeshoptSimplifier.useExperimentalFeatures=true;await MeshoptSimplifier.ready;await MeshoptEncoder.ready;await MeshoptDecoder.ready;
const [,,src,out,js]=process.argv,cf=JSON.parse(js),io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.encoder':MeshoptEncoder,'meshopt.decoder':MeshoptDecoder});
{const d=await io.read(src),m=d.getRoot().listMaterials()[0],T=[['c',m.getBaseColorTexture()],['n',m.getNormalTexture()],['r',m.getMetallicRoughnessTexture()]];
 for(let i=0;i<3;i++){const [k,t]=T[i];if(!cf.tex[i]||!t)continue;await sharp(Buffer.from(t.getImage())).resize(cf.tex[i],cf.tex[i],{kernel:'lanczos3'}).webp({quality:k==='c'?82:k==='n'?84:74,effort:5}).toFile(out+'-'+k+'.webp');}}
const TX=await sharp(Buffer.from((await io.read(src)).getRoot().listMaterials()[0].getBaseColorTexture().getImage())).resize(1024,1024).removeAlpha().raw().toBuffer();
for(let l=0;l<cf.lod.length;l++){const d=await io.read(cf.src?.[l]||src),R=d.getRoot();
 for(const t of R.listTextures())t.dispose();
 await d.transform(weld());
 for(const nd of R.listNodes()){const me=nd.getMesh();if(!me)continue;const want=cf.lod[l][/rueda/.test(nd.getName())?1:0];if(!want)continue;
  for(const p of me.listPrimitives()){const P=p.getAttribute('POSITION').getArray(),N=p.getAttribute('NORMAL').getArray(),U=p.getAttribute('TEXCOORD_0').getArray(),I=new Uint32Array(p.getIndices().getArray()),n=P.length/3;
   const A=new Float32Array(n*5);for(let i=0;i<n;i++){A[i*5]=N[i*3];A[i*5+1]=N[i*3+1];A[i*5+2]=N[i*3+2];A[i*5+3]=U[i*2];A[i*5+4]=U[i*2+1];}
   // se sube el error permitido poco a poco: de golpe, la poda se lleva piezas enteras
   const FP=new Float32Array(P);let J=I,err=0,sl=0;
   for(let e=0.004;e<0.3&&J.length>want*3*1.12;e*=1.35){const [K,q]=MeshoptSimplifier.simplifyWithAttributes(I,FP,3,A,5,l>1?[0.05,0.05,0.05,0.1,0.1]:[0.25,0.25,0.25,0.6,0.6],null,Math.min(I.length,want*3),e,['Prune']);
    if(K.length<want*3*0.6)break;J=K;err=q;}
   // si no llega, la simplificación «a lo bruto» (ignora la topología): solo para coches lejanos
   if(l&&J.length>want*3*1.3){[J,err]=MeshoptSimplifier.simplifySloppy(I,FP,3,null,want*3,0.5);sl=1;}
   p.setIndices(d.createAccessor().setType('SCALAR').setArray(new Uint32Array(J)).setBuffer(R.listBuffers()[0]));
   // con la textura rota por la simplificación bruta, el color va en los vértices (media de 9 puntos de la textura)
   if(sl){const V=new Uint8Array(n*4),L=v=>{v/=255;return v<=0.04045?v/12.92:((v+0.055)/1.055)**2.4;};for(let i=0;i<n;i++){let q=[0,0,0];for(let a=-1;a<2;a++)for(let b=-1;b<2;b++){const x=Math.min(1023,Math.max(0,Math.round(U[i*2]*1024)+a)),y=Math.min(1023,Math.max(0,Math.round(U[i*2+1]*1024)+b)),o=(y*1024+x)*3;for(let k=0;k<3;k++)q[k]+=L(TX[o+k])/9;}
     for(let k=0;k<3;k++)V[i*4+k]=Math.round(q[k]*255);V[i*4+3]=255;}
    p.setAttribute('COLOR_0',d.createAccessor().setType('VEC4').setNormalized(true).setArray(V).setBuffer(R.listBuffers()[0]));}
   console.log(out.split('/').pop(),'lod'+l,nd.getName(),I.length/3,'→',J.length/3,'err',err.toFixed(4));}}
 await d.transform(prune({keepAttributes:true}),dedup(),meshopt({encoder:MeshoptEncoder,level:'high',quantizePosition:14,quantizeNormal:10,quantizeTexcoord:13}));
 await io.write(out+'-'+l+'.glb',d);}
