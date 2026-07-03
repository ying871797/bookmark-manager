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
      'type': _camelToSnake(type.name),
      if (platforms != null) 'platforms': platforms,
    };
  }

  static String _camelToSnake(String value) {
    return value.replaceAllMapped(
      RegExp(r'[A-Z]'),
      (match) => '_${match.group(0)!.toLowerCase()}',
    );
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
