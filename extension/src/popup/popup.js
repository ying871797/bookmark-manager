// 弹出页面脚本

document.addEventListener('DOMContentLoaded', async () => {
  const syncBtn = document.getElementById('syncBtn');
  const connectionStatus = document.getElementById('connectionStatus');
  const lastSyncTime = document.getElementById('lastSyncTime');
  const errorDiv = document.getElementById('error');
  const platformName = document.getElementById('platformName');
  const syncDetail = document.getElementById('syncDetail');
  const syncDetailRow = document.getElementById('syncDetailRow');
  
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

  // 检查当前页面平台
  async function checkPlatform() {
    try {
      const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
      if (tab?.url?.includes('zhihu.com')) {
        platformName.textContent = '知乎';
        syncBtn.disabled = false;
        syncBtn.title = '';
      } else if (tab?.url?.includes('bilibili.com')) {
        platformName.textContent = 'B站';
        syncBtn.disabled = false;
        syncBtn.title = '';
      } else {
        platformName.textContent = '未检测到';
        syncBtn.disabled = true;
        syncBtn.title = '请先打开知乎或B站页面';
      }
    } catch (e) {
      platformName.textContent = '未知';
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
  
  // 显示同步结果
  function showSyncResult(count) {
    syncDetailRow.style.display = 'flex';
    if (count > 0) {
      syncDetail.textContent = '✓ 已同步 ' + count + ' 条收藏';
      syncDetail.style.color = '#4caf50';
    } else {
      const platform = platformName.textContent;
      syncDetail.textContent = platform !== '未检测到'
        ? '未找到收藏内容（请确认已登录' + platform + '）'
        : '请在知乎或B站页面使用此功能';
      syncDetail.style.color = '#f44336';
    }
  }
  
  // 同步按钮点击事件
  syncBtn.addEventListener('click', async () => {
    syncBtn.disabled = true;
    syncBtn.textContent = '同步中...';
    syncDetailRow.style.display = 'none';
    
    try {
      const response = await chrome.runtime.sendMessage({ action: 'startSync' });
      
      if (response && response.success) {
        lastSyncTime.textContent = new Date().toLocaleString('zh-CN');
        connectionStatus.textContent = '已连接';
        connectionStatus.className = 'status-value connected';
        showSyncResult(response.count);
      } else {
        showError(response?.error || '同步失败，请稍后重试');
      }
    } catch (e) {
      showError('同步失败: ' + e.message);
    } finally {
      syncBtn.disabled = false;
      syncBtn.textContent = '同步全部收藏';
    }
  });
  
  // 初始检查
  await Promise.all([checkConnection(), checkPlatform()]);
});
