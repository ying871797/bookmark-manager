// 后台服务脚本 - Manifest V3 service worker

// 主入口：先试 API，失败则用 DOM 抓取
// 注意：所有辅助函数定义在此函数内部，否则 chrome.scripting.executeScript 无法序列化它们
async function extractPageBookmarks(platform) {
  const bookmarks = [];
  const now = new Date().toISOString();
  const path = window.location.pathname;

  // 辅助：生成唯一 ID
  function hashUrl(url) {
    let h = 0;
    for (let i = 0; i < url.length; i++) { const c = url.charCodeAt(i); h = ((h << 5) - h) + c; h |= 0; }
    return platform + '_' + Math.abs(h).toString(36);
  }

  // === API 模式：知乎收藏 ===
  if (platform === 'zhihu') {
    const match = path.match(/\/collection\/(\d+)/);
    if (match) {
      try {
        const resp = await fetch(`https://www.zhihu.com/api/v4/collections/${match[1]}/items?offset=0&limit=50`, {
          credentials: 'include'
        });
        if (resp.ok) {
          const json = await resp.json();
          const apiResult = (json.data || []).map(item => {
            const content = item.content || item;
            const title = content.title || content.question?.title || '';
            const url = content.url || '';
            return { title, url };
          }).filter(b => b.title && b.url);
          if (apiResult.length > 0) {
            console.log('[收藏夹同步] 通过API获取到', apiResult.length, '条收藏');
            return apiResult.map(b => ({ id: hashUrl(b.url), title: b.title, url: b.url, description: '', thumbnail: '', platform, createdAt: now }));
          }
        }
      } catch (e) { console.warn('[收藏夹同步] API失败，回退DOM:', e); }
    }
  }

  // === API 模式：B站收藏 ===
  if (platform === 'bilibili') {
    const match = path.match(/\/medialist\/play\/(\d+)/);
    if (match) {
      try {
        const resp = await fetch(`https://api.bilibili.com/x/v2/medialist/resource/list?type=1&biz_id=${match[1]}&ps=50&pn=1`, {
          credentials: 'include'
        });
        if (resp.ok) {
          const json = await resp.json();
          if (json.code === 0) {
            const apiResult = (json.data?.media_list || []).map(item => ({
              title: item.title || item.original_title || '',
              url: item.link || `https://www.bilibili.com/video/${item.aid ? 'av' + item.aid : item.bvid}`,
              author: item.author || item.owner?.name || '',
              cover: item.cover || item.pic || '',
              playCount: item.play || 0,
            })).filter(b => b.title && b.url);
            if (apiResult.length > 0) {
              console.log('[收藏夹同步] 通过API获取到', apiResult.length, '条收藏');
              return apiResult.map(b => ({
                id: hashUrl(b.url),
                title: b.title + (b.author ? ' - ' + b.author : ''),
                url: b.url,
                description: b.playCount ? '播放量: ' + b.playCount : '',
                thumbnail: b.cover || '',
                platform, createdAt: now
              }));
            }
          }
        }
      } catch (e) { console.warn('[收藏夹同步] B站API失败，回退DOM:', e); }
    }
  }

  // === DOM 抓取模式（通用回退） ===
  console.log('[收藏夹同步] 使用DOM抓取模式');
  const seenUrls = new Set();

  function addBookmark(title, url, desc, thumbnail) {
    if (!title || !url || seenUrls.has(url)) return;
    seenUrls.add(url);
    bookmarks.push({
      id: hashUrl(url), title: title.trim(), url,
      description: (desc || '').substring(0, 200),
      thumbnail: thumbnail || '',
      platform, createdAt: now
    });
  }

  if (platform === 'zhihu') {
    // 找所有 h2.ContentItem-title a
    document.querySelectorAll('h2.ContentItem-title a, .ContentItem-title a').forEach(a => {
      addBookmark(a.textContent, a.href,
        a.closest('.ContentItem')?.querySelector('.RichContent-inner, .RichText')?.textContent,
        a.closest('.ContentItem')?.querySelector('img')?.src);
    });
    // 找所有包含知乎内容路径的链接
    document.querySelectorAll('a[href*="/question/"], a[href*="/answer/"], a[href*="/p/"], a[href*="/zvideo/"]').forEach(a => {
      addBookmark(a.textContent || a.title, a.href);
    });
  } else if (platform === 'bilibili') {
    // 找所有视频卡片链接
    document.querySelectorAll('a[href*="/video/"], a[href*="/bangumi/"]').forEach(a => {
      addBookmark(a.title || a.textContent?.trim(), a.href,
        a.closest('.video-card, .media-list-item')?.textContent?.trim(),
        a.closest('.video-card, .media-list-item')?.querySelector('img')?.src || a.querySelector('img')?.src);
    });
    // 找视频卡片标题元素
    document.querySelectorAll('.bili-video-card__title, .video-title').forEach(el => {
      const a = el.tagName === 'A' ? el : el.querySelector('a');
      if (a && a.href?.includes('/video/')) {
        addBookmark(a.textContent?.trim() || a.title, a.href);
      }
    });
  }

  console.log('[收藏夹同步] DOM抓取到', bookmarks.length, '条');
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
