// 理财本 Service Worker — 网络优先，离线兜底
// 策略：页面(navigate)请求走网络，成功即更新缓存并返回；失败才回退缓存，保证手机端打开永远是最新版本
const CACHE = 'ledger-app-v9';
const PRECACHE = ['./', './index.html', './ledger.html', './icon.svg', './icon.png'];

self.addEventListener('install', (e) => {
  e.waitUntil(
    caches.open(CACHE).then((c) => c.addAll(PRECACHE)).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  // 只处理页面导航（打开/刷新页面）：网络优先、失败回退缓存
  if (req.mode === 'navigate') {
    e.respondWith(
      fetch(req)
        .then((res) => {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put(req, copy));
          return res;
        })
        .catch(() => caches.match(req).then((m) => m || caches.match('./ledger.html')))
    );
    return;
  }
  // 行情 / AI / JSONP 等外部请求不拦截，交给浏览器默认处理
});
