// 收藏夹同步助手 - Service Worker (Manifest V3) // build:2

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
      const ref = window.location.href;
      const apiHeaders = { 'Referer': ref, 'Origin': 'https://www.bilibili.com', 'User-Agent': 'Mozilla/5.0' };
      // MD5 实现（基于 public domain 代码）
      function md5(s) {
        function md5cycle(x,k) {
          var a=x[0],b=x[1],c=x[2],d=x[3];
          a=ff(a,b,c,d,k[0],7,680876936);d=ff(d,a,b,c,k[1],12,3896449713);c=ff(c,d,a,b,k[2],17,606105819);b=ff(b,c,d,a,k[3],22,3250441966);
          a=ff(a,b,c,d,k[4],7,4118548399);d=ff(d,a,b,c,k[5],12,1200080426);c=ff(c,d,a,b,k[6],17,2821735955);b=ff(b,c,d,a,k[7],22,4249261313);
          a=ff(a,b,c,d,k[8],7,1770035416);d=ff(d,a,b,c,k[9],12,2336552872);c=ff(c,d,a,b,k[10],17,4294925233);b=ff(b,c,d,a,k[11],22,2304563134);
          a=ff(a,b,c,d,k[12],7,1804603682);d=ff(d,a,b,c,k[13],12,4254626195);c=ff(c,d,a,b,k[14],17,2792965006);b=ff(b,c,d,a,k[15],22,1236535329);
          a=gg(a,b,c,d,k[1],5,4129170786);d=gg(d,a,b,c,k[6],9,3225465664);c=gg(c,d,a,b,k[11],14,643717713);b=gg(b,c,d,a,k[0],20,3921069994);
          a=gg(a,b,c,d,k[5],5,3593408605);d=gg(d,a,b,c,k[10],9,38016083);c=gg(c,d,a,b,k[15],14,3634488961);b=gg(b,c,d,a,k[4],20,3889429448);
          a=gg(a,b,c,d,k[9],5,568446438);d=gg(d,a,b,c,k[14],9,3275163606);c=gg(c,d,a,b,k[3],14,4107603335);b=gg(b,c,d,a,k[8],20,1163531501);
          a=gg(a,b,c,d,k[13],5,2850285829);d=gg(d,a,b,c,k[2],9,4243563512);c=gg(c,d,a,b,k[7],14,1735328473);b=gg(b,c,d,a,k[12],20,2368359562);
          a=hh(a,b,c,d,k[5],4,4294588738);d=hh(d,a,b,c,k[8],11,2272392833);c=hh(c,d,a,b,k[11],16,1839030562);b=hh(b,c,d,a,k[14],23,4259657740);
          a=hh(a,b,c,d,k[1],4,2763975236);d=hh(d,a,b,c,k[4],11,1272893353);c=hh(c,d,a,b,k[7],16,4139469664);b=hh(b,c,d,a,k[10],23,3200236656);
          a=hh(a,b,c,d,k[13],4,681279174);d=hh(d,a,b,c,k[0],11,3936430074);c=hh(c,d,a,b,k[3],16,3572445317);b=hh(b,c,d,a,k[6],23,76029189);
          a=hh(a,b,c,d,k[9],4,3654602809);d=hh(d,a,b,c,k[12],11,3873151461);c=hh(c,d,a,b,k[15],16,530742520);b=hh(b,c,d,a,k[2],23,3299628645);
          a=ii(a,b,c,d,k[0],6,4294965237);d=ii(d,a,b,c,k[7],10,4089657833);c=ii(c,d,a,b,k[14],15,3136474681);b=ii(b,c,d,a,k[5],21,3189325238);
          a=ii(a,b,c,d,k[12],6,3225465664);d=ii(d,a,b,c,k[3],10,643717713);c=ii(c,d,a,b,k[10],15,3921069994);b=ii(b,c,d,a,k[1],21,3593408605);
          a=ii(a,b,c,d,k[8],6,38016083);d=ii(d,a,b,c,k[15],10,3634488961);c=ii(c,d,a,b,k[6],15,3889429448);b=ii(b,c,d,a,k[13],21,568446438);
          a=ii(a,b,c,d,k[4],6,3275163606);d=ii(d,a,b,c,k[11],10,4107603335);c=ii(c,d,a,b,k[2],15,1163531501);b=ii(b,c,d,a,k[9],21,2850285829);
          x[0]=add32(a,x[0]);x[1]=add32(b,x[1]);x[2]=add32(c,x[2]);x[3]=add32(d,x[3]);
        }
        function cmn(q,a,b,x,s,t){a=add32(add32(a,q),add32(x,t));return add32(a<<s|a>>>32-s,b)}
        function ff(a,b,c,d,x,s,t){return cmn(b&c|~b&d,a,b,x,s,t)}
        function gg(a,b,c,d,x,s,t){return cmn(b&d|c&~d,a,b,x,s,t)}
        function hh(a,b,c,d,x,s,t){return cmn(b^c^d,a,b,x,s,t)}
        function ii(a,b,c,d,x,s,t){return cmn(c^(b|~d),a,b,x,s,t)}
        function add32(a,b){return a+b&4294967295}
        function md51(s){var n=s.length,state=[1732584193,4023233417,2562383102,271733878],i;for(i=64;i<=s.length;i+=64){md5cycle(state,md5blk(s.substring(i-64,i)));}s=s.substring(i-64);var tail=[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0];for(i=0;i<s.length;i++)tail[i>>2]|=s.charCodeAt(i)<<(i%4*8);tail[i>>2]|=128<<(i%4*8);if(i>55){md5cycle(state,tail);tail=[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]}tail[14]=n*8;md5cycle(state,tail);return state}
        function md5blk(s){var i,blk=Array(16);for(i=0;i<64;i+=4)blk[i>>2]=s.charCodeAt(i)+(s.charCodeAt(i+1)<<8)+(s.charCodeAt(i+2)<<16)+(s.charCodeAt(i+3)<<24);return blk}
        var state=md51(s);return('0000000'+(state[1]>>>0).toString(16)).slice(-8)+('0000000'+(state[0]>>>0).toString(16)).slice(-8)+('0000000'+(state[3]>>>0).toString(16)).slice(-8)+('0000000'+(state[2]>>>0).toString(16)).slice(-8);
      }

      console.log('[收藏夹同步] B站尝试读取内部状态');
      console.log('[收藏夹同步] __INITIAL_STATE__ 键:', Object.keys(window.__INITIAL_STATE__ || {}).join(','));
      const is = window.__INITIAL_STATE__ || {};
      // 暴力搜索所有深层可能的收藏夹列表
      let folders = null;
      for (const key of Object.keys(is)) {
        const v = is[key];
        if (Array.isArray(v) && v.length > 0 && v[0].id && v[0].media_id !== undefined) { folders = v; break; }
        if (v && typeof v === 'object' && !Array.isArray(v)) {
          for (const k2 of Object.keys(v)) {
            const v2 = v[k2];
            if (Array.isArray(v2) && v2.length > 0 && v2[0].media_id) { folders = v2; break; }
            if (Array.isArray(v2) && v2.length > 0 && v2[0].id && v2[0].title) { folders = v2; break; }
          }
          if (folders) break;
        }
      }
      if (folders) {
        console.log('[收藏夹同步] B站从页面状态找到', folders.length, '个收藏夹');
      } else {
        let uid = window.__INITIAL_STATE__?.mid;
        if (!uid) { const m = document.cookie.match(/DedeUserID=(\d+)/); uid = m?.[1]; }
        if (!uid) {
          const navResp = await fetch('https://api.bilibili.com/x/web-interface/nav', { credentials: 'include', headers: apiHeaders });
          if (navResp.ok) { const navData = await navResp.json(); uid = navData.data?.mid; }
        }
        if (!uid) throw new Error('无法获取用户UID');
        console.log('[收藏夹同步] B站UID=', uid);

        // 获取 WBI 密钥并构造 mix_key
        let mix_key = '';
        try {
          const navResp2 = await fetch('https://api.bilibili.com/x/web-interface/nav', { credentials: 'include', headers: apiHeaders });
          const navData = await navResp2.json();
          const imgKey = (navData.data?.wbi_img_url || '').split('/').pop().split('.')[0];
          const subKey = (navData.data?.wbi_img_sub_url || '').split('/').pop().split('.')[0];
          mix_key = md5(subKey + imgKey);
          console.log('[收藏夹同步] B站WBI密钥获取成功');
        } catch (e) { console.warn('[收藏夹同步] B站WBI密钥获取失败，使用无签名请求:', e); }

        // WBI 签名
        function signParams(params) {
          const sorted = Object.keys(params).sort().reduce((a, k) => { a[k] = params[k]; return a; }, {});
          sorted.wts = Math.floor(Date.now() / 1000);
          const query = Object.entries(sorted).map(([k, v]) => `${k}=${encodeURIComponent(v)}`).join('&');
          sorted.w_rid = md5(query + mix_key);
          return sorted;
        }

        // 从页面 URL 提取 fid，直接查收藏夹内容
        const pageFid = (window.location.href.match(/[?&]fid=(\d+)/) || [])[1] || '';
        console.log('[收藏夹同步] B站当前页面fid:', pageFid || '无');

        if (pageFid) {
          // 直接用当前页面 fid + WBI 查询
          const params = { media_id: pageFid, ps: '50', pn: '1', platform: 'web' };
          const finalParams = mix_key ? signParams(params) : params;
          const query = Object.entries(finalParams).map(([k, v]) => `${k}=${encodeURIComponent(v)}`).join('&');
          const r = await fetch(`https://api.bilibili.com/x/v3/fav/resource/list?${query}`, { credentials: 'include', headers: apiHeaders });
          if (r.ok) {
            const d = await r.json();
            if (d.code === 0 && d.data?.medias?.length > 0) {
              folders = [{ id: parseInt(pageFid), title: d.data.info?.title || '当前收藏夹', medias: d.data.medias, has_more: d.data.has_more }];
              console.log('[收藏夹同步] B站从fid获取到', folders[0].medias.length, '条（当前收藏夹）');
            }
          }
        }

        if (!folders) {
          // 尝试获取收藏夹列表（可能需WBI）
          let fj;
          let lastError = '';
          for (const url of [
            `https://api.bilibili.com/x/v3/fav/folder/created/list?up_mid=${uid}&platform=web`,
          ]) {
            try {
              let finalUrl = url;
              if (mix_key) {
                const signed = signParams({ up_mid: uid, platform: 'web' });
                finalUrl = `https://api.bilibili.com/x/v3/fav/folder/created/list?` + Object.entries(signed).map(([k, v]) => `${k}=${encodeURIComponent(v)}`).join('&');
              }
              const r = await fetch(finalUrl, { credentials: 'include', headers: apiHeaders });
              if (!r.ok) { lastError = 'status=' + r.status; continue; }
              fj = await r.json();
              console.log('[收藏夹同步] B站收藏夹响应:', JSON.stringify(fj).slice(0, 500));
              if (fj.code === 0 && fj.data) { folders = fj.data; break; }
              lastError = fj.message || fj.msg || '';
            } catch (e) { lastError = e.message; }
          }
          if (!fj || fj.code !== 0) console.warn('[收藏夹同步] B站获取收藏夹列表失败:', lastError);
        }
      }
      if (!folders) { console.warn('[收藏夹同步] B站未获取到任何收藏夹'); throw new Error('未获取到收藏夹'); }
      console.log('[收藏夹同步] B站: 获取到', folders.length, '个收藏夹');

      let seenTypes = {};
      for (const folder of folders) {
        console.log('[收藏夹同步] B站处理收藏夹:', folder.id, folder.title);
        // 如果 folder 已有 medias（从页面 fid 直接获取），跳过 API 调用
        if (folder.medias) {
          for (const m of folder.medias) {
            if (!seenTypes[m.type]) { seenTypes[m.type] = true; console.log('[收藏夹同步] B站type=' + m.type + ' 完整项:', JSON.stringify(m).slice(0, 1200)); }
            let title = ((m.title || '') + '').trim();
            let url = m.link || (m.bvid ? `https://www.bilibili.com/video/${m.bvid}` : '');
            if (!title || /播放|弹幕/.test(title)) {
              const alt = ((m.ogv?.title || m.season?.title || m.page_title || m.intro || '') + '').trim();
              if (alt && !/播放/.test(alt)) { title = alt; }
            }
            if (m.ogv?.title && /播放|弹幕/.test(title)) { title = m.ogv.title.trim(); }
            const desc = folder.title + (m.intro ? ' · ' + m.intro : '');
            const author = m.upper?.name || '';
            if (title && url && !seenUrls.has(url)) { push(author ? title + ' - ' + author : title, url, desc, m.cover || ''); }
          }
          continue;
        }
        for (let pg = 1; pg <= 5; pg++) {
          const r = await fetch(
            `https://api.bilibili.com/x/v3/fav/resource/list?media_id=${folder.id}&ps=20&pn=${pg}&platform=web`,
            { credentials: 'include', headers: apiHeaders }
          );
          if (!r.ok) { console.warn('[收藏夹同步] B站资源列表请求失败', folder.id, pg); break; }
          const d = await r.json();
          if (d.code !== 0) { console.warn('[收藏夹同步] B站资源列表返回错误', folder.id, pg, JSON.stringify(d).slice(0, 300)); break; }
          if (pg === 1) console.log('[收藏夹同步] B站资源列表响应首条:', JSON.stringify(d.data?.medias?.[0] || {}).slice(0, 1000));
          const medias = d.data?.medias || [];
          for (const m of medias) {
            if (!seenTypes[m.type]) { seenTypes[m.type] = true; console.log('[收藏夹同步] B站type=' + m.type + ' 完整项:', JSON.stringify(m).slice(0, 1200)); }
            let title = ((m.title || '') + '').trim();
            let url = m.link || (m.bvid ? `https://www.bilibili.com/video/${m.bvid}` : '');
            if (!title || /播放|弹幕/.test(title)) {
              const alt = ((m.ogv?.title || m.season?.title || m.page_title || m.intro || '') + '').trim();
              if (alt && !/播放/.test(alt)) { title = alt; }
            }
            if (m.ogv?.title && /播放|弹幕/.test(title)) { title = m.ogv.title.trim(); }
            const desc = folder.title + (m.intro ? ' · ' + m.intro : '');
            const author = m.upper?.name || '';
            if (title && url && !seenUrls.has(url)) { push(author ? title + ' - ' + author : title, url, desc, m.cover || ''); }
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
    const extractTitle = (a) => {
      // 找内部标题元素（最可靠）
      const titleEl = a.querySelector('.title, [class*="title"], [class*="Title"], .name, [class*="name"]');
      if (titleEl?.textContent?.trim()) {
        const t = titleEl.textContent.trim();
        if (!/^[\d.,\s万:：-]+$/.test(t) && t.length > 1) return t;
      }
      // a.title 属性可能包含脏数据，校验后再用
      if (a.title && a.title.trim()) {
        const t = a.title.trim();
        if (!/播放|弹幕|[\d.]+[:：]/.test(t) && t.length > 1) return t;
      }
      // textContent 清洗
      const raw = a.textContent?.trim();
      if (raw) {
        const cleaned = raw
          .replace(/[\s]*[\d.,]+万?\s*播放[\s\d.,万:：时长弹幕]*/g, '')
          .replace(/播放[\s\d.,万:：时长弹幕]+/g, '')
          .replace(/[\d]+[:：][\d]{2}[\d:：]*[\s]*/g, '')
          .replace(/[\d.,]+万?\s*播放/g, '')
          .trim();
        if (cleaned && !/^[\d.,\s万:：-]+$/.test(cleaned) && cleaned.length > 1) return cleaned;
      }
      return null;
    };
    document.querySelectorAll('a[href*="/video/"], a[href*="/bangumi/"], a[href*="/medialist/"], a[href*="favlist"]').forEach(a => {
      const title = extractTitle(a);
      if (title) push(title, a.href);
    });
    // 额外：直接查找已知标题元素（新B站收藏页）
    document.querySelectorAll('.video-card__title, .fav-video__title, .bili-video-card__title, .video-title, .card-title, [data-title]').forEach(el => {
      const a = el.closest('a[href]') || el.querySelector('a[href]');
      const href = a?.getAttribute('href');
      if (href && (href.includes('/video/') || href.includes('/bangumi/'))) {
        const t = (el.textContent || el.getAttribute('data-title') || '').trim();
        if (t && !/^[\d.,\s万:：-]+$/.test(t) && t.length > 1) push(t, href);
      }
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
