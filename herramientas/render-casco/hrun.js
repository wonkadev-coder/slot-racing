const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--allow-file-access-from-files']});
const p=await b.newPage({viewport:{width:600,height:600}});p.on('pageerror',e=>console.log('E:',e.message));
await p.goto('file://'+__dirname+'/hrender.html');console.log(JSON.stringify(await p.evaluate(()=>ready)));
const jobs=JSON.parse(process.argv[2]);for(const [name,yaw,pitch,mode,rot] of jobs){const d=await p.evaluate(a=>shot(...a),[yaw,pitch,mode,rot]);fs.writeFileSync(__dirname+'/../casco/'+name+'.png',Buffer.from(d.split(',')[1],'base64'));}
await b.close()})();
