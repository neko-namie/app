// 猫になって歩く：圏外でもアプリを開けるようにするための仕組み（Service Worker）
// - アプリ本体：電波があれば最新を取りに行き、なければ保存しておいたものを使う
// - 地図の背景・スポットの写真・文字：一度見たものを保存しておき、圏外でも表示する
const SHELL = "neko-shell-v2", ASSET = "neko-asset-v2", TILE = "neko-tile-v1", PHOTO = "neko-photo-v1";
const KEEP = [SHELL, ASSET, TILE, PHOTO];
const LIBS = [
  "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css",
  "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js"
];

self.addEventListener("install", e => {
  e.waitUntil((async () => {
    const shell = await caches.open(SHELL);
    try { await shell.add(new Request(self.registration.scope, { cache: "reload" })); } catch (err) {}
    const asset = await caches.open(ASSET);
    await Promise.all(LIBS.map(u => asset.add(new Request(u, { mode: "cors" })).catch(() => {})));
    self.skipWaiting();
  })());
});

self.addEventListener("activate", e => {
  e.waitUntil((async () => {
    for (const k of await caches.keys()) if (!KEEP.includes(k)) await caches.delete(k);
    await self.clients.claim();
  })());
});

const wait = ms => new Promise(res => setTimeout(() => res(null), ms));

// アプリ本体：まずネットから。4秒たっても届かなければ保存分を出す
// （保存分がないとき＝初めて開くときは、時間がかかってもネットを待つ）
async function shell(req) {
  const cache = await caches.open(SHELL);
  const net = fetch(req).then(res => { if (res && res.ok) cache.put(self.registration.scope, res.clone()); return res; });
  net.catch(() => {});
  const first = await Promise.race([net.catch(() => null), wait(4000)]);
  if (first) return first;
  const saved = (await cache.match(self.registration.scope)) || (await cache.match(req, { ignoreSearch: true }));
  if (saved) return saved;
  try { return await net; } catch (err) { return Response.error(); }
}

// CORSで取り直す（中身の見えない応答は、保存容量を実際より大きく使ったことになるため）
const corsFetch = url => fetch(new Request(url, { mode: "cors", credentials: "omit" }));

// 保存分があればそれを使い、なければネットから取って保存する
async function cacheFirst(req, name, limit) {
  const cache = await caches.open(name);
  const hit = await cache.match(req.url);
  if (hit) return hit;
  try {
    const res = await corsFetch(req.url);
    if (res && res.ok) {
      await cache.put(req.url, res.clone());
      if (limit) trim(cache, limit);
    }
    return res;
  } catch (err) {
    try { return await fetch(req); } catch (e2) { return Response.error(); }
  }
}
async function trim(cache, limit) {
  const keys = await cache.keys();
  for (let i = 0; i < keys.length - limit; i++) await cache.delete(keys[i]);
}

// ライブラリ・文字の設定：保存分をすぐ返しつつ、裏で新しくする
async function staleWhileRevalidate(req) {
  const cache = await caches.open(ASSET);
  const hit = await cache.match(req.url);
  const net = corsFetch(req.url).then(res => { if (res && res.ok) cache.put(req.url, res.clone()); return res; }).catch(() => null);
  return hit || (await net) || Response.error();
}

self.addEventListener("fetch", e => {
  const req = e.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  const scope = new URL(self.registration.scope);
  if (req.mode === "navigate" && url.origin === scope.origin) { e.respondWith(shell(req)); return; }
  if (url.hostname === "cyberjapandata.gsi.go.jp" || url.hostname === "basemaps.cartocdn.com" || /(^|\.)tile\.openstreetmap\.org$/.test(url.hostname)) { e.respondWith(cacheFirst(req, TILE, 800)); return; }
  if (url.pathname.includes("/storage/v1/object/public/") && /\.jpe?g$/i.test(url.pathname)) { e.respondWith(cacheFirst(req, PHOTO, 1200)); return; }
  if (url.hostname === "fonts.gstatic.com") { e.respondWith(cacheFirst(req, ASSET, 0)); return; }   // 文字のファイルは中身が変わらない
  if (url.hostname === "cdnjs.cloudflare.com" || url.hostname === "fonts.googleapis.com") { e.respondWith(staleWhileRevalidate(req)); return; }
  // それ以外（Supabaseのデータ・音声など）はそのまま通す
});
