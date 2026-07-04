import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database.dart';
import '../services/recommendation.dart';
import '../utils/providers.dart';
import '../widgets/bookmark_card.dart';
import '../widgets/skeletons.dart';
import '../models/bookmark.dart';
import 'bookmark_detail_screen.dart';

final recommendationsProvider = FutureProvider<List<Bookmark>>((ref) async {
  final db = DatabaseService.instance;
  final recommendationService = RecommendationService();

  final allBookmarks = await db.getAllBookmarks();
  final readBookmarks = allBookmarks.where((b) => b.isRead).toList();

  final preferredTags = recommendationService.analyzePreferredTags(readBookmarks);

  return recommendationService.recommend(
    bookmarks: allBookmarks,
    preferredTags: preferredTags,
    limit: 10,
  );
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(syncEventProvider, (_, __) {
      ref.invalidate(recommendationsProvider);
    });

    final recommendationsAsync = ref.watch(recommendationsProvider);
    final tagNamesAsync = ref.watch(tagNamesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('每日推荐'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '刷新推荐',
            onPressed: () {
              ref.invalidate(recommendationsProvider);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('已刷新'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
      body: recommendationsAsync.when(
        data: (bookmarks) {
          if (bookmarks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmark_border, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('暂无推荐', style: TextStyle(fontSize: 18, color: Colors.grey)),
                  SizedBox(height: 8),
                  Text('同步收藏夹后，这里会显示每日推荐', style: TextStyle(fontSize: 14, color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: bookmarks.length,
            itemBuilder: (context, index) {
              final bookmark = bookmarks[index];
              return BookmarkCard(
                bookmark: bookmark,
                tagNames: tagNamesAsync.asData?.value ?? {},
                onTap: () async {
                  await DatabaseService.instance.markAsRead(bookmark.id);
                  ref.invalidate(recommendationsProvider);
                  if (context.mounted) {
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BookmarkDetailScreen(bookmark: bookmark),
                      ),
                    );
                    if (result == true) {
                      ref.invalidate(recommendationsProvider);
                    }
                  }
                },
                onFavoriteToggle: () async {
                  await DatabaseService.instance.toggleFavorite(bookmark.id);
                  ref.invalidate(recommendationsProvider);
                },
              );
            },
          );
        },
        loading: () => const BookmarkListSkeleton(itemCount: 5),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text('加载失败',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              const SizedBox(height: 4),
              Text('$e',
                style: TextStyle(fontSize: 13, color: Colors.grey[400]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('重试'),
                onPressed: () => ref.invalidate(recommendationsProvider),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
