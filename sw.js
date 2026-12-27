const C='btt-v1',G=[C,'btt-skins'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(C).then(c=>c.addAll(['./','manifest.webmanifest','icon-192.png','icon-512.png'])));self.skipWaiting()});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>!G.includes(x)).map(x=>caches.delete(x)))).then(()=>clients.claim()))});
const garde=(r,res)=>{if(res.ok){const cp=res.clone();caches.open(C).then(c=>c.put(r,cp)).catch(()=>{})}return res};
self.addEventListener('fetch',e=>{const r=e.request,u=new URL(r.url);if(r.method!='GET'||u.origin!=location.origin)return;
/* images des cartes : une image modifiée change de nom, donc on garde la copie de l'appareil et on ne la redemande jamais */
if(/\/images\d+\/[0-9a-f]+\.\w+$/.test(u.pathname)){e.respondWith(caches.match(r).then(m=>m||fetch(r).then(res=>garde(r,res))));return}
e.respondWith(fetch(r).then(res=>garde(r,res)).catch(()=>caches.match(r).then(m=>m||caches.match('./'))))});
