import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpServer, InternetAddress, WebSocket, WebSocketTransformer;

import 'package:sqflite/sqflite.dart';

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
                    platform: Platform.fromId(b['platform'] ?? 'other'),
                    createdAt: b['createdAt'] != null ? DateTime.tryParse(b['createdAt'].toString()) : null,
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
  HttpServer? _server;
  WebSocket? _socket;
  final StreamController<SyncMessage> _messageController = StreamController<SyncMessage>.broadcast();
  bool _isRunning = false;

  SyncService._();

  static SyncService get instance {
    _instance ??= SyncService._();
    return _instance!;
  }

  Stream<SyncMessage> get messageStream => _messageController.stream;
  bool get isRunning => _isRunning;

  Future<void> start() async {
    if (_isRunning) return;

    _server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      AppConstants.syncPort,
    );

    _isRunning = true;

    _server!.listen((request) {
      if (request.uri.path == '/') {
        WebSocketTransformer.upgrade(request).then((ws) {
          _socket = ws;
          ws.listen(
            (data) async {
              try {
                final message = SyncMessage.fromJson(jsonDecode(data));
                if (message.type == SyncMessageType.syncBookmarks && message.bookmarks != null) {
                  await syncBookmarks(message.bookmarks!);
                }
                _messageController.add(message);
              } catch (e) {
                _messageController.add(SyncMessage(
                  type: SyncMessageType.error,
                  error: e.toString(),
                ));
              }
            },
            onError: (error) {
              _messageController.add(SyncMessage(
                type: SyncMessageType.error,
                error: error.toString(),
              ));
            },
            onDone: () {
              _socket = null;
            },
          );
        }).catchError((e) {
          print('[SyncService] WebSocket upgrade failed: $e');
          request.response.statusCode = 400;
          request.response.write('WebSocket upgrade failed');
          request.response.close();
        });
      } else {
        request.response.statusCode = 404;
        request.response.close();
      }
    });
  }

  void stop() {
    _socket?.close();
    _server?.close(force: true);
    _server = null;
    _socket = null;
    _isRunning = false;
  }

  Future<void> syncBookmarks(List<Bookmark> bookmarks) async {
    final db = await DatabaseService.instance.database;
    final batch = db.batch();
    for (final bookmark in bookmarks) {
      batch.insert('bookmarks', bookmark.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  void dispose() {
    stop();
    _messageController.close();
    _instance = null;
  }
}
