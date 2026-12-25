// extrae los textos visibles: literales de cadena del script y textos del HTML estático
const fs=require('fs'),acorn=require('acorn');const src=fs.readFileSync('/home/user/slot-racing/index.html','utf8');
const out=new Set();const add=t=>{for(let seg of t.replace(/<style[\s\S]*?<\/style>/g,'').split(/<[^>]*>|<[^>]*$|^[^<]*>/)){seg=seg.replace(/&nbsp;/g,' ').replace(/\s+/g,' ').trim();if(seg.length<2)continue;if(!/[A-Za-zÁÉÍÓÚáéíóúñÑ]{2}/.test(seg))continue;out.add(seg);}};
const m=[...src.matchAll(/<script>([\s\S]*?)<\/script>/g)];let html=src;
for(const x of m){html=html.replace(x[0],'');const ast=acorn.parse(x[1],{ecmaVersion:2022});
 (function walk(n,par){if(!n||typeof n!=='object')return;if(Array.isArray(n)){n.forEach(c=>walk(c,par));return;}
  if(n.type==='Literal'&&typeof n.value==='string'){if(!(par&&par.type==='Property'&&par.key===n&&!par.computed))add(n.value);}
  else if(n.type==='TemplateElement')add(n.value.cooked);
  for(const k in n)if(k!=='type'&&n[k]&&typeof n[k]==='object')walk(n[k],n);})(ast,null);}
add(html.replace(/<style[\s\S]*?<\/style>/g,''));for(const a of html.matchAll(/(?:placeholder|title|aria-label)="([^"]+)"/g))add(a[1]);
const L=[...out];fs.writeFileSync(process.argv[2],JSON.stringify(L,null,0));console.log(L.length,L.join('').length);
