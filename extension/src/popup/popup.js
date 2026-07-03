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
  
  // 显示同步结果
  function showSyncResult(count) {
    const row = document.getElementById('syncDetailRow');
    const detail = document.getElementById('syncDetail');
    row.style.display = 'flex';
    if (count > 0) {
      detail.textContent = '✓ 已同步 ' + count + ' 条';
      detail.style.color = '#4caf50';
    } else {
      detail.textContent = '未找到收藏内容（页面结构可能已变更）';
      detail.style.color = '#f44336';
    }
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
        showSyncResult(response.count);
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
