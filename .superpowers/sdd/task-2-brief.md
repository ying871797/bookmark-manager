## Task 2: 数据模型定义

**Files:**
- Create: `app/lib/models/bookmark.dart`
- Create: `app/lib/models/tag.dart`
- Create: `app/lib/models/platform.dart`

**Interfaces:**
- Produces: Bookmark, Tag, Platform数据模型

- [ ] **Step 1: 创建平台枚举**

创建 `app/lib/models/platform.dart`：

```dart
enum Platform {
  zhihu('知乎', 'zhihu'),
  bilibili('B站', 'bilibili'),
  browser('浏览器', 'browser'),
  other('其他', 'other');

  final String displayName;
  final String id;

  const Platform(this.displayName, this.id);

  static Platform fromId(String id) {
    return Platform.values.firstWhere(
      (p) => p.id == id,
      orElse: () => Platform.other,
    );
  }
}
```

- [ ] **Step 2: 创建标签模型**

创建 `app/lib/models/tag.dart`：

```dart
class Tag {
  final String id;
  final String name;
  final String color;
  final String? description;
  final DateTime createdAt;

  Tag({
    required this.id,
    required this.name,
    this.color = '#2196F3',
    this.description,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Tag.fromMap(Map<String, dynamic> map) {
    return Tag(
      id: map['id'],
      name: map['name'],
      color: map['color'] ?? '#2196F3',
      description: map['description'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Tag copyWith({
    String? name,
    String? color,
    String? description,
  }) {
    return Tag(
      id: id,
      name: name ?? this.name,
      color: color ?? this.color,
      description: description ?? this.description,
      createdAt: createdAt,
    );
  }
}
```

- [ ] **Step 3: 创建收藏夹项目模型**

创建 `app/lib/models/bookmark.dart`：

```dart
import 'platform.dart';

class Bookmark {
  final String id;
  final String title;
  final String url;
  final String? description;
  final String? thumbnail;
  final Platform platform;
  final List<String> tagIds;
  final bool isRead;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime? lastReadAt;
  final DateTime syncedAt;

  Bookmark({
    required this.id,
    required this.title,
    required this.url,
    this.description,
    this.thumbnail,
    required this.platform,
    this.tagIds = const [],
    this.isRead = false,
    this.isFavorite = false,
    DateTime? createdAt,
    this.lastReadAt,
    DateTime? syncedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        syncedAt = syncedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'description': description,
      'thumbnail': thumbnail,
      'platform': platform.id,
      'tag_ids': tagIds.join(','),
      'is_read': isRead ? 1 : 0,
      'is_favorite': isFavorite ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'last_read_at': lastReadAt?.toIso8601String(),
      'synced_at': syncedAt.toIso8601String(),
    };
  }

  factory Bookmark.fromMap(Map<String, dynamic> map) {
    return Bookmark(
      id: map['id'],
      title: map['title'],
      url: map['url'],
      description: map['description'],
      thumbnail: map['thumbnail'],
      platform: Platform.fromId(map['platform']),
      tagIds: (map['tag_ids'] as String?)?.split(',').where((s) => s.isNotEmpty).toList() ?? [],
      isRead: map['is_read'] == 1,
      isFavorite: map['is_favorite'] == 1,
      createdAt: DateTime.parse(map['created_at']),
      lastReadAt: map['last_read_at'] != null ? DateTime.parse(map['last_read_at']) : null,
      syncedAt: DateTime.parse(map['synced_at']),
    );
  }

  Bookmark copyWith({
    String? title,
    String? url,
    String? description,
    String? thumbnail,
    Platform? platform,
    List<String>? tagIds,
    bool? isRead,
    bool? isFavorite,
    DateTime? lastReadAt,
  }) {
    return Bookmark(
      id: id,
      title: title ?? this.title,
      url: url ?? this.url,
      description: description ?? this.description,
      thumbnail: thumbnail ?? this.thumbnail,
      platform: platform ?? this.platform,
      tagIds: tagIds ?? this.tagIds,
      isRead: isRead ?? this.isRead,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt,
      lastReadAt: lastReadAt ?? this.lastReadAt,
      syncedAt: syncedAt,
    );
  }
}
```

- [ ] **Step 4: 验证模型编译**

```bash
cd app
flutter analyze
```

- [ ] **Step 5: 提交**

```bash
git add .
git commit -m "feat: 添加数据模型（Bookmark, Tag, Platform）"
```
