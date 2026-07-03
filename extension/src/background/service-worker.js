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
