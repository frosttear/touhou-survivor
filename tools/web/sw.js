// Only own this game's files, even on a shared github.io origin.
const scope = self.registration.scope;
const store = 'mist-lake-v1:' + scope;
const home = new URL('index.html', scope).href;
const asset = /^[a-z0-9_]+-[0-9a-f]{24}\.(?:wasm|bin|png|webp|(?:audio\.(?:position\.)?worklet\.)?js)$/;
self.addEventListener('install', event => event.waitUntil(self.skipWaiting()));
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));

async function navigate(request) {
    try {
        const response = await fetch(request, {cache:'no-store'});
        if (response.ok) return response;
        return (await caches.open(store)).match(home).then(old => old || response);
    } catch (err) {
        const old = await (await caches.open(store)).match(home);
        if (old) return old;
        throw err;
    }
}

const writes = new Map();
async function cached(request, event) {
    const cache = await caches.open(store).catch(() => null);
    const hit = cache && await cache.match(request).catch(() => null);
    if (hit) return hit;
    const response = await fetch(request);
    if (cache && response.status === 200) {
        // Let WebAssembly compile from the stream while Cache Storage writes its copy.
        const write = cache.put(request, response.clone()).catch(() => {})
            .finally(() => writes.delete(request.url));
        writes.set(request.url, write);
        event.waitUntil(write);
    }
    return response;
}

self.addEventListener('fetch', event => {
    const req = event.request;
    if (req.method !== 'GET' || !req.url.startsWith(scope)) return;
    const path = req.url.slice(scope.length).split('?')[0];
    if (req.mode === 'navigate' && (path === '' || path === 'index.html')) {
        event.respondWith(navigate(req));
    } else if (asset.test(path)) {
        event.respondWith(cached(req, event));
    }
});

async function commit({revision, required, keep}) {
    // A failed update never replaces the last playable offline entry.
    if (![...required, ...keep].every(path => asset.test(path))) return;
    const cache = await caches.open(store);
    const previous = await cache.match(home);
    const marker = '"revision":' + JSON.stringify(revision);
    if (previous && (await previous.text()).includes(marker)) return;
    const page = await fetch(home, {cache:'no-store'});
    if (!page.ok || !(await page.clone().text()).includes(marker)) return;
    for (const file of required) {
        const url = new URL(file, scope).href;
        if (writes.has(url)) await writes.get(url);
        if (!await cache.match(url)) await cache.add(url);
    }
    await cache.put(home, page);
    const live = new Set([home, ...[...required, ...keep].map(file => new URL(file, scope).href)]);
    for (const key of await cache.keys()) {
        if (!live.has(key.url)) await cache.delete(key);
    }
}

self.addEventListener('message', event => {
    if (event.data?.type === 'started') {
        event.waitUntil(commit(event.data).catch(err => console.warn('Offline update deferred', err)));
    }
});
