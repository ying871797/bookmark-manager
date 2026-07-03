import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database.dart';
import '../widgets/bookmark_card.dart';
import '../models/bookmark.dart';
import '../models/platform.dart';
import 'home_screen.dart';

final bookmarksProvider = FutureProvider<List<Bookmark>>((ref) async {
  return DatabaseService.instance.getAllBookmarks();
});

class PlatformFilter extends Notifier<Platform?> {
  @override
  Platform? build() => null;

  void set(Platform? platform) => state = platform;
}

final platformFilterProvider =
    NotifierProvider<PlatformFilter, Platform?>(PlatformFilter.new);

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(syncEventProvider, (_, __) {
      ref.invalidate(bookmarksProvider);
    });

    final bookmarksAsync = ref.watch(bookmarksProvider);
    final platformFilter = ref.watch(platformFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的收藏'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '刷新',
            onPressed: () {
              ref.invalidate(bookmarksProvider);
            },
          ),
          PopupMenuButton<Platform?>(
            icon: const Icon(Icons.filter_list),
            onSelected: (platform) {
              ref.read(platformFilterProvider.notifier).set(platform);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: null,
                child: Text('全部平台'),
              ),
              ...Platform.values.map((platform) {
                return PopupMenuItem(
                  value: platform,
                  child: Text(platform.displayName),
                );
              }),
            ],
          ),
        ],
      ),
      body: bookmarksAsync.when(
        data: (bookmarks) {
          var filteredBookmarks = platformFilter != null
              ? bookmarks.where((b) => b.platform == platformFilter).toList()
              : bookmarks;

          if (filteredBookmarks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmark_border, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '暂无收藏',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: filteredBookmarks.length,
            itemBuilder: (context, index) {
              final bookmark = filteredBookmarks[index];
              return BookmarkCard(
                bookmark: bookmark,
                onTap: () async {
                  await DatabaseService.instance.markAsRead(bookmark.id);
                  ref.invalidate(bookmarksProvider);
                },
                onFavoriteToggle: () async {
                  await DatabaseService.instance.toggleFavorite(bookmark.id);
                  ref.invalidate(bookmarksProvider);
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('加载失败: $error'),
        ),
      ),
    );
  }
}
