// 后台服务脚本 - Manifest V3 service worker

// 此函数会被注入到页面中运行，通过 args 传入 platform
function extractPageBookmarks(platform) {
  const bookmarks = [];
  const now = new Date().toISOString();

  function hashUrl(url) {
    let h = 0;
    for (let i = 0; i < url.length; i++) { const c = url.charCodeAt(i); h = ((h << 5) - h) + c; h |= 0; }
    return platform + '_' + Math.abs(h).toString(36);
  }

  if (platform === 'zhihu') {
    document.querySelectorAll('.CollectionItem, .List-item').forEach(item => {
      const titleEl = item.querySelector('.ContentItem-title a, h2 a');
      const title = titleEl?.textContent?.trim();
      const url = titleEl?.href;
      if (!title || !url) return;
      const descEl = item.querySelector('.RichContent-inner, .content');
      const imgEl = item.querySelector('img');
      bookmarks.push({
        id: hashUrl(url), title, url,
        description: descEl?.textContent?.trim()?.substring(0, 200) || '',
        thumbnail: imgEl?.src || '',
        platform, createdAt: now
      });
    });
  } else if (platform === 'bilibili') {
    document.querySelectorAll('.small-item, .video-item, .fav-item').forEach(item => {
      const titleEl = item.querySelector('.title, .video-title, a[title]');
      const title = titleEl?.textContent?.trim() || titleEl?.getAttribute('title') || '';
      const linkEl = item.querySelector('a[href*="/video/"], a[href*="/bangumi/"]');
      const url = linkEl?.href;
      if (!title || !url) return;
      const authorEl = item.querySelector('.up-name, .author');
      const author = authorEl?.textContent?.trim() || '';
      const imgEl = item.querySelector('img');
      const playEl = item.querySelector('.play-text, .view-text');
      bookmarks.push({
        id: hashUrl(url),
        title: author ? title + ' - ' + author : title, url,
        description: playEl ? '播放量: ' + (playEl.textContent?.trim() || '') : '',
        thumbnail: imgEl?.src || '',
        platform, createdAt: now
      });
    });
  }
  return bookmarks;
}

// 连接Flutter应用
function connectToApp(timeout = 3000) {
  return new Promise((resolve, reject) => {
    let ws;
    try {
      ws = new WebSocket('ws://localhost:8765');
      const timer = setTimeout(() => { ws.close(); reject(new Error('连接超时')); }, timeout);
      ws.onopen = () => { clearTimeout(timer); resolve(ws); };
      ws.onerror = () => { clearTimeout(timer); reject(new Error('连接失败')); };
    } catch (e) { reject(e); }
  });
}

function detectPlatform(url) {
  if (!url) return null;
  if (url.includes('zhihu.com')) return 'zhihu';
  if (url.includes('bilibili.com')) return 'bilibili';
  return null;
}

async function extractFromTab(tabId, url) {
  const platform = detectPlatform(url);
  if (!platform) throw new Error('请在知乎或B站收藏页面使用此功能');

  const results = await chrome.scripting.executeScript({
    target: { tabId },
    func: extractPageBookmarks,
    args: [platform],
  });

  return results?.[0]?.result || [];
}

// 监听消息
chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
  switch (request.action) {
    case 'checkConnection':
      connectToApp()
        .then((ws) => { ws.close(); sendResponse({ connected: true }); })
        .catch(() => sendResponse({ connected: false }));
      break;

    case 'startSync':
      (async () => {
        const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
        if (!tab) { sendResponse({ success: false, error: '未找到活动标签页' }); return; }
        if (!tab.url) { sendResponse({ success: false, error: '无法获取页面地址' }); return; }

        const ws = await connectToApp();
        const bookmarks = await extractFromTab(tab.id, tab.url);

        console.log('[收藏夹同步] 提取到 ' + bookmarks.length + ' 条收藏');
        if (bookmarks.length > 0) {
          console.log('[收藏夹同步] 首条: ', bookmarks[0]);
          ws.send(JSON.stringify({
            type: 'sync_bookmarks',
            platform: bookmarks[0].platform || 'other',
            bookmarks
          }));
        } else {
          console.warn('[收藏夹同步] 未找到匹配的收藏内容，DOM选择器可能已失效');
        }
        ws.close();
        sendResponse({ success: true, count: bookmarks.length });
      })().catch((e) => sendResponse({ success: false, error: e.message }));
      break;

    case 'newBookmarks':
      connectToApp()
        .then((ws) => {
          ws.send(JSON.stringify({
            type: 'sync_bookmarks',
            platform: request.platform,
            bookmarks: request.bookmarks
          }));
          ws.close();
          sendResponse({ success: true });
        })
        .catch(() => sendResponse({ success: false, error: '无法连接到收藏夹管理器' }));
      break;

    default:
      sendResponse({ error: '未知请求' });
  }
  return true;
});

chrome.runtime.onInstalled.addListener(() => {
  console.log('收藏夹同步助手已安装');
});
