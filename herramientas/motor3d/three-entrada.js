// Lo que el motor 3D usa de Three.js, en un solo archivo: npx esbuild three-entrada.js --bundle --minify --format=esm --outfile=../../m3d/three.js
export * from 'three';
export {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js';
export {MeshoptDecoder} from 'three/examples/jsm/libs/meshopt_decoder.module.js';
export {mergeGeometries} from 'three/examples/jsm/utils/BufferGeometryUtils.js';
export {EffectComposer} from 'three/examples/jsm/postprocessing/EffectComposer.js';
export {RenderPass} from 'three/examples/jsm/postprocessing/RenderPass.js';
export {ShaderPass} from 'three/examples/jsm/postprocessing/ShaderPass.js';
export {UnrealBloomPass} from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
