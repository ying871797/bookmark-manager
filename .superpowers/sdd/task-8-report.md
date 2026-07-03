# Task 8 Report: Flutter UI - 首页和收藏列表

## 实现内容

### 创建的文件
- `app/lib/widgets/bookmark_card.dart` — BookmarkCard 收藏卡片组件
  - 展示平台标签、标题、描述、时间戳、标签列表
  - 支持 onTap / onFavoriteToggle / onMarkAsRead 回调
  - 未读红点、收藏心形图标
  - 平台色彩方案：知乎蓝色、B站粉红、浏览器橙色

- `app/lib/screens/home_screen.dart` — 首页每日推荐
  - `recommendationsProvider` (FutureProvider) — 读取所有收藏 → 分析已读标签偏好 → 推荐未读内容
  - 异步加载态 / 空推荐态 / 错误态
  - 通过 ref.invalidate 在 markAsRead/toggleFavorite 后重新计算推荐

- `app/lib/screens/bookmarks_screen.dart` — 收藏列表
  - `bookmarksProvider` (FutureProvider) — 读取所有收藏
  - `platformFilterProvider` (StateProvider) — 平台筛选
  - PopupMenuButton 平台选择器（全部/知乎/B站/浏览器/其他）

- `app/lib/screens/tags_screen.dart` — 标签页面占位

### 修改的文件
- `app/lib/main.dart` — 重写为 MainScreen + NavigationBar（推荐/收藏/标签三个Tab）
- `app/test/widget_test.dart` — 更新测试以适配新的 UI 结构

## 验证结果

### flutter analyze
```
info - 'withOpacity' is deprecated and shouldn't be used.
  lib/widgets/bookmark_card.dart:62:67
  lib/widgets/bookmark_card.dart:149:48
```
仅 2 个 info 级别不推荐使用提示，为 brief 源文件中使用了 withOpacity。无 error/warning。

### flutter test
```
00:01 +14: All tests passed!
```
- 11 个原有测试通过
- 3 个新的 widget 测试通过（App title / NavigationBar destinations / HomeScreen AppBar）

## 自我审查

1. `bookmark_card.dart` 中 `_getPlatformColor`/`_getPlatformIcon` 对 `Platform.other` 使用了 `default` 分支处理，覆盖完整。

2. 首页推荐逻辑逻辑与 Task 5 的 RecommendationService 一致：
   - 分析已读标签偏好 → 按匹配度+时效性+收藏权重打分 → 返回 Top 10

3. TagId 在 BookmarkCard 中直接展示原始 ID（如 zhihu, python），未来需配合 TagService 解析为名称。

4. `withOpacity` 的 deprecation warnings 来自 brief 中的源代码，未擅自修改。

5. NavigationBar 使用 IndexedStack（隐藏 Tab 切换），保持页面状态。

6. widget_test 中泵 MyApp 时需外层包裹 ProviderScope，因为 MyApp.build 返回 MaterialApp（不含 ProviderScope）。

## Concerns

- `withOpacity` 在 Flutter SDK 中已被标记为 info 级别不推荐。建议后续升级为 `.withValues(alpha: x)`。
- 同步按钮当前仅显示 SnackBar 提示，未连接实际 sync_service，需 Task 9 整合。
- 标签管理页面为占位状态。
- 测试中访问文件系统可能因 sqflite 在测试环境中使用内存数据库而正常工作，但 `getDatabasesPath()` 依赖于平台通道 mock，需确保 CI 环境中环境一致。
