# Task 3 Report: SQLite数据库服务

## 实现内容

- 创建 `app/lib/services/database.dart` — DatabaseService 单例，提供 Tag 和 Bookmark 的完整 CRUD 操作
- 创建 `app/test/services/database_test.dart` — 6 个测试用例，覆盖 Tag 和 Bookmark 的核心操作
- 修改 `app/pubspec.yaml` — 添加 `sqflite_common_ffi: ^2.3.0` 到 dev_dependencies

## TDD 证据

### RED 阶段（首次运行测试）
```
test/services/database_test.dart:5:8: Error: Error when reading 'lib/services/database.dart': 系统找不到指定的路径。
import 'package:bookmark_manager/services/database.dart';
       ^
test/services/database_test.dart:8:8: Error: 'DatabaseService' isn't a type.
  late DatabaseService db;
       ^^^^^^^^^^^^^^^
test/services/database_test.dart:11:10: Error: Undefined name 'DatabaseService'.
    db = DatabaseService.instance;
         ^^^^^^^^^^^^^^^
```
— 编译失败，因为 `DatabaseService` 不存在，RED 阶段正确验证。

### GREEN 阶段（实现后运行测试）
```
00:00 +6: All tests passed!
```
— 6/6 全部通过。

## 创建的文件

| 文件 | 行数 | 说明 |
|---|---|---|
| `app/lib/services/database.dart` | 195 | DatabaseService 单例，内存数据库 / SQLite 文件数据库双模式 |
| `app/test/services/database_test.dart` | 81 | 6 个测试用例，使用 sqflite_common_ffi 在内存数据库中运行 |

## 验证结果

| 检查项 | 结果 |
|---|---|
| `flutter test test/services/database_test.dart` | 6/6 passing |
| `flutter analyze` | No issues found |

## 自审发现

1. **sqflite_common_ffi 依赖**：原始测试代码在纯 Flutter 测试环境下无法运行，因为 `sqflite` 需要原生平台通道。在测试文件中添加了 `sqfliteFfiInit()` 和 `databaseFactory = databaseFactoryFfi` 来解决。
2. **DatabaseService 实现**：严格遵循任务需求中的代码，未做额外修改。
3. **测试用例覆盖**：6 个用例覆盖了标签的增删查、收藏的创建、按平台筛选、标记已读。

## 问题与关注点

- 测试代码比任务说明中的代码多了 2 行（sqflite_common_ffi 初始化），这是 Windows 桌面测试环境的必要条件，无此初始化测试无法运行。
