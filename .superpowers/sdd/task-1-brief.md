## Task 1: Flutter项目初始化

**Files:**
- Create: `app/pubspec.yaml`
- Create: `app/lib/main.dart`
- Create: `app/lib/utils/constants.dart`

**Interfaces:**
- Produces: 可运行的Flutter项目骨架

- [ ] **Step 1: 创建Flutter项目**

```bash
cd E:\code\AI_project\收藏夹管理器
flutter create --org com.bookmarkmanager app
```

- [ ] **Step 2: 配置pubspec.yaml依赖**

编辑 `app/pubspec.yaml`，添加依赖：

```yaml
name: bookmark_manager
description: 跨平台收藏夹管理器
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  sqflite: ^2.3.0
  path: ^1.8.0
  flutter_riverpod: ^2.4.0
  web_socket_channel: ^2.4.0
  intl: ^0.18.0
  uuid: ^4.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^2.0.0

flutter:
  uses-material-design: true
```

- [ ] **Step 3: 安装依赖**

```bash
cd app
flutter pub get
```

- [ ] **Step 4: 创建常量文件**

创建 `app/lib/utils/constants.dart`：

```dart
class AppConstants {
  static const String appName = '收藏夹管理器';
  static const int syncPort = 8765;
  static const String dbName = 'bookmarks.db';
}
```

- [ ] **Step 5: 更新main.dart基础结构**

编辑 `app/lib/main.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'utils/constants.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(child: Text('收藏夹管理器')),
      ),
    );
  }
}
```

- [ ] **Step 6: 验证项目可运行**

```bash
cd app
flutter run -d windows  # 或 flutter run -d android
```

- [ ] **Step 7: 提交**

```bash
git init
git add .
git commit -m "feat: 初始化Flutter项目"
```
