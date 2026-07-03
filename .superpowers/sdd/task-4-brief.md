## Task 4: WebSocket同步服务

**Files:**
- Create: `app/lib/services/sync_service.dart`
- Create: `app/test/services/sync_service_test.dart`

**Interfaces:**
- Consumes: DatabaseService (from `app/lib/services/database.dart`), Bookmark模型 (from `app/lib/models/bookmark.dart`)
- Produces: SyncService，处理与浏览器扩展的数据同步

### Test Code (write first, TDD)

创建 `app/test/services/sync_service_test.dart`：

```dart
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:bookmark_manager/services/sync_service.dart';

void main() {
  late SyncService syncService;

  setUp(() {
    syncService = SyncService.instance;
  });

  test('应该能解析浏览器扩展发送的收藏数据', () {
    final jsonStr = '''
    {
      "type": "sync_bookmarks",
      "platform": "zhihu",
      "bookmarks": [
        {
          "title": "测试文章",
          "url": "https://zhihu.com/answer/123",
          "description": "这是一篇测试文章"
        }
      ]
    }
    ''';

    final message = SyncMessage.fromJson(jsonDecode(jsonStr));
    expect(message.type, SyncMessageType.syncBookmarks);
    expect(message.platform, 'zhihu');
    expect(message.bookmarks, isNotNull);
    expect(message.bookmarks!.length, 1);
  });

  test('应该能生成正确的同步请求JSON', () {
    final request = SyncRequest(
      type: SyncRequestType.requestSync,
      platforms: ['zhihu', 'bilibili'],
    );
    final json = request.toJson();
    expect(json['type'], 'request_sync');
    expect(json['platforms'], ['zhihu', 'bilibili']);
  });
}
```

### Implementation Code

创建 `app/lib/services/sync_service.dart`：

```dart
import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../utils/constants.dart';
import '../models/bookmark.dart';
import '../models/platform.dart';
import 'database.dart';

enum SyncMessageType {
  syncBookmarks,
  syncComplete,
  error,
}

enum SyncRequestType {
  requestSync,
  startSync,
  stopSync,
}

class SyncMessage {
  final SyncMessageType type;
  final String? platform;
  final List<Bookmark>? bookmarks;
  final String? error;

  SyncMessage({
    required this.type,
    this.platform,
    this.bookmarks,
    this.error,
  });

  factory SyncMessage.fromJson(Map<String, dynamic> json) {
    return SyncMessage(
      type: _parseMessageType(json['type']),
      platform: json['platform'],
      bookmarks: json['bookmarks'] != null
          ? (json['bookmarks'] as List)
              .map((b) => Bookmark(
                    id: b['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
                    title: b['title'],
                    url: b['url'],
                    description: b['description'],
                    thumbnail: b['thumbnail'],
                    platform: Platform.fromId(json['platform'] ?? 'other'),
                  ))
              .toList()
          : null,
      error: json['error'],
    );
  }

  static SyncMessageType _parseMessageType(String? type) {
    switch (type) {
      case 'sync_bookmarks':
        return SyncMessageType.syncBookmarks;
      case 'sync_complete':
        return SyncMessageType.syncComplete;
      case 'error':
        return SyncMessageType.error;
      default:
        return SyncMessageType.error;
    }
  }
}

class SyncRequest {
  final SyncRequestType type;
  final List<String>? platforms;

  SyncRequest({required this.type, this.platforms});

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      if (platforms != null) 'platforms': platforms,
    };
  }
}

class SyncService {
  static SyncService? _instance;
  WebSocketChannel? _channel;
  final StreamController<SyncMessage> _messageController = StreamController<SyncMessage>.broadcast();
  bool _isConnected = false;

  SyncService._();

  static SyncService get instance {
    _instance ??= SyncService._();
    return _instance!;
  }

  Stream<SyncMessage> get messageStream => _messageController.stream;
  bool get isConnected => _isConnected;

  Future<void> connect() async {
    if (_isConnected) return;

    try {
      _channel = WebSocketChannel.connect(
        Uri.parse('ws://localhost:${AppConstants.syncPort}'),
      );

      _channel!.stream.listen(
        (data) {
          final message = SyncMessage.fromJson(jsonDecode(data));
          _messageController.add(message);
        },
        onError: (error) {
          _isConnected = false;
          _messageController.add(SyncMessage(
            type: SyncMessageType.error,
            error: error.toString(),
          ));
        },
        onDone: () {
          _isConnected = false;
        },
      );

      _isConnected = true;
    } catch (e) {
      _isConnected = false;
      rethrow;
    }
  }

  void disconnect() {
    _channel?.sink.close();
    _isConnected = false;
  }

  void sendRequest(SyncRequest request) {
    if (!_isConnected) {
      throw StateError('WebSocket未连接');
    }
    _channel!.sink.add(jsonEncode(request.toJson()));
  }

  Future<void> syncBookmarks(List<Bookmark> bookmarks) async {
    final db = DatabaseService.instance;
    for (final bookmark in bookmarks) {
      await db.insertBookmark(bookmark);
    }
  }

  void dispose() {
    disconnect();
    _messageController.close();
    _instance = null;
  }
}
```

### Steps

- [ ] **Step 1: 创建测试文件** (app/test/services/sync_service_test.dart)
- [ ] **Step 2: 运行测试验证失败** (`cd app; flutter test test/services/sync_service_test.dart`)
- [ ] **Step 3: 实现同步服务** (app/lib/services/sync_service.dart)
- [ ] **Step 4: 运行测试验证通过** (`cd app; flutter test test/services/sync_service_test.dart`)
- [ ] **Step 5: 提交** (`git add .; git commit -m "feat: 实现WebSocket同步服务"`)
