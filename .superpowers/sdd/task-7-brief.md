## Task 7: 浏览器扩展 - B站采集+弹出页面

**Files:**
- Create: `extension/src/content/bilibili.js`
- Create: `extension/src/popup/popup.html`
- Create: `extension/src/popup/popup.js`

- [ ] **Step 1: 创建B站内容脚本**

创建 `extension/src/content/bilibili.js`：

```javascript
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
```

- [ ] **Step 2: 创建弹出页面HTML**

创建 `extension/src/popup/popup.html`：

```html
<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>收藏夹同步助手</title>
  <style>
    * {
      margin: 0;
      padding: 0;
      box-sizing: border-box;
    }
    
    body {
      width: 300px;
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
      background: #f5f5f5;
      padding: 16px;
    }
    
    .header {
      text-align: center;
      margin-bottom: 16px;
    }
    
    .header h1 {
      font-size: 18px;
      color: #333;
      margin-bottom: 4px;
    }
    
    .header p {
      font-size: 12px;
      color: #666;
    }
    
    .status {
      background: white;
      border-radius: 8px;
      padding: 12px;
      margin-bottom: 12px;
      box-shadow: 0 1px 3px rgba(0,0,0,0.1);
    }
    
    .status-item {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 8px;
    }
    
    .status-item:last-child {
      margin-bottom: 0;
    }
    
    .status-label {
      font-size: 13px;
      color: #666;
    }
    
    .status-value {
      font-size: 13px;
      color: #333;
      font-weight: 500;
    }
    
    .status-value.connected {
      color: #4caf50;
    }
    
    .status-value.disconnected {
      color: #f44336;
    }
    
    .btn {
      width: 100%;
      padding: 12px;
      border: none;
      border-radius: 8px;
      font-size: 14px;
      font-weight: 500;
      cursor: pointer;
      transition: background 0.2s;
    }
    
    .btn-primary {
      background: #2196f3;
      color: white;
    }
    
    .btn-primary:hover {
      background: #1976d2;
    }
    
    .btn-primary:disabled {
      background: #ccc;
      cursor: not-allowed;
    }
    
    .platforms {
      background: white;
      border-radius: 8px;
      padding: 12px;
      margin-top: 12px;
      box-shadow: 0 1px 3px rgba(0,0,0,0.1);
    }
    
    .platforms h3 {
      font-size: 14px;
      color: #333;
      margin-bottom: 8px;
    }
    
    .platform-item {
      display: flex;
      align-items: center;
      padding: 8px 0;
      border-bottom: 1px solid #eee;
    }
    
    .platform-item:last-child {
      border-bottom: none;
    }
    
    .platform-icon {
      width: 24px;
      height: 24px;
      margin-right: 8px;
    }
    
    .platform-name {
      flex: 1;
      font-size: 13px;
      color: #333;
    }
    
    .platform-status {
      font-size: 12px;
      color: #666;
    }
    
    .error {
      background: #ffebee;
      color: #c62828;
      padding: 8px 12px;
      border-radius: 4px;
      font-size: 12px;
      margin-top: 8px;
      display: none;
    }
    
    .error.show {
      display: block;
    }
  </style>
</head>
<body>
  <div class="header">
    <h1>收藏夹同步助手</h1>
    <p>同步浏览器收藏到管理器</p>
  </div>
  
  <div class="status">
    <div class="status-item">
      <span class="status-label">连接状态</span>
      <span id="connectionStatus" class="status-value disconnected">未连接</span>
    </div>
    <div class="status-item">
      <span class="status-label">上次同步</span>
      <span id="lastSyncTime" class="status-value">从未同步</span>
    </div>
  </div>
  
  <button id="syncBtn" class="btn btn-primary">立即同步</button>
  
  <div id="error" class="error"></div>
  
  <div class="platforms">
    <h3>支持的平台</h3>
    <div class="platform-item">
      <span class="platform-name">知乎</span>
      <span id="zhihuStatus" class="platform-status">就绪</span>
    </div>
    <div class="platform-item">
      <span class="platform-name">B站</span>
      <span id="bilibiliStatus" class="platform-status">就绪</span>
    </div>
  </div>
  
  <script src="popup.js"></script>
</body>
</html>
```

- [ ] **Step 3: 创建弹出页面脚本**

创建 `extension/src/popup/popup.js`：

```javascript
// 弹出页面脚本

document.addEventListener('DOMContentLoaded', async () => {
  const syncBtn = document.getElementById('syncBtn');
  const connectionStatus = document.getElementById('connectionStatus');
  const lastSyncTime = document.getElementById('lastSyncTime');
  const errorDiv = document.getElementById('error');
  
  // 检查连接状态
  async function checkConnection() {
    try {
      const response = await chrome.runtime.sendMessage({ action: 'checkConnection' });
      if (response && response.connected) {
        connectionStatus.textContent = '已连接';
        connectionStatus.className = 'status-value connected';
      } else {
        connectionStatus.textContent = '未连接';
        connectionStatus.className = 'status-value disconnected';
      }
    } catch (e) {
      connectionStatus.textContent = '未连接';
      connectionStatus.className = 'status-value disconnected';
    }
  }
  
  // 显示错误信息
  function showError(message) {
    errorDiv.textContent = message;
    errorDiv.className = 'error show';
    setTimeout(() => {
      errorDiv.className = 'error';
    }, 5000);
  }
  
  // 同步按钮点击事件
  syncBtn.addEventListener('click', async () => {
    syncBtn.disabled = true;
    syncBtn.textContent = '同步中...';
    
    try {
      const response = await chrome.runtime.sendMessage({ action: 'startSync' });
      
      if (response && response.success) {
        lastSyncTime.textContent = new Date().toLocaleString('zh-CN');
        connectionStatus.textContent = '已连接';
        connectionStatus.className = 'status-value connected';
      } else {
        showError(response?.error || '同步失败，请稍后重试');
      }
    } catch (e) {
      showError('同步失败: ' + e.message);
    } finally {
      syncBtn.disabled = false;
      syncBtn.textContent = '立即同步';
    }
  });
  
  // 初始检查连接状态
  await checkConnection();
});
```

- [ ] **Step 4: 提交**

```bash
cd ..
git add extension/
git commit -m "feat: 完成浏览器扩展（B站采集+弹出页面）"
```
