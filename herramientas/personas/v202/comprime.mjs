// node comprime.mjs entrada.glb salida.glb · geometría comprimida para la web, conservando atributos propios y deformaciones
import {NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';import {weld,prune,dedup,meshopt} from '@gltf-transform/functions';import {MeshoptEncoder} from 'meshoptimizer';
await MeshoptEncoder.ready;const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.encoder':MeshoptEncoder}),d=await io.read(process.argv[2]);
await d.transform(weld(),prune({keepAttributes:true,keepExtras:true}),dedup(),meshopt({encoder:MeshoptEncoder,level:'high',quantizePosition:14,quantizeNormal:8,quantizeTexcoord:12,quantizeGeneric:8}));await io.write(process.argv[3],d);
