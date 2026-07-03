import 'package:flutter_test/flutter_test.dart';
import 'package:bookmark_manager/models/bookmark.dart';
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
