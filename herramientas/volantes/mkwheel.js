const {chromium}=require('playwright'),fs=require('fs');
(async()=>{const b=await chromium.launch({args:['--allow-file-access-from-files','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});const p=await b.newPage({viewport:{width:1024,height:1024}});p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>{if(m.type()==='error')console.log('C',m.text())});
await p.goto('file://'+__dirname+'/wheel.html');await p.waitForFunction('window.ready',null,{timeout:60000});
for(const id of (process.argv[2]||'kart,f4,f1,gt,indy').split(',')){const d=await p.evaluate(i=>render(i),id);fs.writeFileSync('vol/'+id+'.png',Buffer.from(d.split(',')[1],'base64'));console.log(id);}
await b.close()})();
