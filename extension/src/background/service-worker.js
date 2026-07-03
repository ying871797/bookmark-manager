// 后台服务脚本 - Manifest V3 service worker（无状态架构）

// 连接到Flutter应用的WebSocket服务器
function connectToApp(timeout = 2000) {
  return new Promise((resolve, reject) => {
    let ws;
    try {
      ws = new WebSocket('ws://localhost:8765');

      const timer = setTimeout(() => {
        ws.close();
        reject(new Error('连接超时'));
      }, timeout);

      ws.onopen = () => {
        clearTimeout(timer);
        resolve(ws);
      };

      ws.onerror = () => {
        clearTimeout(timer);
        reject(new Error('连接失败'));
      };
    } catch (e) {
      reject(e);
    }
  });
}

// 从活动标签页提取收藏数据
async function extractFromTab(tabId) {
  try {
    const response = await chrome.tabs.sendMessage(tabId, { action: 'extractBookmarks' });
    return response?.bookmarks || [];
  } catch (e) {
    console.warn('该页面没有已加载的内容脚本，请打开知乎/B站收藏页面');
    throw new Error('请在知乎或B站收藏页面使用此功能');
  }
}

// 监听来自popup和内容脚本的消息
chrome.runtime.onMessage.addListener((request, sender, sendResponse) => {
  switch (request.action) {
    case 'checkConnection':
      connectToApp()
        .then((ws) => {
          ws.close();
          sendResponse({ connected: true });
        })
        .catch(() => {
          sendResponse({ connected: false });
        });
      break;

    case 'startSync':
      (async () => {
        const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
        if (!tab) {
          sendResponse({ success: false, error: '未找到活动标签页' });
          return;
        }

        const ws = await connectToApp();
        const bookmarks = await extractFromTab(tab.id);

        if (bookmarks.length > 0) {
          ws.send(JSON.stringify({
            type: 'sync_bookmarks',
            platform: bookmarks[0].platform || 'other',
            bookmarks
          }));
        }
        ws.close();
        sendResponse({ success: true, count: bookmarks.length });
      })().catch((e) => {
        sendResponse({ success: false, error: e.message });
      });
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
        .catch(() => {
          sendResponse({ success: false, error: '无法连接到收藏夹管理器' });
        });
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
});
