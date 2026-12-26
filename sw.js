// Keeps the game on the device so it opens with no internet. Each version lives in its own folder.
const V = '0.2.0-3943d59c', D = 'game-0.2.0-3943d59c/', C = 'seventh-name-' + V;
const FILES = ['./', 'manifest.webmanifest', 'icon-180.png', 'icon-192.png', 'icon-512.png', 'icon-mask.png', 'share.jpg', D + 'index.js', D + 'index.wasm', D + 'index.pck', D + 'index.audio.worklet.js', D + 'index.audio.position.worklet.js'];
self.addEventListener('install', (e) => e.waitUntil((async () => {
  const page = await fetch('./', { cache: 'reload' });
  if (!page.ok || !(await page.clone().text()).includes('data-v="' + V + '"')) throw new Error('new page not ready');
  const c = await caches.open(C); await c.put('./', page); await c.addAll(FILES.slice(1)); await self.skipWaiting();
})()));
self.addEventListener('activate', (e) => e.waitUntil(caches.keys().then((k) => Promise.all(k.filter((n) => n.startsWith('seventh-name-') && n !== C).map((n) => caches.delete(n)))).then(() => self.clients.claim())));
const newest = () => new Promise((ok, no) => { setTimeout(no, 4000); fetch('./', { cache: 'no-cache' }).then((r) => (r.ok ? ok(r) : no()), no); });
self.addEventListener('fetch', (e) => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  const nav = e.request.mode === 'navigate';
  const saved = () => caches.open(C).then((c) => c.match(nav ? './' : e.request, { ignoreSearch: true })).then((r) => r || fetch(e.request));
  e.respondWith(nav ? newest().catch(saved) : saved());
});
