# 收藏夹管理器

一个跨平台的收藏夹管理工具，支持同步知乎、B站等平台的收藏，并提供基于标签的每日推荐功能。

## 功能特性

- 多平台收藏同步（知乎、B站、浏览器）
- 基于标签的智能推荐
- 跨平台支持（Android、Windows、macOS、Linux）
- 本地数据存储，保护隐私

## 技术栈

- **前端**: Flutter 3.x + Dart
- **数据库**: SQLite
- **状态管理**: Riverpod
- **同步**: WebSocket + Chrome Extension

## 项目结构

```
收藏夹管理器/
├── app/                    # Flutter应用
│   ├── lib/
│   │   ├── models/         # 数据模型
│   │   ├── services/       # 业务逻辑
│   │   ├── screens/        # 页面
│   │   └── widgets/        # 组件
│   └── pubspec.yaml
├── extension/              # 浏览器扩展
│   ├── src/
│   │   ├── content/        # 内容脚本
│   │   ├── background/     # 后台服务
│   │   └── popup/          # 弹出页面
│   └── manifest.json
└── docs/                   # 文档
```

## 快速开始

### 安装Flutter

```bash
# Windows
choco install flutter

# macOS
brew install flutter
```

### 运行应用

```bash
cd app
flutter pub get
flutter run
```

### 安装浏览器扩展

1. 打开Chrome浏览器，访问 `chrome://extensions/`
2. 开启"开发者模式"
3. 点击"加载已解压的扩展程序"
4. 选择 `extension` 目录

## 使用说明

1. 安装浏览器扩展
2. 打开知乎或B站的收藏页面
3. 点击扩展图标进行同步
4. 在应用中查看每日推荐

## 开发计划

- [x] 项目初始化
- [x] 数据模型定义
- [x] SQLite数据库服务
- [x] WebSocket同步服务
- [x] 推荐算法
- [x] 浏览器扩展
- [x] Flutter UI
- [ ] 标签自动分类
- [ ] 搜索功能
- [ ] 数据导出/导入
- [ ] 云端同步
