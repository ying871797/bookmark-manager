## Task 8: Flutter UI - 首页和收藏列表

**Files:**
- Create: `app/lib/widgets/bookmark_card.dart`
- Create: `app/lib/screens/home_screen.dart`
- Create: `app/lib/screens/bookmarks_screen.dart`
- Create: `app/lib/screens/tags_screen.dart` (placeholder)
- Modify: `app/lib/main.dart`

**Interfaces:**
- Consumes: DatabaseService (from `app/lib/services/database.dart`), RecommendationService (from `app/lib/services/recommendation.dart`), Bookmark模型 (from `app/lib/models/bookmark.dart`)
- Produces: 首页（每日推荐）和收藏列表页面

- [ ] **Step 1: 创建收藏卡片组件**

创建 `app/lib/widgets/bookmark_card.dart`：

```dart
import 'package:flutter/material.dart';
import '../models/bookmark.dart';
import '../models/platform.dart';

class BookmarkCard extends StatelessWidget {
  final Bookmark bookmark;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onMarkAsRead;

  const BookmarkCard({
    super.key,
    required this.bookmark,
    this.onTap,
    this.onFavoriteToggle,
    this.onMarkAsRead,
  });

  Color _getPlatformColor(Platform platform) {
    switch (platform) {
      case Platform.zhihu:
        return const Color(0xFF0084FF);
      case Platform.bilibili:
        return const Color(0xFFFB7299);
      case Platform.browser:
        return const Color(0xFFFF9800);
      default:
        return Colors.grey;
    }
  }

  IconData _getPlatformIcon(Platform platform) {
    switch (platform) {
      case Platform.zhihu:
        return Icons.question_answer;
      case Platform.bilibili:
        return Icons.play_circle_fill;
      case Platform.browser:
        return Icons.language;
      default:
        return Icons.bookmark;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getPlatformColor(bookmark.platform).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getPlatformIcon(bookmark.platform),
                          size: 14,
                          color: _getPlatformColor(bookmark.platform),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          bookmark.platform.displayName,
                          style: TextStyle(
                            fontSize: 12,
                            color: _getPlatformColor(bookmark.platform),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (!bookmark.isRead)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                  IconButton(
                    icon: Icon(
                      bookmark.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: bookmark.isFavorite ? Colors.red : Colors.grey,
                      size: 20,
                    ),
                    onPressed: onFavoriteToggle,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                bookmark.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (bookmark.description != null && bookmark.description!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  bookmark.description!,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.access_time, size: 14, color: Colors.grey[400]),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(bookmark.createdAt),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                  const Spacer(),
                  if (bookmark.tagIds.isNotEmpty)
                    Wrap(
                      spacing: 4,
                      children: bookmark.tagIds.take(3).map((tagId) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            tagId,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.blue,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 7) {
      return '${date.month}/${date.day}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}天前';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}小时前';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}分钟前';
    } else {
      return '刚刚';
    }
  }
}
```

- [ ] **Step 2: 创建首页（每日推荐）**

创建 `app/lib/screens/home_screen.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database.dart';
import '../services/recommendation.dart';
import '../widgets/bookmark_card.dart';
import '../models/bookmark.dart';

final recommendationsProvider = FutureProvider<List<Bookmark>>((ref) async {
  final db = DatabaseService.instance;
  final recommendationService = RecommendationService();
  
  final allBookmarks = await db.getAllBookmarks();
  final readBookmarks = allBookmarks.where((b) => b.isRead).toList();
  
  final preferredTags = recommendationService.analyzePreferredTags(readBookmarks);
  
  return recommendationService.recommend(
    bookmarks: allBookmarks,
    preferredTags: preferredTags,
    limit: 10,
  );
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recommendationsAsync = ref.watch(recommendationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('每日推荐'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('正在同步收藏夹...')),
              );
            },
          ),
        ],
      ),
      body: recommendationsAsync.when(
        data: (bookmarks) {
          if (bookmarks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmark_border, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '暂无推荐',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '同步收藏夹后，这里会显示每日推荐',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: bookmarks.length,
            itemBuilder: (context, index) {
              final bookmark = bookmarks[index];
              return BookmarkCard(
                bookmark: bookmark,
                onTap: () async {
                  await DatabaseService.instance.markAsRead(bookmark.id);
                  ref.invalidate(recommendationsProvider);
                },
                onFavoriteToggle: () async {
                  await DatabaseService.instance.toggleFavorite(bookmark.id);
                  ref.invalidate(recommendationsProvider);
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('加载失败: $error'),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: 创建收藏列表页面**

创建 `app/lib/screens/bookmarks_screen.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database.dart';
import '../widgets/bookmark_card.dart';
import '../models/bookmark.dart';
import '../models/platform.dart';

final bookmarksProvider = FutureProvider<List<Bookmark>>((ref) async {
  return DatabaseService.instance.getAllBookmarks();
});

final platformFilterProvider = StateProvider<Platform?>((ref) => null);

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarksAsync = ref.watch(bookmarksProvider);
    final platformFilter = ref.watch(platformFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的收藏'),
        actions: [
          PopupMenuButton<Platform?>(
            icon: const Icon(Icons.filter_list),
            onSelected: (platform) {
              ref.read(platformFilterProvider.notifier).state = platform;
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: null,
                child: Text('全部平台'),
              ),
              ...Platform.values.map((platform) {
                return PopupMenuItem(
                  value: platform,
                  child: Text(platform.displayName),
                );
              }),
            ],
          ),
        ],
      ),
      body: bookmarksAsync.when(
        data: (bookmarks) {
          var filteredBookmarks = platformFilter != null
              ? bookmarks.where((b) => b.platform == platformFilter).toList()
              : bookmarks;

          if (filteredBookmarks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmark_border, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '暂无收藏',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: filteredBookmarks.length,
            itemBuilder: (context, index) {
              final bookmark = filteredBookmarks[index];
              return BookmarkCard(
                bookmark: bookmark,
                onTap: () async {
                  await DatabaseService.instance.markAsRead(bookmark.id);
                  ref.invalidate(bookmarksProvider);
                },
                onFavoriteToggle: () async {
                  await DatabaseService.instance.toggleFavorite(bookmark.id);
                  ref.invalidate(bookmarksProvider);
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('加载失败: $error'),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: 更新main.dart集成页面**

编辑 `app/lib/main.dart`（覆盖整个文件）：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'utils/constants.dart';
import 'screens/home_screen.dart';
import 'screens/bookmarks_screen.dart';
import 'screens/tags_screen.dart';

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
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final _screens = [
    const HomeScreen(),
    const BookmarksScreen(),
    const TagsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.recommend),
            selectedIcon: Icon(Icons.recommend, color: Colors.blue),
            label: '推荐',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark, color: Colors.blue),
            label: '收藏',
          ),
          NavigationDestination(
            icon: Icon(Icons.label_outline),
            selectedIcon: Icon(Icons.label, color: Colors.blue),
            label: '标签',
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: 创建标签管理页面占位**

创建 `app/lib/screens/tags_screen.dart`：

```dart
import 'package:flutter/material.dart';

class TagsScreen extends StatelessWidget {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('标签管理'),
      ),
      body: const Center(
        child: Text('标签管理功能开发中...'),
      ),
    );
  }
}
```

- [ ] **Step 6: 运行flutter analyze验证**

```bash
cd app
flutter analyze
```

- [ ] **Step 7: 提交**

```bash
cd ..
git add .
git commit -m "feat: 实现首页推荐和收藏列表UI"
```
