# Flutter 应用功能清单

## 1. 整体架构

| 功能 | 说明 |
|---|---|
| **状态管理** | Riverpod 3.x（`flutter_riverpod`） |
| **数据库** | SQLite（`sqflite` / `sqflite_common_ffi` 桌面端） |
| **数据同步** | WebSocket 服务端（端口 8765），接收浏览器扩展推送 |
| **路由导航** | `IndexedStack` + 底部 `NavigationBar` 三标签页切换（无路由框架） |
| **Material 3** | 蓝色主题，Material Design 3 |
| **跨平台** | Windows / Linux / macOS / Android / iOS / Web |

## 2. 页面结构

```
MainScreen (ConsumerWidget)
 ├── 推荐页 (HomeScreen)        — 每日推荐
 ├── 收藏页 (BookmarksScreen)   — 收藏列表管理
 └── 标签页 (TagsScreen)        — 标签 CRUD
```

## 3. 核心功能

### 3.1 书签管理

- **书签列表**：`ListView.builder` 渲染 `BookmarkCard` 卡片列表
- **平台标识**：知乎（蓝）、B 站（粉）、浏览器（橙）、其他（灰），各平台有对应颜色和图标
- **已读标记**：未读时右上角显示蓝色圆点
- **收藏切换**：爱心图标点击切换收藏状态
- **时间显示**：相对时间（刚刚 / N 分钟前 / N 天前 / 月/日）
- **标签显示**：卡片上显示标签名（最多 3 个，过长截断），由 tagIds 解析为中文标签名

### 3.2 每日推荐

- 推荐算法基于：标签匹配度 + 时间衰减 + 收藏加权评分
- 分析已读收藏中的偏好标签
- 每次推荐最多 10 条
- WebSocket 收到新数据后自动刷新

### 3.3 收藏列表（BookmarksScreen）

- **搜索**：内嵌搜索框，按标题/描述/URL 模糊搜索
- **排序**：
  - 最新优先
  - 最早优先
  - 标题 A-Z
  - 标题 Z-A
  - 未读优先
- **平台筛选**：`PopupMenuButton` 按平台过滤
- **标签筛选**：从标签页点击标签跳转后，按标签过滤（显示标签 Chip + 关闭按钮）
- **刷新**：手动重新加载

### 3.4 批量操作

- **进入方式**：长按任意卡片进入多选模式
- **选中反馈**：左侧出现 Checkbox，高亮边框 + 背景色
- **顶部计数**：AppBar 显示"已选 N 项"，可点击 ✕ 退出
- **底栏操作**（BottomAppBar）：
  - 全选
  - 标记已读
  - 切换收藏
  - 添加标签（弹窗多选标签）
  - 删除（确认对话框，显示数量）
- **批量数据库操作**：使用 SQLite `batch` 批量提交

### 3.5 书签详情页（BookmarkDetailScreen）

- **平台标识**：颜色 + 图标 + 名称
- **标题**：完整显示（22px bold）
- **描述**：完整显示，`SingleChildScrollView` 可滚动
- **链接**：可点击，在系统浏览器中打开（`url_launcher`）
- **标签展示**：按标签颜色渲染 Chip，可编辑
- **信息卡片**：创建时间、最后阅读时间、已读/未读状态
- **操作按钮**：
  - 标记已读 / 标记未读（切换）
  - 在浏览器打开
  - 收藏切换（AppBar）
  - 删除（AppBar，确认对话框）
- **编辑标签**：弹窗多选/取消标签，保存后刷新页面

### 3.6 标签管理（TagsScreen）

- **展示**：`Wrap` + `InputChip` 流式布局，显示标签名 + 颜色圆点 + 书签数量
- **添加标签**：FAB → AlertDialog，输入名称/描述，16 色选择器
- **删除标签**：Chip 上的删除按钮
- **点击跳转**：点击标签 → 自动切换到收藏页 + 按该标签过滤
- **书签计数**：显示每个标签关联的书签数量

## 4. 数据模型

### Bookmark
```
id, title, url, description, thumbnail,
platform (zhihu/bilibili/browser/other),
tagIds (List<String>), isRead, isFavorite,
createdAt, lastReadAt, syncedAt
```

### Tag
```
id, name, color (#RRGGBB), description, createdAt
```

### Platform 枚举
```
zhihu → 知乎 / bilibili → B站 / browser → 网页 / other → 其他
```

## 5. 数据库操作

### 标签 CRUD
| 方法 | 功能 |
|---|---|
| `insertTag` | 创建标签 |
| `getTag` | 获取单个标签 |
| `getAllTags` | 获取所有标签（按名称排序） |
| `updateTag` | 更新标签 |
| `deleteTag` | 删除标签 |

### 书签 CRUD
| 方法 | 功能 |
|---|---|
| `insertBookmark` | 创建书签 |
| `getBookmark` | 获取单个书签 |
| `getAllBookmarks` | 获取全部书签（支持按已读/平台筛选，按创建时间倒序） |
| `getBookmarksByPlatform` | 按平台获取书签 |
| `getUnreadBookmarks` | 获取未读书签（支持 limit） |
| `updateBookmark` | 更新书签 |
| `markAsRead` | 标记已读（记录阅读时间） |
| `toggleFavorite` | 切换收藏状态 |
| `deleteBookmark` | 删除书签 |

### 批量操作
| 方法 | 功能 |
|---|---|
| `markMultipleAsRead` | 批量标记已读 |
| `toggleMultipleFavorite` | 批量切换收藏 |
| `deleteMultipleBookmarks` | 批量删除 |
| `addTagToMultipleBookmarks` | 批量添加标签 |

## 6. 数据同步

- **WebSocket 服务端**：端口 8765，启动时自动监听
- **消息模型**：`SyncMessage`（action + data），`SyncRequest`
- **处理流程**：浏览器扩展推送 → 解析 JSON → 写入 SQLite → `StreamProvider` 通知各页面刷新
- **平台检测**：桌面端（Windows/Linux/macOS）初始化 `sqflite_common_ffi`

## 7. 体验优化

- **页面状态保持**：`IndexedStack` 替代 `_screens[_index]`，切换标签不丢失滚动位置
- **自动刷新**：WebSocket 消息触发所有列表页自动刷新
- **空状态处理**：每个列表有对应的空状态提示
- **加载状态**：`CircularProgressIndicator` + 错误提示
- **标签 UUID 解析**：卡片和详情页中将 tagIds 解析为中文标签名 + 颜色

## 8. 依赖

| 包 | 版本 | 用途 |
|---|---|---|
| `flutter_riverpod` | ^3.3.2 | 状态管理 |
| `sqflite` | ^2.3.0 | SQLite 数据库 |
| `sqflite_common_ffi` | ^2.3.0 | 桌面端 SQLite |
| `web_socket_channel` | ^3.0.3 | WebSocket |
| `intl` | ^0.20.2 | 国际化/日期 |
| `uuid` | ^4.0.0 | 唯一 ID |
| `url_launcher` | ^6.2.0 | 浏览器打开链接 |
| `path` | ^1.8.0 | 路径处理 |
