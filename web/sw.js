// 手语翻译 Service Worker v8.0.0
// 离线缓存策略：优先使用缓存，后台更新

const CACHE_NAME = 'sign-language-v8';
const ASSETS_TO_CACHE = [
  './',
  './sign_language_offline.html',
  './assets/help_docs.js',
  './assets/gesture_recognizer.task',
  './assets/vision_wasm_internal.js',
  './assets/vision_wasm_internal.wasm',
  './assets/app_icon.png',
];

// 安装时缓存核心资源
self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => {
      console.log('[SW] 正在缓存核心资源...');
      return cache.addAll(ASSETS_TO_CACHE.filter(url => {
        // 跳过大文件的初始缓存（WASM模型）
        return !url.endsWith('.task') && !url.endsWith('.wasm');
      }));
    }).then(() => {
      console.log('[SW] 核心资源缓存完成');
      self.skipWaiting();
    })
  );
});

// 激活时清理旧缓存
self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((cacheNames) => {
      return Promise.all(
        cacheNames
          .filter((name) => name !== CACHE_NAME)
          .map((name) => {
            console.log('[SW] 清理旧缓存:', name);
            return caches.delete(name);
          })
      );
    }).then(() => {
      console.log('[SW] Service Worker 已激活');
      return self.clients.claim();
    })
  );
});

// 拦截请求：缓存优先策略
self.addEventListener('fetch', (event) => {
  // 只处理同源请求
  if (!event.request.url.startsWith(self.location.origin)) return;

  event.respondWith(
    caches.match(event.request).then((cachedResponse) => {
      if (cachedResponse) {
        // 有缓存，后台更新
        const fetchPromise = fetch(event.request).then((networkResponse) => {
          if (networkResponse && networkResponse.status === 200) {
            const responseClone = networkResponse.clone();
            caches.open(CACHE_NAME).then((cache) => {
              cache.put(event.request, responseClone);
            });
          }
          return networkResponse;
        }).catch(() => cachedResponse);

        return cachedResponse; // 立即返回缓存
      }

      // 无缓存，从网络获取并缓存
      return fetch(event.request).then((networkResponse) => {
        if (!networkResponse || networkResponse.status !== 200 || networkResponse.type !== 'basic') {
          return networkResponse;
        }
        const responseClone = networkResponse.clone();
        caches.open(CACHE_NAME).then((cache) => {
          cache.put(event.request, responseClone);
        });
        return networkResponse;
      }).catch(() => {
        // 完全离线时，返回HTML主页
        if (event.request.mode === 'navigate') {
          return caches.match('./sign_language_offline.html');
        }
      });
    })
  );
});
