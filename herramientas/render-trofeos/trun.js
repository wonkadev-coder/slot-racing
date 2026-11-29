const {chromium}=require('playwright');const fs=require('fs');
// node trun.js <carpeta de salida> [prueba]  → copa.png (trofeo de campeón) y trofeo-g/s/b.png (oro, plata y bronce)
(async()=>{const out=process.argv[2],test=process.argv[3];const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--allow-file-access-from-files']});
const save=(n,d)=>fs.writeFileSync(out+'/'+n,Buffer.from(d.split(',')[1],'base64'));
let p=await b.newPage({viewport:{width:900,height:900}});p.on('pageerror',e=>console.log('E:',e.message));
await p.goto('file://'+__dirname+'/trender.html?m=trofeo_c&w=300&h=520');console.log('campeón',JSON.stringify(await p.evaluate(()=>ready)));
const CB=+(process.env.CB||-0.62),WB=+(process.env.WB||-0.6);
if(test){for(const y of [0,0.6,1.57])save('t_c_'+y+'.png',await p.evaluate(([y,b])=>shot('g',y,0.22,b,1.0,0),[y,CB]));}
save('copa.png',await p.evaluate(b=>shot('g',0.35,0.2,b,1.04,0),CB));await p.close();
p=await b.newPage({viewport:{width:900,height:900}});p.on('pageerror',e=>console.log('E:',e.message));
await p.goto('file://'+__dirname+'/trender.html?m=trofeo_w&w=300&h=340');console.log('victoria',JSON.stringify(await p.evaluate(()=>ready)));
for(const k of ['g','s','b'])save('trofeo-'+k+'.png',await p.evaluate(([k,b])=>shot(k,0.35,0.22,b,1.12,0),[k,WB]));
await p.close();await b.close()})();
