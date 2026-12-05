const {chromium}=require('playwright');const fs=require('fs');
// node hbake.js <carpeta salida> [tamaño] [luces de oclusión]
(async()=>{const out=process.argv[2],sz=process.argv[3]||480,ao=process.argv[4]||24,view=process.argv[5]||'';const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--allow-file-access-from-files']});
const p=await b.newPage({viewport:{width:600,height:600}});p.on('pageerror',e=>console.log('E:',e.message));p.on('console',m=>console.log('C:',m.text()));
await p.goto('file://'+__dirname+'/hbake.html?sz='+sz+'&ao='+ao+'&view='+view);console.log(await p.evaluate(()=>ready));
const r=await p.evaluate(()=>bake());fs.mkdirSync(out,{recursive:true});fs.writeFileSync(out+'/luz.png',Buffer.from(r.lu.split(',')[1],'base64'));fs.writeFileSync(out+'/pos.png',Buffer.from(r.po.split(',')[1],'base64'));console.log('ms',r.ms);await b.close()})();
