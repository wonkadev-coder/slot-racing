const {chromium}=require('playwright');const fs=require('fs');
// node prun.js <carpeta de modelos> <carpeta de salida> <modelo> [modelo…]  → vistas previas: <modelo>_top.png, _34.png, _side.png
(async()=>{const [src,out,...names]=process.argv.slice(2);const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--allow-file-access-from-files','--js-flags=--max-old-space-size=6000']});
const save=(n,d)=>fs.writeFileSync(out+'/'+n,Buffer.from(d.split(',')[1],'base64'));
for(const nm of names){const p=await b.newPage({viewport:{width:700,height:700}});p.on('pageerror',e=>console.log('E:',e.message));p.setDefaultTimeout(600000);
 try{fs.copyFileSync(src+'/'+nm+'.glb',__dirname+'/'+nm+'.glb');await p.goto('file://'+__dirname+'/prender.html?m='+nm+'&w=640&h=640');const bb=await p.evaluate(()=>ready);console.log(nm,JSON.stringify(bb));
  const cx=(bb.min[0]+bb.max[0])/2,cy=(bb.min[1]+bb.max[1])/2,cz=(bb.min[2]+bb.max[2])/2,half=Math.max(bb.max[0]-bb.min[0],bb.max[1]-bb.min[1],bb.max[2]-bb.min[2])*0.56;
  for(const v of ['top','34','side'])save(nm+'_'+v+'.png',await p.evaluate(([v,h,x,y,z])=>shot(v,h,x,y,z,0),[v,half,cx,cy,cz]));}catch(e){console.log(nm,'FALLO',String(e.message).slice(0,200));}
 await p.close();}
await b.close()})();
