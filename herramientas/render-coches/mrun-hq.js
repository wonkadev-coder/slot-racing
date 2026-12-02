const {chromium}=require('playwright');const fs=require('fs');
const M=process.env.MODEL||'f1';
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--allow-file-access-from-files']});
const p=await b.newPage({viewport:{width:700,height:700}});p.on('pageerror',e=>console.log('E:',e.message));p.on('console',m=>{if(m.type()==='error'||m.type()==='warning')console.log('C:',m.text().slice(0,900))});
const mode=process.argv[2];await p.goto('file://'+__dirname+'/mrender3.html?m='+M+(process.env.Q||''));console.log('tris por clase',JSON.stringify(await p.evaluate(()=>ready)));

if(mode==='preview'){for(const [n,a,z] of JSON.parse(process.argv[3])){const d=await p.evaluate(a=>preview(...a),[n,a,z]);fs.writeFileSync(`${__dirname}/../c3/p_${M}_${n}.png`,Buffer.from(d.split(',')[1],'base64'));}}
else{for(const n of process.argv.slice(3)){const t0=Date.now();const d=await p.evaluate(([n,k])=>atlas(n,k),[n,+(process.env.N||48)]);const out=`${process.argv[2]}/${M}-${n}.png`;fs.writeFileSync(out,Buffer.from(d.split(',')[1],'base64'));console.log(out,fs.statSync(out).size,(Date.now()-t0)/1000+'s');}}
await b.close()})();
