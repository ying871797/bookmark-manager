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
  if (syncStatus.isRunning) {
    throw new Error('同步正在进行中');
  }
  
  syncStatus.isRunning = true;
  
  // 确保WebSocket已连接
  if (!ws || ws.readyState !== WebSocket.OPEN) {
    await connectToApp();
  }
  
  try {
    // 获取当前活动标签页
    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
    
    if (!tab) {
      throw new Error('未找到活动标签页');
    }
    
    syncStatus.connectedTabId = tab.id;
    
    // 向内容脚本请求数据
    const response = await chrome.tabs.sendMessage(tab.id, { action: 'extractBookmarks' });
    
    if (response && response.bookmarks && response.bookmarks.length > 0) {
      // 发送到Flutter应用
      ws.send(JSON.stringify({
        type: 'sync_bookmarks',
        platform: response.bookmarks[0].platform || 'other',
        bookmarks: response.bookmarks
      }));
      syncStatus.lastSyncTime = new Date().toISOString();
    }
  } catch (e) {
    console.error('同步失败:', e);
    syncStatus.isRunning = false;
    throw e;
  }
  
  syncStatus.isRunning = false;
}

// 停止同步
function stopSync() {
  syncStatus.isRunning = false;
  syncStatus.connectedTabId = null;
}

// 处理来自popup和内容脚本的消息
chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
  switch (request.action) {
    case 'checkConnection':
      sendResponse({ connected: ws !== null && ws.readyState === WebSocket.OPEN });
      break;

    case 'startSync':
      startSync(request.platforms)
        .then(() => {
          sendResponse({ success: true });
        })
        .catch((e) => {
          sendResponse({ success: false, error: e.message });
        });
      break;

    case 'newBookmarks':
      if (ws && ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify({
          type: 'sync_bookmarks',
          platform: request.platform,
          bookmarks: request.bookmarks
        }));
      }
      sendResponse({ success: true });
      break;

    default:
      sendResponse({ error: '未知请求' });
      break;
  }
  return true; // 保持通道打开，支持异步响应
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
