// node comprime.mjs entrada.glb salida.glb · geometría comprimida para la web
import {NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';import {weld,prune,dedup,meshopt} from '@gltf-transform/functions';import {MeshoptEncoder} from 'meshoptimizer';
await MeshoptEncoder.ready;const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.encoder':MeshoptEncoder}),d=await io.read(process.argv[2]);
for(const m of d.getRoot().listMeshes())for(const p of m.listPrimitives()){if(m.getName()!=='cabeza')p.setAttribute('TEXCOORD_0',null);}
await d.transform(weld(),prune(),dedup(),meshopt({encoder:MeshoptEncoder,level:'high',quantizePosition:14,quantizeNormal:9,quantizeWeight:8}));await io.write(process.argv[3],d);
