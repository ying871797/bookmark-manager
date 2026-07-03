## Task 6: 浏览器扩展 - 知乎采集

**Files:**
- Create: `extension/manifest.json`
- Create: `extension/src/content/zhihu.js`
- Create: `extension/src/background/service-worker.js`

**Interfaces:**
- Produces: Chrome扩展，可读取知乎收藏页面数据

- [ ] **Step 1: 创建manifest.json**

创建 `extension/manifest.json`：

```json
{
  "manifest_version": 3,
  "name": "收藏夹同步助手",
  "version": "1.0.0",
  "description": "同步知乎、B站收藏到收藏夹管理器",
  "permissions": [
    "activeTab",
    "storage",
    "scripting"
  ],
  "host_permissions": [
    "https://www.zhihu.com/*",
    "https://api.zhihu.com/*",
    "https://www.bilibili.com/*",
    "https://api.bilibili.com/*"
  ],
  "background": {
    "service_worker": "src/background/service-worker.js"
  },
  "content_scripts": [
    {
      "matches": ["https://www.zhihu.com/collections/*"],
      "js": ["src/content/zhihu.js"],
      "run_at": "document_idle"
    },
    {
      "matches": ["https://www.bilibili.com/*"],
      "js": ["src/content/bilibili.js"],
      "run_at": "document_idle"
    }
  ],
  "action": {
    "default_popup": "src/popup/popup.html",
    "default_icon": {
      "16": "icons/icon16.png",
      "48": "icons/icon48.png",
      "128": "icons/icon128.png"
    }
  },
  "icons": {
    "16": "icons/icon16.png",
    "48": "icons/icon48.png",
    "128": "icons/icon128.png"
  }
}
```

- [ ] **Step 2: 创建知乎内容脚本**

创建 `extension/src/content/zhihu.js`：

```javascript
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
```

- [ ] **Step 3: 创建Background Service Worker**

创建 `extension/src/background/service-worker.js`：

```javascript
// 后台服务脚本 - 处理数据同步

// 存储同步状态
let syncStatus = {
  isRunning: false,
  lastSyncTime: null,
  connectedTabId: null
};

// WebSocket连接
let ws = null;

// 连接到Flutter应用的WebSocket服务器
function connectToApp() {
  return new Promise((resolve, reject) => {
    try {
      ws = new WebSocket('ws://localhost:8765');
      
      ws.onopen = () => {
        console.log('已连接到收藏夹管理器');
        resolve(ws);
      };
      
      ws.onmessage = (event) => {
        const message = JSON.parse(event.data);
        handleMessage(message);
      };
      
      ws.onerror = (error) => {
        console.error('WebSocket错误:', error);
        reject(error);
      };
      
      ws.onclose = () => {
        console.log('WebSocket连接已关闭');
        ws = null;
      };
    } catch (e) {
      reject(e);
    }
  });
}

// 处理来自Flutter应用的消息
function handleMessage(message) {
  switch (message.type) {
    case 'request_sync':
      startSync(message.platforms);
      break;
    case 'stop_sync':
      stopSync();
      break;
  }
}

// 开始同步
async function startSync(platforms = ['zhihu', 'bilibili']) {
  if (syncStatus.isRunning) return;
  
  syncStatus.isRunning = true;
  
  // 获取当前活动标签页
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  
  if (tab) {
    syncStatus.connectedTabId = tab.id;
    
    // 向内容脚本请求数据
    try {
      const response = await chrome.tabs.sendMessage(tab.id, { action: 'extractBookmarks' });
      
      if (response && response.bookmarks) {
        // 发送到Flutter应用
        if (ws && ws.readyState === WebSocket.OPEN) {
          ws.send(JSON.stringify({
            type: 'sync_bookmarks',
            platform: platforms[0],
            bookmarks: response.bookmarks
          }));
        }
      }
    } catch (e) {
      console.error('获取收藏数据失败:', e);
    }
  }
  
  syncStatus.isRunning = false;
  syncStatus.lastSyncTime = new Date().toISOString();
}

// 停止同步
function stopSync() {
  syncStatus.isRunning = false;
  syncStatus.connectedTabId = null;
}

// 监听来自内容脚本的消息
chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
  if (request.action === 'newBookmarks') {
    // 转发到Flutter应用
    if (ws && ws.readyState === WebSocket.OPEN) {
      ws.send(JSON.stringify({
        type: 'sync_bookmarks',
        platform: request.platform,
        bookmarks: request.bookmarks
      }));
    }
    sendResponse({ success: true });
  }
  return true;
});

// 扩展安装时初始化
chrome.runtime.onInstalled.addListener(() => {
  console.log('收藏夹同步助手已安装');
  connectToApp().catch(e => console.log('初始连接失败，将在同步时重试'));
});

// 点击扩展图标时同步
chrome.action.onClicked.addListener(async () => {
  await connectToApp();
  startSync();
});
```

- [ ] **Step 4: 创建图标占位符**

创建 `extension/icons/` 目录并添加图标文件（只需要一个很小的占位图标即可）

- [ ] **Step 5: 验证扩展结构**

```bash
cd extension
Get-ChildItem -Recurse -Name
```

- [ ] **Step 6: 提交**

```bash
cd ..
git add extension/
git commit -m "feat: 实现浏览器扩展（知乎采集+基础框架）"
```
