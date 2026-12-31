const {chromium}=require('playwright');const fs=require('fs');
// node vrun.js <carpeta de salida>  → sc0.png, sc1.png (safety car, las dos fases de la luz) y reportero.png
(async()=>{const out=process.argv[2];const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--allow-file-access-from-files']});
const save=(n,d)=>fs.writeFileSync(out+'/'+n,Buffer.from(d.split(',')[1],'base64'));
let p=await b.newPage({viewport:{width:700,height:700}});p.on('pageerror',e=>console.log('E:',e.message));
await p.goto('file://'+__dirname+'/vrender2.html?m=sc&w=288&h=288');console.log('sc',await p.evaluate(()=>ready));for(const k of [0,1])save('sc'+k+'.png',await p.evaluate(k=>shotSC(k),k));await p.close();
await b.close()})();
