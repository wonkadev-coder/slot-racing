const {chromium}=require('playwright');const fs=require('fs');
// node prun2.js <carpeta de salida>  → imágenes definitivas del decorado (los .glb ya están junto a prender.html)
(async()=>{const out=process.argv[2];const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--allow-file-access-from-files','--js-flags=--max-old-space-size=6000']});
const save=(n,d)=>fs.writeFileSync(out+'/'+n,Buffer.from(d.split(',')[1],'base64'));
const J=[['arbol',640,640,[['arbol-0','top',1.02,0],['arbol-2','top',1.02,2.2]]],['pino',640,640,[['arbol-1','top',0.5,0],['arbol-3','top',0.5,1.7]]],['pinomed',640,640,[['arbol-4','top',0.95,0]]],
 ['boxes',1600,520,[['boxes-top','top',0.31,0],['boxes-front','side',0.31,0]]],['grada',1600,760,[['grada-top','top',0.45,0],['grada-front','side',0.45,0],['grada-back','side',0.45,Math.PI]]],['barrera',1024,512,[['neum','top',0.48,0]]]];
for(const [m,w,h,shots] of J){const p=await b.newPage({viewport:{width:800,height:600}});p.on('pageerror',e=>console.log('E:',e.message));p.setDefaultTimeout(900000);
 await p.goto('file://'+__dirname+'/prender.html?m='+m+'&w='+w+'&h='+h);const bb=await p.evaluate(()=>ready);const cy=(bb.min[1]+bb.max[1])/2;
 for(const [n,v,half,yaw] of shots)save(n+'.png',await p.evaluate(([v,h,y,yaw])=>shot(v,h,0,y,0,yaw),[v,half,cy,yaw]));console.log(m,'ok');await p.close();}
await b.close()})();
