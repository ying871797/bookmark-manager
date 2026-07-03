// 知乎收藏夹页面数据采集脚本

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

  // 从知乎收藏页面提取收藏数据
  function extractBookmarks() {
    const bookmarks = [];
    
    // 知乎收藏列表的选择器
    const items = document.querySelectorAll('.CollectionItem, .List-item');
    
    items.forEach(item => {
      try {
        // 提取标题
        const titleEl = item.querySelector('.ContentItem-title a, h2 a');
        const title = titleEl?.textContent?.trim() || '';
        
        // 提取URL
        const url = titleEl?.href || '';
        
        // 提取描述/摘要
        const descEl = item.querySelector('.RichContent-inner, .content');
        const description = descEl?.textContent?.trim()?.substring(0, 200) || '';
        
        // 提取缩略图
        const imgEl = item.querySelector('img');
        const thumbnail = imgEl?.src || '';
        
        if (title && url) {
          bookmarks.push({
            id: generateId(url),
            title,
            url,
            description,
            thumbnail,
            platform: 'zhihu',
            createdAt: new Date().toISOString()
          });
        }
      } catch (e) {
        console.error('解析知乎收藏项失败:', e);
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
    return 'zhihu_' + Math.abs(hash).toString(36);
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
  waitForElements('.CollectionItem, .List-item', (elements) => {
    if (elements.length > 0) {
      const bookmarks = extractBookmarks();
      // 通知background script有新数据
      chrome.runtime.sendMessage({
        action: 'newBookmarks',
        platform: 'zhihu',
        bookmarks
      });
    }
  });

  console.log('收藏夹同步助手 - 知乎脚本已加载');
})();
