import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:bookmark_manager/services/sync_service.dart';

void main() {
  setUp(() {
    SyncService.instance;
  });

  test('应该能解析浏览器扩展发送的收藏数据', () {
    const jsonStr = '''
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
