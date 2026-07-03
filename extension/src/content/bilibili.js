// B站收藏夹页面数据采集脚本

(function() {
  'use strict';

  // 等待页面加载完成
  function waitForElements(selector, callback, maxAttempts = 50) {
    let attempts = 0;
    const interval = setInterval(() => {
      const elements = document.querySelectorAll(selector);
      if (elements.length > 0 || attempts >= maxAttempts) {
        clearInterval(interval);
        callback(elements);
      }
      attempts++;
    }, 100);
  }

  // 从B站收藏页面提取收藏数据
  function extractBookmarks() {
    const bookmarks = [];
    
    // B站收藏视频列表的选择器
    const items = document.querySelectorAll('.small-item, .video-item, .fav-item');
    
    items.forEach(item => {
      try {
        // 提取标题
        const titleEl = item.querySelector('.title, .video-title, a[title]');
        const title = titleEl?.textContent?.trim() || titleEl?.getAttribute('title') || '';
        
        // 提取URL
        const linkEl = item.querySelector('a[href*="/video/"], a[href*="/bangumi/"]');
        const url = linkEl?.href || '';
        
        // 提取UP主
        const authorEl = item.querySelector('.up-name, .author');
        const author = authorEl?.textContent?.trim() || '';
        
        // 提取缩略图
        const imgEl = item.querySelector('img');
        const thumbnail = imgEl?.src || '';
        
        // 提取播放量
        const playEl = item.querySelector('.play-text, .view-text');
        const playCount = playEl?.textContent?.trim() || '';
        
        if (title && url) {
          bookmarks.push({
            id: generateId(url),
            title: author ? `${title} - ${author}` : title,
            url,
            description: playCount ? `播放量: ${playCount}` : '',
            thumbnail,
            platform: 'bilibili',
            createdAt: new Date().toISOString()
          });
        }
      } catch (e) {
        console.error('解析B站收藏项失败:', e);
      }
    });
    
    return bookmarks;
  }

  // 生成唯一ID
  function generateId(url) {
    let hash = 0;
    for (let i = 0; i < url.length; i++) {
      const char = url.charCodeAt(i);
      hash = ((hash << 5) - hash) + char;
      hash = hash & hash;
    }
    return 'bilibili_' + Math.abs(hash).toString(36);
  }

  // 监听来自background script的消息
  chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
    if (request.action === 'extractBookmarks') {
      const bookmarks = extractBookmarks();
      sendResponse({ bookmarks });
    }
    return true;
  });

  // 页面加载完成后自动采集
  waitForElements('.small-item, .video-item, .fav-item', (elements) => {
    if (elements.length > 0) {
      const bookmarks = extractBookmarks();
      chrome.runtime.sendMessage({
        action: 'newBookmarks',
        platform: 'bilibili',
        bookmarks
      });
    }
  });

  console.log('收藏夹同步助手 - B站脚本已加载');
})();
