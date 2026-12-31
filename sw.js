// Aplicación instalable: siempre intenta traer la versión nueva de la red; si no hay conexión, usa la última guardada.
const CACHE='motorsport-driver-v1';
self.addEventListener('install',e=>{self.skipWaiting();});
self.addEventListener('activate',e=>{e.waitUntil(self.clients.claim());});
self.addEventListener('fetch',e=>{const r=e.request;if(r.method!=='GET'||new URL(r.url).pathname.includes('/api/'))return;const same=new URL(r.url).origin===location.origin;
  if(!same){e.respondWith(caches.match(r).then(c=>c||fetch(r).then(res=>{const cp=res.clone();caches.open(CACHE).then(k=>k.put(r,cp)).catch(()=>{});return res;})));return;}
  const page=r.mode==='navigate'||/\.(html|webmanifest|js)$/.test(new URL(r.url).pathname);
  if(page){e.respondWith(fetch(r,{cache:'no-store'}).then(res=>{const cp=res.clone();caches.open(CACHE).then(k=>k.put(r,cp)).catch(()=>{});return res;}).catch(()=>caches.match(r)));return;}
  // imágenes: primero la copia guardada (rápido) y se refresca por detrás
  e.respondWith(caches.match(r).then(c=>{const net=fetch(r).then(res=>{const cp=res.clone();caches.open(CACHE).then(k=>k.put(r,cp)).catch(()=>{});return res;}).catch(()=>c);return c||net;}));});
