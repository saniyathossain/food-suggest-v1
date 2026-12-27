// Pathya without a line: keeps the page shell, the app's own files, the catalogue answers the server marks public and the pictures already
// seen, so what was opened before opens again offline or on a very slow line. Nothing personal is ever kept: /me, /auth, /admin and billing
// are passed through untouched, and an answer is kept only when the server itself calls it public.
const SHELL = 'pathya-shell-1';
const FILES = 'pathya-files-1';
const DATA = 'pathya-data-1';
const PICTURES = 'pathya-pictures-1';
const KEPT = { [FILES]: 400, [DATA]: 200, [PICTURES]: 150 };
/** How long a page waits for the server before the kept shell stands in. */
const PATIENCE_MS = 3500;
const PRIVATE = /^\/api\/v1\/(me|auth|admin|billing|medicines\/search)(\/|$)/;
const LOOSE = /^\/(favicon\.svg|theme\.js|icons\/|app\.(en|bn)\.webmanifest)/;

const filesOf = (html) => [...new Set(html.match(/\/assets\/[\w.-]+\.(?:js|css|woff2)/g) ?? [])];

async function trim(name) {
  const cache = await caches.open(name);
  const keys = await cache.keys();
  await Promise.all(keys.slice(0, Math.max(0, keys.length - KEPT[name])).map((key) => cache.delete(key)));
}

async function keep(name, request, response) {
  const cache = await caches.open(name);
  await cache.put(request, response);
  if (KEPT[name]) await trim(name);
}

async function keepFiles(addresses) {
  const cache = await caches.open(FILES);
  await Promise.all(addresses.map(async (address) => {
    if (await cache.match(address)) return;
    const response = await fetch(address).catch(() => undefined);
    if (response?.ok) await cache.put(address, response);
  }));
}

async function firstShell() {
  const response = await fetch('/', { credentials: 'omit' });
  if (!response.ok) return;
  const html = await response.clone().text();
  await keep(SHELL, '/', response);
  await keepFiles(filesOf(html));
}

self.addEventListener('install', (event) => {
  event.waitUntil(firstShell().catch(() => undefined).then(() => self.skipWaiting()));
});

self.addEventListener('activate', (event) => {
  const names = [SHELL, FILES, DATA, PICTURES];
  event.waitUntil(
    caches.keys()
      .then((all) => Promise.all(all.filter((name) => name.startsWith('pathya-') && !names.includes(name)).map((name) => caches.delete(name))))
      .then(() => self.registration.navigationPreload?.enable())
      .then(() => self.clients.claim()),
  );
});

// what the first page loaded before this worker took over
self.addEventListener('message', (event) => {
  if (Array.isArray(event.data?.files)) event.waitUntil(keepFiles(event.data.files.filter((file) => typeof file === 'string' && file.startsWith('/assets/'))));
});

/** A page: from the server; from the kept shell when the line is down or slower than a reader's patience. */
async function page(event) {
  const kept = () => caches.match('/', { cacheName: SHELL });
  const fresh = (async () => {
    const response = (await event.preloadResponse) ?? (await fetch(event.request));
    if (response.status === 200 && (response.headers.get('content-type') ?? '').startsWith('text/html')) await keep(SHELL, '/', response.clone());
    return response;
  })();
  event.waitUntil(fresh.catch(() => undefined));
  const slow = new Promise((resolve) => setTimeout(() => resolve(kept()), PATIENCE_MS));
  try {
    return (await Promise.race([fresh, slow])) ?? (await fresh);
  } catch (error) {
    const shell = await kept();
    if (shell) return shell;
    throw error;
  }
}

/** A file whose name changes with its content, or a picture: the kept copy is always right. */
async function once(event, name) {
  const found = await caches.match(event.request, { cacheName: name, ignoreVary: true });
  if (found) return found;
  const response = await fetch(event.request);
  if (response.ok && response.type === 'basic') event.waitUntil(keep(name, event.request, response.clone()));
  return response;
}

/** Catalogue answers: the server's; the kept one when it cannot be reached or takes longer than a reader's patience. */
async function answer(event) {
  const kept = () => caches.match(event.request, { cacheName: DATA, ignoreVary: true });
  const fresh = fetch(event.request).then((response) => {
    if (response.ok && (response.headers.get('cache-control') ?? '').startsWith('public')) event.waitUntil(keep(DATA, event.request, response.clone()));
    return response;
  });
  // a late answer is still kept for next time
  event.waitUntil(fresh.catch(() => undefined));
  let timer = 0;
  const slow = new Promise((resolve) => {
    timer = setTimeout(() => resolve(kept()), PATIENCE_MS);
  });
  try {
    return (await Promise.race([fresh, slow])) ?? (await fresh);
  } catch (error) {
    const found = await kept();
    if (found) return found;
    throw error;
  } finally {
    clearTimeout(timer);
  }
}

/** The mark, the theme script, the icons: the kept copy now, a new one for next time. */
async function loose(event) {
  const found = await caches.match(event.request, { cacheName: SHELL, ignoreVary: true });
  const fresh = fetch(event.request).then(async (response) => {
    if (response.ok) await keep(SHELL, event.request, response.clone());
    return response;
  });
  if (!found) return fresh;
  event.waitUntil(fresh.catch(() => undefined));
  return found;
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const address = new URL(request.url);
  if (request.method !== 'GET' || address.origin !== self.location.origin || request.headers.has('range')) return;
  const path = address.pathname;
  if (path.startsWith('/api/')) {
    if (!PRIVATE.test(path)) event.respondWith(answer(event));
    return;
  }
  if (path.startsWith('/assets/')) event.respondWith(once(event, FILES));
  else if (path.startsWith('/media/')) event.respondWith(once(event, PICTURES));
  else if (LOOSE.test(path)) event.respondWith(loose(event));
  else if (request.mode === 'navigate') event.respondWith(page(event));
});
