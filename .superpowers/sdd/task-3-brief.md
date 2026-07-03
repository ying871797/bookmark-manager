## Task 3: SQLite数据库服务

**Files:**
- Create: `app/lib/services/database.dart`
- Create: `app/test/services/database_test.dart`

**Interfaces:**
- Consumes: Bookmark, Tag模型 (from `app/lib/models/`)
- Produces: DatabaseService单例，提供CRUD操作

### Test Code (write first, TDD)

创建 `app/test/services/database_test.dart`：

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:bookmark_manager/models/bookmark.dart';
import 'package:bookmark_manager/models/tag.dart';
import 'package:bookmark_manager/models/platform.dart';
import 'package:bookmark_manager/services/database.dart';

void main() {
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
```

### Implementation Code

创建 `app/lib/services/database.dart`：

```dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/bookmark.dart';
import '../models/tag.dart';
import '../models/platform.dart';

class DatabaseService {
  static DatabaseService? _instance;
  static Database? _database;

  DatabaseService._();

  static DatabaseService get instance {
    _instance ??= DatabaseService._();
    return _instance!;
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'bookmarks.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDatabase,
    );
  }

  Future<void> initForTesting() async {
    _database = await openDatabase(
      ':memory:',
      version: 1,
      onCreate: _createDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tags(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color TEXT DEFAULT '#2196F3',
        description TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE bookmarks(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        description TEXT,
        thumbnail TEXT,
        platform TEXT NOT NULL,
        tag_ids TEXT DEFAULT '',
        is_read INTEGER DEFAULT 0,
        is_favorite INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        last_read_at TEXT,
        synced_at TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_bookmarks_platform ON bookmarks(platform)');
    await db.execute('CREATE INDEX idx_bookmarks_is_read ON bookmarks(is_read)');
    await db.execute('CREATE INDEX idx_bookmarks_created_at ON bookmarks(created_at)');
  }

  // Tag CRUD
  Future<void> insertTag(Tag tag) async {
    final db = await database;
    await db.insert('tags', tag.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Tag?> getTag(String id) async {
    final db = await database;
    final maps = await db.query('tags', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Tag.fromMap(maps.first);
  }

  Future<List<Tag>> getAllTags() async {
    final db = await database;
    final maps = await db.query('tags', orderBy: 'name ASC');
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  Future<void> updateTag(Tag tag) async {
    final db = await database;
    await db.update('tags', tag.toMap(), where: 'id = ?', whereArgs: [tag.id]);
  }

  Future<void> deleteTag(String id) async {
    final db = await database;
    await db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }

  // Bookmark CRUD
  Future<void> insertBookmark(Bookmark bookmark) async {
    final db = await database;
    await db.insert('bookmarks', bookmark.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Bookmark?> getBookmark(String id) async {
    final db = await database;
    final maps = await db.query('bookmarks', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Bookmark.fromMap(maps.first);
  }

  Future<List<Bookmark>> getAllBookmarks({bool? isRead, Platform? platform}) async {
    final db = await database;
    String? whereClause;
    List<dynamic>? whereArgs;

    if (isRead != null && platform != null) {
      whereClause = 'is_read = ? AND platform = ?';
      whereArgs = [isRead ? 1 : 0, platform.id];
    } else if (isRead != null) {
      whereClause = 'is_read = ?';
      whereArgs = [isRead ? 1 : 0];
    } else if (platform != null) {
      whereClause = 'platform = ?';
      whereArgs = [platform.id];
    }

    final maps = await db.query(
      'bookmarks',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Bookmark.fromMap(map)).toList();
  }

  Future<List<Bookmark>> getBookmarksByPlatform(Platform platform) async {
    return getAllBookmarks(platform: platform);
  }

  Future<List<Bookmark>> getUnreadBookmarks({int? limit}) async {
    final db = await database;
    final maps = await db.query(
      'bookmarks',
      where: 'is_read = 0',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return maps.map((map) => Bookmark.fromMap(map)).toList();
  }

  Future<void> updateBookmark(Bookmark bookmark) async {
    final db = await database;
    await db.update('bookmarks', bookmark.toMap(), where: 'id = ?', whereArgs: [bookmark.id]);
  }

  Future<void> markAsRead(String id) async {
    final db = await database;
    await db.update(
      'bookmarks',
      {'is_read': 1, 'last_read_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> toggleFavorite(String id) async {
    final db = await database;
    final bookmark = await getBookmark(id);
    if (bookmark != null) {
      await db.update(
        'bookmarks',
        {'is_favorite': bookmark.isFavorite ? 0 : 1},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  Future<void> deleteBookmark(String id) async {
    final db = await database;
    await db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
    _instance = null;
  }
}
```

### Steps

- [ ] **Step 1: 先创建测试文件** (app/test/services/database_test.dart)
- [ ] **Step 2: 运行测试验证失败** (`cd app; flutter test test/services/database_test.dart`)
- [ ] **Step 3: 实现数据库服务** (app/lib/services/database.dart)
- [ ] **Step 4: 运行测试验证通过** (`cd app; flutter test test/services/database_test.dart`)
- [ ] **Step 5: 提交** (`git add .; git commit -m "feat: 实现SQLite数据库服务"`)
