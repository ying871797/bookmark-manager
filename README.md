# 收藏夹管理器

## 项目说明

各大平台（知乎、B站、浏览器等）的收藏夹中收藏了大量有价值的内容，但用户经常忘记查看，导致这些内容不能得到有效利用。

本应用通过浏览器扩展自动采集各平台收藏数据，聚合到本地统一管理，并基于标签分类提供**每日推荐**功能，帮你重新发现已收藏的优质内容。

## 功能特性

- **多平台收藏聚合** — 支持知乎、B站、浏览器书签的统一管理
- **每日智能推荐** — 基于标签匹配度、时间衰减和收藏加权的推荐算法，从历史收藏中推荐未读内容
- **标签分类管理** — 支持自定义标签（含颜色标识），按标签筛选和推荐
- **平台筛选** — 按来源平台（知乎/B站/浏览器）快速过滤收藏
- **已读/收藏标记** — 标记已读和收藏，自动优化推荐结果
- **本地数据存储** — 使用 SQLite 本地存储，无需注册账号，数据隐私由你掌控
- **跨平台支持** — Android、Windows、macOS、Linux

## 技术栈

| 层级 | 技术 | 说明 |
|------|------|------|
| 前端框架 | Flutter 3.x (Dart 3.x) | 跨平台 UI 框架 |
| 状态管理 | Riverpod 2.x | 声明式状态管理 |
| 本地数据库 | SQLite (sqflite) | 本地持久化存储 |
| 数据同步 | WebSocket | 与浏览器扩展实时通信 |
| 浏览器扩展 | Chrome Extension Manifest V3 | 采集知乎/B站收藏数据 |
| 工具库 | uuid, intl, path | ID 生成、国际化、路径处理 |

## 快速开始

### 环境要求

- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Chrome/Edge 浏览器（用于扩展）

### 安装 Flutter

```bash
# Windows (使用 choco)
choco install flutter

# macOS
brew install flutter

# 验证安装
flutter doctor
```

### 运行应用

```bash
# 1. 进入应用目录
cd app

# 2. 安装依赖
flutter pub get

# 3. 运行（选择目标平台）
flutter run -d windows    # Windows 桌面
flutter run -d android    # Android 设备/模拟器
flutter run -d macos      # macOS
flutter run -d linux      # Linux
```

### 运行测试

```bash
cd app
flutter test                     # 运行所有测试
flutter test test/services/      # 运行服务层测试
```

## 使用说明

### 1. 安装浏览器扩展

1. 打开 Chrome/Edge 浏览器，访问扩展管理页面
   - Chrome: `chrome://extensions/`
   - Edge: `edge://extensions/`
2. 开启右上角「开发者模式」
3. 点击「加载已解压的扩展程序」
4. 选择本项目中的 `extension/` 目录

### 2. 同步收藏数据

1. 打开知乎的收藏夹页面（`https://www.zhihu.com/collections/...`）
2. 或打开 B 站的收藏夹页面（`https://www.bilibili.com/...`）
3. 点击浏览器工具栏中的扩展图标
4. 在弹出的面板中点击「立即同步」
5. 数据通过 WebSocket 自动同步到应用

### 3. 管理标签

1. 在应用中进入「标签」页面
2. 点击右下角 `+` 按钮添加标签
3. 输入标签名称（如：技术、设计、学习）
4. 选择标签颜色，点击「添加」
5. 点击标签上的 `x` 可删除标签

### 4. 查看每日推荐

- 打开应用默认进入「推荐」页面
- 系统基于你的标签偏好自动推荐未读收藏
- 点击收藏卡片可标记为已读
- 点击心形图标可收藏/取消收藏

### 5. 浏览全部收藏

- 进入「收藏」页面查看所有收藏
- 点击右上角筛选图标可按平台过滤

## 项目结构

```
收藏夹管理器/
├── app/                              # Flutter 应用
│   ├── lib/
│   │   ├── main.dart                 # 应用入口 + NavigationBar
│   │   ├── models/                   # 数据模型
│   │   │   ├── bookmark.dart         # 收藏项目（标题/URL/平台/标签/状态）
│   │   │   ├── tag.dart              # 标签（名称/颜色/描述）
│   │   │   └── platform.dart         # 平台枚举（知乎/B站/浏览器/其他）
│   │   ├── services/                 # 业务逻辑层
│   │   │   ├── database.dart         # SQLite CRUD 操作
│   │   │   ├── sync_service.dart     # WebSocket 同步服务
│   │   │   └── recommendation.dart   # 标签推荐算法
│   │   ├── screens/                  # 页面
│   │   │   ├── home_screen.dart      # 每日推荐首页
│   │   │   ├── bookmarks_screen.dart # 收藏列表（含平台筛选）
│   │   │   └── tags_screen.dart      # 标签管理（增删改+颜色选择）
│   │   └── widgets/                  # 可复用 UI 组件
│   │       ├── bookmark_card.dart    # 收藏卡片（平台标识/标签/时间）
│   │       └── tag_chip.dart         # 标签芯片组件
│   ├── test/                         # 单元测试（14 个）
│   ├── integration_test/             # 集成测试
│   └── pubspec.yaml
├── extension/                        # Chrome 浏览器扩展
│   ├── manifest.json                 # Manifest V3 配置
│   ├── src/
│   │   ├── content/
│   │   │   ├── zhihu.js              # 知乎收藏页数据采集
│   │   │   └── bilibili.js           # B站收藏页数据采集
│   │   ├── background/
│   │   │   └── service-worker.js     # WebSocket 后台服务
│   │   └── popup/
│   │       ├── popup.html            # 扩展弹出面板
│   │       └── popup.js              # 同步控制逻辑
│   └── icons/
├── docs/                             # 文档
└── README.md
```

## 开发计划

- [x] Flutter 项目初始化
- [x] 数据模型定义
- [x] SQLite 数据库服务
- [x] WebSocket 同步服务
- [x] 推荐算法
- [x] 浏览器扩展（知乎 + B站）
- [x] Flutter UI（推荐/收藏/标签）
- [ ] 标签自动分类（基于关键词自动匹配）
- [ ] 搜索功能（全文搜索 + 高级筛选）
- [ ] 数据导出/导入（JSON/HTML 格式）
- [ ] 云端同步（多设备数据互通）
