## Task 10: 集成测试和最终验证

**Files:**
- Create: `README.md` (project root, not `app/README.md`)
- Create: `app/integration_test/app_test.dart`

- [ ] **Step 1: 运行所有单元测试**

```bash
cd app
flutter test
```

- [ ] **Step 2: 运行flutter analyze**

```bash
cd app
flutter analyze
```

- [ ] **Step 3: 创建集成测试文件**

创建 `app/integration_test/app_test.dart`：

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:bookmark_manager/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('收藏夹管理器集成测试', () {
    testWidgets('应用启动测试', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      expect(find.text('每日推荐'), findsOneWidget);
      expect(find.text('暂无推荐'), findsOneWidget);
    });

    testWidgets('导航测试', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      await tester.tap(find.text('收藏'));
      await tester.pumpAndSettle();
      expect(find.text('我的收藏'), findsOneWidget);

      await tester.tap(find.text('标签'));
      await tester.pumpAndSettle();
      expect(find.text('标签管理'), findsOneWidget);

      await tester.tap(find.text('推荐'));
      await tester.pumpAndSettle();
      expect(find.text('每日推荐'), findsOneWidget);
    });
  });
}
```

- [ ] **Step 4: 创建README.md**

创建项目根目录 `README.md`（覆盖 `app/README.md` 为项目根目录的 README）：

```markdown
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
```

- [ ] **Step 5: 最终验证**

```bash
cd app
flutter analyze
flutter test
```

- [ ] **Step 6: 最终提交**

```bash
cd ..
git add .
git commit -m "feat: 完成收藏夹管理器基础功能"
```
