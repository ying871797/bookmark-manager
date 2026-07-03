import '../models/bookmark.dart';

class RecommendationService {
  List<Bookmark> recommend({
    required List<Bookmark> bookmarks,
    required List<String> preferredTags,
    int limit = 10,
  }) {
    final unreadBookmarks = bookmarks.where((b) => !b.isRead).toList();

    final scoredBookmarks = unreadBookmarks.map((bookmark) {
      final score = _calculateScore(bookmark, preferredTags);
      return MapEntry(bookmark, score);
    }).toList();

    scoredBookmarks.sort((a, b) => b.value.compareTo(a.value));

    return scoredBookmarks
        .take(limit)
        .map((entry) => entry.key)
        .toList();
  }

  double _calculateScore(Bookmark bookmark, List<String> preferredTags) {
    if (preferredTags.isEmpty) return 0;

    int matchCount = 0;
    for (final tagId in bookmark.tagIds) {
      if (preferredTags.contains(tagId)) {
        matchCount++;
      }
    }

    double score = matchCount / preferredTags.length;

    final daysSinceCreated = DateTime.now().difference(bookmark.createdAt).inDays;
    final timeFactor = 1.0 / (1.0 + daysSinceCreated * 0.1);
    score *= timeFactor;

    if (bookmark.isFavorite) {
      score *= 1.5;
    }

    return score;
  }

  List<String> analyzePreferredTags(List<Bookmark> readBookmarks) {
    final tagCount = <String, int>{};

    for (final bookmark in readBookmarks) {
      for (final tagId in bookmark.tagIds) {
        tagCount[tagId] = (tagCount[tagId] ?? 0) + 1;
      }
    }

    final sortedTags = tagCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedTags.take(5).map((e) => e.key).toList();
  }
}
