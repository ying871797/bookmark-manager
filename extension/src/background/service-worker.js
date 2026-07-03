// 收藏夹同步助手 - Service Worker (Manifest V3)

// ===== 注入到页面的采集函数（全部自包含，executeScript 可序列化） =====

async function extractPageBookmarks(platform) {
  const bookmarks = [];
  const now = new Date().toISOString();
  const seenUrls = new Set();

  function hashUrl(url) {
    let h = 0;
    for (let i = 0; i < url.length; i++) { const c = url.charCodeAt(i); h = ((h << 5) - h) + c; h |= 0; }
    return platform + '_' + Math.abs(h).toString(36);
  }

  function absUrl(url) {
    if (!url) return '';
    if (url.startsWith('http')) return url;
    if (url.startsWith('//')) return 'https:' + url;
    if (platform === 'zhihu') return 'https://www.zhihu.com' + url;
    return 'https://www.bilibili.com' + url;
  }

  function push(title, url, desc, thumb) {
    const u = absUrl(url);
    if (!title || !u || seenUrls.has(u)) return;
    seenUrls.add(u);
    bookmarks.push({
      id: hashUrl(u), title: title.trim(), url: u,
      description: (desc || '').substring(0, 200),
      thumbnail: thumb || '',
      platform, createdAt: now
    });
  }

  // ===== 知乎：API 全量同步 =====
  if (platform === 'zhihu') {
    try {
      const meResp = await fetch('https://www.zhihu.com/api/v4/me', { credentials: 'include' });
      if (!meResp.ok) throw new Error('获取用户信息失败 status=' + meResp.status);
      const me = await meResp.json();
      const urlToken = me.url_token;
      if (!urlToken) throw new Error('无法获取用户 url_token');

      // 获取所有收藏夹（分页）
      const collections = [];
      let colOff = 0;
      while (true) {
        const r = await fetch(`https://www.zhihu.com/api/v4/members/${urlToken}/favlists?offset=${colOff}&limit=20`, { credentials: 'include' });
        if (!r.ok) break;
        const d = await r.json();
        collections.push(...(d.data || []));
        if (d.paging?.is_end || collections.length >= 50) break;
        colOff += 20;
      }
      console.log('[收藏夹同步] 知乎: 获取到', collections.length, '个收藏夹');

      // 逐收藏夹获取内容（每夹最多 5 页 = 100 条）
      for (const col of collections) {
        let itemOff = 0;
        for (let pg = 0; pg < 5; pg++) {
          const r = await fetch(`https://www.zhihu.com/api/v4/collections/${col.id}/items?offset=${itemOff}&limit=20`, { credentials: 'include' });
          if (!r.ok) break;
          const d = await r.json();
          for (const item of (d.data || [])) {
            const c = item.content || item;
            const title = c.title || c.question?.title || '';
            const url = c.url || '';
            const desc = col.title + (c.excerpt ? ' · ' + c.excerpt : '');
            push(title, url, desc, '');
          }
          if (d.paging?.is_end) break;
          itemOff += 20;
        }
      }
      console.log('[收藏夹同步] 知乎API共获取', bookmarks.length, '条');
      if (bookmarks.length > 0) return bookmarks;
    } catch (e) { console.warn('[收藏夹同步] 知乎API失败，回退DOM:', e); }
  }

  // ===== B站：API 全量同步 =====
  if (platform === 'bilibili') {
    try {
      let uid = window.__INITIAL_STATE__?.mid;
      if (!uid) { const m = document.cookie.match(/DedeUserID=(\d+)/); uid = m?.[1]; }
      if (!uid) throw new Error('无法获取用户UID');

      const folderResp = await fetch(`https://api.bilibili.com/x/v3/fav/folder/created/list?up_mid=${uid}`, { credentials: 'include' });
      if (!folderResp.ok) throw new Error('获取收藏夹列表失败 status=' + folderResp.status);
      const fj = await folderResp.json();
      if (fj.code !== 0) throw new Error('获取收藏夹列表失败: ' + fj.message);
      const folders = fj.data || [];
      console.log('[收藏夹同步] B站: 获取到', folders.length, '个收藏夹');

      for (const folder of folders) {
        for (let pg = 1; pg <= 5; pg++) {
          const r = await fetch(
            `https://api.bilibili.com/x/v3/fav/resource/list?media_id=${folder.id}&ps=20&pn=${pg}&platform=web`,
            { credentials: 'include' }
          );
          if (!r.ok) break;
          const d = await r.json();
          if (d.code !== 0) break;
          for (const m of (d.data?.medias || [])) {
            const title = m.title || '';
            const url = m.link || (m.bvid ? `https://www.bilibili.com/video/${m.bvid}` : '');
            const desc = folder.title + (m.intro ? ' · ' + m.intro : '');
            const author = m.upper?.name || '';
            push(author ? title + ' - ' + author : title, url, desc, m.cover || '');
          }
          if (!d.data?.has_more) break;
        }
      }
      console.log('[收藏夹同步] B站API共获取', bookmarks.length, '条');
      if (bookmarks.length > 0) return bookmarks;
    } catch (e) { console.warn('[收藏夹同步] B站API失败，回退DOM:', e); }
  }

  // ===== DOM 抓取回退 =====
  console.log('[收藏夹同步] 使用DOM回退模式');

  if (platform === 'zhihu') {
    document.querySelectorAll('h2.ContentItem-title a, .ContentItem-title a').forEach(a => {
      push(a.textContent, a.href);
    });
    document.querySelectorAll('a[href*="/question/"], a[href*="/answer/"], a[href*="/p/"], a[href*="/zvideo/"]').forEach(a => {
      push(a.textContent || a.title, a.href);
    });
  } else if (platform === 'bilibili') {
    document.querySelectorAll('a[href*="/video/"], a[href*="/bangumi/"]').forEach(a => {
      push(a.title || a.textContent?.trim(), a.href);
    });
    document.querySelectorAll('.bili-video-card__title, .video-title').forEach(el => {
      const a = el.tagName === 'A' ? el : el.querySelector('a');
      if (a && a.href?.includes('/video/')) push(a.textContent?.trim() || a.title, a.href);
    });
  }

  console.log('[收藏夹同步] DOM回退获取', bookmarks.length, '条');
  return bookmarks;
}

// ===== 连接 Flutter 应用 =====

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
  if (!platform) throw new Error('请在知乎或B站页面使用此功能');

  try {
    const results = await chrome.scripting.executeScript({
      target: { tabId },
      func: extractPageBookmarks,
      args: [platform],
      world: 'MAIN',
    });
    return results?.[0]?.result || [];
  } catch (e) {
    console.warn('[收藏夹同步] world:MAIN 不支持，回退默认注入:', e);
    const results = await chrome.scripting.executeScript({
      target: { tabId },
      func: extractPageBookmarks,
      args: [platform],
    });
    return results?.[0]?.result || [];
  }
}

// ===== 消息监听 =====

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

        console.log('[收藏夹同步] 共提取', bookmarks.length, '条收藏');
        if (bookmarks.length > 0) {
          ws.send(JSON.stringify({
            type: 'sync_bookmarks',
            platform: bookmarks[0].platform || 'other',
            bookmarks
          }));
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
