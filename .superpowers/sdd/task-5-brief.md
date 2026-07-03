## Task 5: 推荐算法服务

**Files:**
- Create: `app/lib/services/recommendation.dart`
- Create: `app/test/services/recommendation_test.dart`

**Interfaces:**
- Consumes: Bookmark模型 (from `app/lib/models/bookmark.dart`)
- Produces: RecommendationService，基于标签提供每日推荐

### Test Code (write first, TDD)

创建 `app/test/services/recommendation_test.dart`：

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:bookmark_manager/models/bookmark.dart';
import 'package:bookmark_manager/models/tag.dart';
import 'package:bookmark_manager/models/platform.dart';
import 'package:bookmark_manager/services/recommendation.dart';

void main() {
  late RecommendationService recommendationService;

  setUp(() {
    recommendationService = RecommendationService();
  });

  test('应该根据用户偏好标签推荐收藏', () {
    final bookmarks = [
      Bookmark(
        id: '1',
        title: 'Flutter教程',
        url: 'url1',
        platform: Platform.zhihu,
        tagIds: ['tech', 'flutter'],
        isRead: false,
      ),
      Bookmark(
        id: '2',
        title: '美食推荐',
        url: 'url2',
        platform: Platform.bilibili,
        tagIds: ['food'],
        isRead: false,
      ),
      Bookmark(
        id: '3',
        title: '编程技巧',
        url: 'url3',
        platform: Platform.zhihu,
        tagIds: ['tech', 'coding'],
        isRead: false,
      ),
    ];

    final preferredTags = ['tech', 'flutter'];
    final recommendations = recommendationService.recommend(
      bookmarks: bookmarks,
      preferredTags: preferredTags,
      limit: 2,
    );

    expect(recommendations.length, 2);
    expect(recommendations.first.tagIds, contains('tech'));
  });

  test('应该排除已读内容', () {
    final bookmarks = [
      Bookmark(
        id: '1',
        title: '已读文章',
        url: 'url1',
        platform: Platform.zhihu,
        tagIds: ['tech'],
        isRead: true,
      ),
      Bookmark(
        id: '2',
        title: '未读文章',
        url: 'url2',
        platform: Platform.zhihu,
        tagIds: ['tech'],
        isRead: false,
      ),
    ];

    final recommendations = recommendationService.recommend(
      bookmarks: bookmarks,
      preferredTags: ['tech'],
      limit: 10,
    );

    expect(recommendations.length, 1);
    expect(recommendations.first.id, '2');
  });

  test('应该支持跨平台混合推荐', () {
    final bookmarks = [
      Bookmark(
        id: '1', title: '知乎', url: 'url1',
        platform: Platform.zhihu, tagIds: ['tech'], isRead: false,
      ),
      Bookmark(
        id: '2', title: 'B站', url: 'url2',
        platform: Platform.bilibili, tagIds: ['tech'], isRead: false,
      ),
      Bookmark(
        id: '3', title: '浏览器', url: 'url3',
        platform: Platform.browser, tagIds: ['tech'], isRead: false,
      ),
    ];

    final recommendations = recommendationService.recommend(
      bookmarks: bookmarks,
      preferredTags: ['tech'],
      limit: 10,
    );

    final platforms = recommendations.map((b) => b.platform).toSet();
    expect(platforms.length, 3);
  });
}
```

### Implementation Code

创建 `app/lib/services/recommendation.dart`：

```dart
import '../models/bookmark.dart';

class RecommendationService {
  List<Bookmark> recommend({
    required List<Bookmark> bookmarks,
    required List<String> preferredTags,
    int limit = 10,
  }) {
    // 过滤未读内容
    final unreadBookmarks = bookmarks.where((b) => !b.isRead).toList();

    // 计算每个收藏的匹配分数
    final scoredBookmarks = unreadBookmarks.map((bookmark) {
      final score = _calculateScore(bookmark, preferredTags);
      return MapEntry(bookmark, score);
    }).toList();

    // 按分数降序排序
    scoredBookmarks.sort((a, b) => b.value.compareTo(a.value));

    // 返回前N个
    return scoredBookmarks
        .take(limit)
        .map((entry) => entry.key)
        .toList();
  }

  double _calculateScore(Bookmark bookmark, List<String> preferredTags) {
    if (preferredTags.isEmpty) return 0;

    // 计算标签匹配度
    int matchCount = 0;
    for (final tagId in bookmark.tagIds) {
      if (preferredTags.contains(tagId)) {
        matchCount++;
      }
    }

    // 基础分 = 匹配标签数 / 总偏好标签数
    double score = matchCount / preferredTags.length;

    // 时间衰减因子（最近收藏的加权）
    final daysSinceCreated = DateTime.now().difference(bookmark.createdAt).inDays;
    final timeFactor = 1.0 / (1.0 + daysSinceCreated * 0.1);
    score *= timeFactor;

    // 收藏夹加权
    if (bookmark.isFavorite) {
      score *= 1.5;
    }

    return score;
  }

  List<String> analyzePreferredTags(List<Bookmark> readBookmarks) {
    final tagCount = <String, int>{};

    for (final bookmark in readBookmarks) {
      for (final tagId in bookmark.tagIds) {
        tagCount[tagId] = (tagCount[tagId] ?? 0) + 1;
      }
    }

    final sortedTags = tagCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedTags.take(5).map((e) => e.key).toList();
  }
}
```

### Steps

- [ ] **Step 1: 创建测试文件** (app/test/services/recommendation_test.dart)
- [ ] **Step 2: 运行测试验证失败** (`cd app; flutter test test/services/recommendation_test.dart`)
- [ ] **Step 3: 实现推荐算法** (app/lib/services/recommendation.dart)
- [ ] **Step 4: 运行测试验证通过** (`cd app; flutter test test/services/recommendation_test.dart`)
- [ ] **Step 5: 提交** (`cd E:\code\AI_project\收藏夹管理器; git add .; git commit -m "feat: 实现基于标签的推荐算法"`)
