// Keeps one complete, versioned copy of the game so it starts offline. The build fills in the version and file list.
const CACHE = "wildborne-__VERSION__";
const FILES = __FILES__;
self.addEventListener("install", (e) => e.waitUntil(caches.open(CACHE).then((c) => c.addAll(FILES.map((f) => new Request(f, { cache: "reload" }))))));
self.addEventListener("activate", (e) => e.waitUntil((async () => {
  for (const k of await caches.keys()) if (k.startsWith("wildborne-") && k !== CACHE) await caches.delete(k);
  await self.clients.claim();
})()));
self.addEventListener("message", (e) => { if (e.data === "activate") self.skipWaiting(); });
self.addEventListener("fetch", (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== "GET" || url.origin !== location.origin) return;
  // Every file comes from the same version, so an update can never mix old and new parts.
  e.respondWith((async () => {
    const c = await caches.open(CACHE);
    const hit = await c.match(e.request.mode === "navigate" ? "./" : e.request, { ignoreSearch: true });
    return hit || fetch(e.request);
  })());
});
