# Task 4 实现报告: WebSocket同步服务

## 实现内容

实现了 WebSocket 同步服务，包含以下组件：
- **SyncMessage** - 接收浏览器扩展发送的同步消息模型，支持解析收藏数据、同步完成、错误三种消息类型
- **SyncRequest** - 向浏览器扩展发送的同步请求模型，支持请求同步、开始同步、停止同步
- **SyncService** - WebSocket 同步服务（单例），管理连接生命周期、消息流和书签同步

## TDD 证据

### RED 阶段
1. 创建 `test/services/sync_service_test.dart`（测试代码来自 brief）
2. 运行 `flutter test` → **编译失败**：找不到 `sync_service.dart`（SyncService、SyncMessage 等未定义）

**日志摘要：**
```
Error: Error when reading 'lib/services/sync_service.dart': 系统找不到指定的文件。
Error: 'SyncService' isn't a type.
Error: Undefined name 'SyncMessage'.
```

### GREEN 阶段
1. 创建 `lib/services/sync_service.dart`（实现代码来自 brief）
2. 运行 `flutter test` → **第一个测试通过**，**第二个测试失败**

**失败原因：** `SyncRequestType.requestSync.name` 返回 `"requestSync"`（camelCase），但测试期望 `"request_sync"`（snake_case）。修复：在 `toJson()` 中添加 `_camelToSnake` 辅助方法将枚举名转为 snake_case。

3. 再次运行 `flutter test` → **2/2 测试通过**

## 修正项（超出 brief 的范围）

| 问题 | 修复 |
|------|------|
| `SyncRequest.toJson()` 使用 `type.name` 返回 camelCase | 新增 `_camelToSnake()` 转换为 snake_case |
| `flutter analyze` 报 `unused_local_variable`（syncService）| 移除未使用的局部变量 |
| `flutter analyze` 报 `prefer_const_declarations`（jsonStr 应为 const）| 改为 `const` |

## 创建的文件

| 文件 | 状态 |
|------|------|
| `app/lib/services/sync_service.dart` | 新建（修正版） |
| `app/test/services/sync_service_test.dart` | 新建（修正版） |

## 验证结果

| 检查项目 | 结果 |
|----------|------|
| `flutter test test/services/sync_service_test.dart` | 2/2 通过 |
| `flutter analyze` | No issues found |
| 提交 | `3300dfb` - `feat: 实现WebSocket同步服务` |

## 自审发现

1. **sqflite_common_ffi 无需初始化**：`SyncMessage.fromJson` 虽创建 `Bookmark` 实例，但只使用 `DateTime.now()`，无需数据库访问，测试中没有 `sqflite` 依赖问题。
2. **`_camelToSnake` 设计合理**：使用正则 `[A-Z]` 匹配大写字母转换为 `_lowercase`，避免硬编码映射，对 `requestSync` → `request_sync`、`startSync` → `start_sync`、`stopSync` → `stop_sync` 均正确。
3. **同步方法 `syncBookmarks`**：依赖 `DatabaseService.instance`，但测试中未使用该方法。该方法是生产代码，会在真实同步场景中触发数据库写入。

## 问题与疑虑

- 无
