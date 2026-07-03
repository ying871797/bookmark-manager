import 'package:flutter_test/flutter_test.dart';
import 'package:bookmark_manager/models/bookmark.dart';
import 'package:bookmark_manager/models/tag.dart';
import 'package:bookmark_manager/models/platform.dart';
import 'package:bookmark_manager/services/database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseService db;

  setUp(() async {
    db = DatabaseService.instance;
    await db.initForTesting();
  });

  tearDown(() async {
    await db.close();
  });

  group('Tag CRUD', () {
    test('应该能创建和获取标签', () async {
      final tag = Tag(id: '1', name: '技术', color: '#FF5722');
      await db.insertTag(tag);
      final retrieved = await db.getTag('1');
      expect(retrieved, isNotNull);
      expect(retrieved!.name, '技术');
    });

    test('应该能获取所有标签', () async {
      await db.insertTag(Tag(id: '1', name: '标签1'));
      await db.insertTag(Tag(id: '2', name: '标签2'));
      final tags = await db.getAllTags();
      expect(tags.length, 2);
    });

    test('应该能删除标签', () async {
      await db.insertTag(Tag(id: '1', name: '测试'));
      await db.deleteTag('1');
      final tag = await db.getTag('1');
      expect(tag, isNull);
    });
  });

  group('Bookmark CRUD', () {
    test('应该能创建和获取收藏', () async {
      final bookmark = Bookmark(
        id: '1',
        title: '测试文章',
        url: 'https://example.com',
        platform: Platform.zhihu,
      );
      await db.insertBookmark(bookmark);
      final retrieved = await db.getBookmark('1');
      expect(retrieved, isNotNull);
      expect(retrieved!.title, '测试文章');
    });

    test('应该能按平台筛选收藏', () async {
      await db.insertBookmark(Bookmark(
        id: '1', title: '知乎', url: 'url1', platform: Platform.zhihu,
      ));
      await db.insertBookmark(Bookmark(
        id: '2', title: 'B站', url: 'url2', platform: Platform.bilibili,
      ));
      final zhihuBookmarks = await db.getBookmarksByPlatform(Platform.zhihu);
      expect(zhihuBookmarks.length, 1);
    });

    test('应该能更新已读状态', () async {
      await db.insertBookmark(Bookmark(
        id: '1', title: '测试', url: 'url', platform: Platform.browser,
      ));
      await db.markAsRead('1');
      final bookmark = await db.getBookmark('1');
      expect(bookmark!.isRead, true);
    });
  });
}
