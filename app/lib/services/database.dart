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

  Future<void> markMultipleAsRead(List<String> ids) async {
    final db = await database;
    final batch = db.batch();
    final now = DateTime.now().toIso8601String();
    for (final id in ids) {
      batch.update(
        'bookmarks',
        {'is_read': 1, 'last_read_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> toggleMultipleFavorite(List<String> ids) async {
    final db = await database;
    final batch = db.batch();
    for (final id in ids) {
      final bookmark = await getBookmark(id);
      if (bookmark != null) {
        batch.update(
          'bookmarks',
          {'is_favorite': bookmark.isFavorite ? 0 : 1},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteMultipleBookmarks(List<String> ids) async {
    final db = await database;
    final batch = db.batch();
    for (final id in ids) {
      batch.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  }

  Future<void> addTagToMultipleBookmarks(List<String> ids, String tagId) async {
    final db = await database;
    final batch = db.batch();
    for (final id in ids) {
      final bookmark = await getBookmark(id);
      if (bookmark != null && !bookmark.tagIds.contains(tagId)) {
        final updated = [...bookmark.tagIds, tagId];
        batch.update(
          'bookmarks',
          {'tag_ids': updated.join(',')},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
    _instance = null;
  }
}

