// MOM Wealth web app service worker. It makes the app installable and shows a friendly page when the
// phone is offline. It does not cache the app itself, so members always get the latest version.
const OFFLINE = "offline.html";
self.addEventListener("install", (e) => {
  e.waitUntil(caches.open("momwealth-offline-v1").then((c) => c.add(OFFLINE)).then(() => self.skipWaiting()));
});
self.addEventListener("activate", (e) => e.waitUntil(self.clients.claim()));
self.addEventListener("fetch", (e) => {
  if (e.request.mode !== "navigate") return; // everything else goes straight to the network
  e.respondWith(fetch(e.request).catch(() => caches.match(OFFLINE)));
});
