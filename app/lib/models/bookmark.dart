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
