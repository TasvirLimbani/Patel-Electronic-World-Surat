// Replaces Flutter's caching service worker (the app is built with
// --pwa-strategy=none). Browsers that still run the old worker pick this one
// up, which deletes the stale caches, unregisters itself and reloads open
// tabs so they load the latest deploy from the network.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) await caches.delete(key);
    await self.registration.unregister();
    for (const client of await self.clients.matchAll({ type: 'window' })) {
      client.navigate(client.url);
    }
  })());
});
