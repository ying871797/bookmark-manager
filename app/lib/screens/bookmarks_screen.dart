import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database.dart';
import '../widgets/bookmark_card.dart';
import '../widgets/skeletons.dart';
import '../models/bookmark.dart';
import '../models/platform.dart';
import '../utils/providers.dart';
import '../main.dart';
import 'bookmark_detail_screen.dart';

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

enum _SortMode { newest, oldest, titleAsc, titleDesc, unreadFirst }

const Map<Platform, Color> _platformColors = {
  Platform.zhihu: Color(0xFF0084FF),
  Platform.bilibili: Color(0xFFFB7299),
  Platform.browser: Color(0xFFFF9800),
  Platform.other: Colors.grey,
};

const Map<Platform, Color> _platformBgColors = {
  Platform.zhihu: Color(0x1A0084FF),
  Platform.bilibili: Color(0x1AFB7299),
  Platform.browser: Color(0x1AFF9800),
  Platform.other: Color(0x1A9E9E9E),
};

const Map<Platform, Color> _platformBadgeColors = {
  Platform.zhihu: Color(0x330084FF),
  Platform.bilibili: Color(0x33FB7299),
  Platform.browser: Color(0x33FF9800),
  Platform.other: Color(0x339E9E9E),
};

const Map<Platform, IconData> _platformIcons = {
  Platform.zhihu: Icons.question_answer,
  Platform.bilibili: Icons.play_circle_fill,
  Platform.browser: Icons.language,
  Platform.other: Icons.bookmark,
};

List<MapEntry<Platform, List<Bookmark>>> _groupByPlatform(List<Bookmark> bookmarks) {
  final map = <Platform, List<Bookmark>>{};
  for (final p in Platform.values) { map[p] = []; }
  for (final b in bookmarks) { map[b.platform]!.add(b); }
  return map.entries
    .where((e) => e.value.isNotEmpty)
    .toList()
    ..sort((a, b) => b.value.length.compareTo(a.value.length));
}

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});
  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  _SortMode _sortMode = _SortMode.newest;
  bool _isSelectionMode = false;
  bool _isCategoryView = false;
  final Set<String> _selectedIds = {};
  final Set<Platform> _expandedPlatforms = Platform.values.toSet();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelectionMode(String id) {
    setState(() {
      if (_isSelectionMode) {
        if (_selectedIds.contains(id)) {
          _selectedIds.remove(id);
          if (_selectedIds.isEmpty) _isSelectionMode = false;
        } else {
          _selectedIds.add(id);
        }
      } else {
        _isSelectionMode = true;
        _selectedIds.add(id);
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
  }

  void _selectAll(List<Bookmark> bookmarks) {
    setState(() => _selectedIds.addAll(bookmarks.map((b) => b.id)));
  }

  List<Bookmark> _sortAndFilter(List<Bookmark> bookmarks) {
    var filtered = bookmarks;

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered.where((b) =>
        b.title.toLowerCase().contains(q) ||
        (b.description?.toLowerCase().contains(q) ?? false) ||
        b.url.toLowerCase().contains(q)
      ).toList();
    }

    final pf = ref.read(platformFilterProvider);
    if (!_isCategoryView && pf != null) {
      filtered = filtered.where((b) => b.platform == pf).toList();
    }

    final tagId = ref.read(selectedTagIdProvider);
    if (tagId != null) filtered = filtered.where((b) => b.tagIds.contains(tagId)).toList();

    switch (_sortMode) {
      case _SortMode.newest: filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case _SortMode.oldest: filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case _SortMode.titleAsc: filtered.sort((a, b) => a.title.compareTo(b.title));
      case _SortMode.titleDesc: filtered.sort((a, b) => b.title.compareTo(a.title));
      case _SortMode.unreadFirst:
        filtered.sort((a, b) {
          if (a.isRead != b.isRead) return a.isRead ? 1 : -1;
          return b.createdAt.compareTo(a.createdAt);
        });
    }
    return filtered;
  }

  Future<void> _batchMarkRead() async {
    await DatabaseService.instance.markMultipleAsRead(_selectedIds.toList());
    ref.invalidate(bookmarksProvider);
    _exitSelectionMode();
  }

  Future<void> _batchToggleFavorite() async {
    await DatabaseService.instance.toggleMultipleFavorite(_selectedIds.toList());
    ref.invalidate(bookmarksProvider);
    _exitSelectionMode();
  }

  Future<void> _batchDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('批量删除'),
        content: Text('确定要删除选中的 ${_selectedIds.length} 个书签吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await DatabaseService.instance.deleteMultipleBookmarks(_selectedIds.toList());
      ref.invalidate(bookmarksProvider);
      _exitSelectionMode();
    }
  }

  Future<void> _batchAddTag() async {
    final tags = await DatabaseService.instance.getAllTags();
    if (!mounted) return;
    final selectedTagIds = <String>{};
    final result = await showDialog<List<String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加标签到选中项'),
        content: SizedBox(
          width: double.maxFinite,
          child: tags.isEmpty
              ? const Text('暂无可用标签')
              : StatefulBuilder(
                  builder: (ctx2, setDlgState) => ListView(
                    shrinkWrap: true,
                    children: tags.map((tag) {
                      final color = Color(int.parse(tag.color.replaceFirst('#', '0xFF')));
                      return CheckboxListTile(
                        value: selectedTagIds.contains(tag.id),
                        title: Text(tag.name),
                        secondary: Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                        onChanged: (checked) {
                          setDlgState(() {
                            if (checked == true) { selectedTagIds.add(tag.id); }
                            else { selectedTagIds.remove(tag.id); }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            onPressed: selectedTagIds.isEmpty ? null : () => Navigator.pop(ctx, selectedTagIds.toList()),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      final ids = _selectedIds.toList();
      for (final tagId in result) {
        await DatabaseService.instance.addTagToMultipleBookmarks(ids, tagId);
      }
      ref.invalidate(bookmarksProvider);
      _exitSelectionMode();
    }
  }

  Widget _buildEmptyState() {
    return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(_searchQuery.isNotEmpty ? Icons.search_off : Icons.bookmark_border, size: 64, color: Colors.grey),
        const SizedBox(height: 16),
        Text(_searchQuery.isNotEmpty ? '未找到匹配的收藏' : '暂无收藏', style: const TextStyle(fontSize: 18, color: Colors.grey)),
        if (_searchQuery.isNotEmpty) ...[
          const SizedBox(height: 8),
          TextButton(onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); }, child: const Text('清除搜索')),
        ],
      ],
    ));
  }

  Widget _buildSectionHeader(Platform platform, int count) {
    final color = _platformColors[platform]!;
    final bgColor = _platformBgColors[platform]!;
    final badgeColor = _platformBadgeColors[platform]!;
    final isExpanded = _expandedPlatforms.contains(platform);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          setState(() {
            if (isExpanded) { _expandedPlatforms.remove(platform); }
            else { _expandedPlatforms.add(platform); }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(_platformIcons[platform], size: 18, color: color),
            const SizedBox(width: 6),
            Text(platform.displayName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(10)),
              child: Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: color)),
            ),
            const Spacer(),
            AnimatedRotation(
              turns: isExpanded ? 0.0 : -0.25,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.expand_more, color: color),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildBookmarkItem(Bookmark bm, Map<String, String> tagNames) {
    return BookmarkCard(
      bookmark: bm,
      tagNames: tagNames,
      showCheckbox: _isSelectionMode,
      isSelected: _selectedIds.contains(bm.id),
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelectionMode(bm.id);
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (_) => BookmarkDetailScreen(bookmark: bm)))
            .then((r) { if (r == true) ref.invalidate(bookmarksProvider); });
        }
      },
      onLongPress: () => _toggleSelectionMode(bm.id),
      onFavoriteToggle: _isSelectionMode
          ? null
          : () async {
              await DatabaseService.instance.toggleFavorite(bm.id);
              ref.invalidate(bookmarksProvider);
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(syncEventProvider, (_, __) => ref.invalidate(bookmarksProvider));

    final bookmarksAsync = ref.watch(bookmarksProvider);
    final tagNamesAsync = ref.watch(tagNamesProvider);
    final tagNames = tagNamesAsync.asData?.value ?? {};
    final selectedTagId = ref.watch(selectedTagIdProvider);
    final selectedTagName = selectedTagId != null ? tagNames[selectedTagId] ?? selectedTagId : null;

    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode
            ? Text('已选 ${_selectedIds.length} 项')
            : Text(selectedTagName != null ? '标签: $selectedTagName' : '我的收藏'),
        actions: [
          if (_isSelectionMode)
            IconButton(icon: const Icon(Icons.close), tooltip: '取消选择', onPressed: _exitSelectionMode)
          else ...[
            IconButton(
              icon: Icon(_isCategoryView ? Icons.list : Icons.category),
              tooltip: _isCategoryView ? '列表视图' : '分类视图',
              onPressed: () => setState(() => _isCategoryView = !_isCategoryView),
            ),
            IconButton(icon: const Icon(Icons.refresh), tooltip: '刷新', onPressed: () => ref.invalidate(bookmarksProvider)),
            PopupMenuButton<_SortMode>(
              icon: const Icon(Icons.sort),
              tooltip: '排序',
              onSelected: (m) => setState(() => _sortMode = m),
              itemBuilder: (_) => [
                PopupMenuItem(value: _SortMode.newest, child: Text('${_sortMode == _SortMode.newest ? "✓ " : ""}最新优先')),
                PopupMenuItem(value: _SortMode.oldest, child: Text('${_sortMode == _SortMode.oldest ? "✓ " : ""}最早优先')),
                PopupMenuItem(value: _SortMode.titleAsc, child: Text('${_sortMode == _SortMode.titleAsc ? "✓ " : ""}标题 A-Z')),
                PopupMenuItem(value: _SortMode.titleDesc, child: Text('${_sortMode == _SortMode.titleDesc ? "✓ " : ""}标题 Z-A')),
                PopupMenuItem(value: _SortMode.unreadFirst, child: Text('${_sortMode == _SortMode.unreadFirst ? "✓ " : ""}未读优先')),
              ],
            ),
            if (!_isCategoryView)
              PopupMenuButton<Platform?>(
                icon: const Icon(Icons.filter_list),
                tooltip: '平台筛选',
                onSelected: (p) {
                  ref.read(selectedTagIdProvider.notifier).set(null);
                  ref.read(platformFilterProvider.notifier).set(p);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: null, child: Text('${ref.read(platformFilterProvider) == null ? "✓ " : ""}全部平台')),
                  ...Platform.values.map((p) => PopupMenuItem(value: p, child: Text('${ref.read(platformFilterProvider) == p ? "✓ " : ""}${p.displayName}'))),
                ],
              ),
          ],
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '搜索标题、描述或链接...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); })
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                filled: true, fillColor: Colors.grey[100],
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          if (selectedTagName != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(children: [
                Chip(
                  label: Text('标签: $selectedTagName', style: const TextStyle(fontSize: 12)),
                  deleteIcon: const Icon(Icons.close, size: 16),
                  onDeleted: () => ref.read(selectedTagIdProvider.notifier).set(null),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: const Color(0x1A2196F3),
                ),
              ]),
            ),
          Expanded(
            child: bookmarksAsync.when(
              data: (bookmarks) {
                final filtered = _sortAndFilter(bookmarks);
                if (filtered.isEmpty) return _buildEmptyState();

                if (_isCategoryView) {
                  final groups = _groupByPlatform(filtered);
                  if (groups.isEmpty) return _buildEmptyState();

                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: groups.length,
                    itemBuilder: (_, gi) {
                      final entry = groups[gi];
                      final platform = entry.key;
                      final items = entry.value;
                      final isExpanded = _expandedPlatforms.contains(platform);
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _buildSectionHeader(platform, items.length),
                        if (isExpanded)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: items.map((bm) => _buildBookmarkItem(bm, tagNames)).toList(),
                          ),
                      ]);
                    },
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _buildBookmarkItem(filtered[i], tagNames),
                );
              },
              loading: () => const BookmarkListSkeleton(itemCount: 4),
              error: (e, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('加载失败', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                    const SizedBox(height: 4),
                    Text('$e', style: TextStyle(fontSize: 13, color: Colors.grey[400]), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('重试'),
                      onPressed: () => ref.invalidate(bookmarksProvider),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _isSelectionMode && _selectedIds.isNotEmpty
          ? BottomAppBar(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  TextButton.icon(icon: const Icon(Icons.select_all), label: const Text('全选'),
                    onPressed: () { final all = ref.read(bookmarksProvider).asData?.value ?? []; _selectAll(all); }),
                  IconButton(icon: const Icon(Icons.visibility), tooltip: '标记已读', onPressed: _batchMarkRead),
                  IconButton(icon: const Icon(Icons.favorite_border), tooltip: '切换收藏', onPressed: _batchToggleFavorite),
                  IconButton(icon: const Icon(Icons.label), tooltip: '添加标签', onPressed: _batchAddTag),
                  IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), tooltip: '删除', onPressed: _batchDelete),
                ]),
              ),
            )
          : null,
    );
  }
}
