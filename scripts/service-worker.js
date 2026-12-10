const scope = new URL(self.registration.scope)
const prefix = `flash-learn:${scope.pathname}:`
const currentCache = prefix + revision
const appShell = new URL('index.html', scope).href
const requests = precache.map(([path, integrity]) => new Request(new URL(path, scope), {
  cache: 'reload',
  integrity,
}))

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(currentCache)
    try {
      await cache.addAll(requests)
    } catch (error) {
      await caches.delete(currentCache)
      throw error
    }
    await self.skipWaiting()
  })())
})

async function previousCaches() {
  return (await caches.keys()).filter(key => key.startsWith(prefix) && key !== currentCache)
}

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    // Keep the previous build's hashed assets for pages finishing a load during activation.
    const previous = await previousCaches()
    await Promise.all(previous.slice(0, -1).map(key => caches.delete(key)))
    await self.clients.claim()
  })())
})

self.addEventListener('fetch', event => {
  const request = event.request
  const url = new URL(request.url)
  if (request.method !== 'GET' || url.origin !== scope.origin) return

  if (request.mode === 'navigate' && (url.pathname === scope.pathname || url.pathname === new URL(appShell).pathname)) {
    // The HTML and hashed assets must come from the same successfully cached build.
    event.respondWith((async () => (await caches.match(appShell, { cacheName: currentCache })) ?? fetch(request))())
  } else if (url.pathname.startsWith(scope.pathname)) {
    event.respondWith((async () => {
      const cached = await caches.match(request, { cacheName: currentCache })
      if (cached) return cached
      if (url.pathname.startsWith(scope.pathname + 'assets/')) {
        for (const cacheName of await previousCaches()) {
          const previous = await caches.match(request, { cacheName })
          if (previous) return previous
        }
      }
      return fetch(request)
    })())
  }
})
