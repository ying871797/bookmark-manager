import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/database.dart';
import '../models/bookmark.dart';
import '../models/platform.dart';
import '../models/tag.dart';

class BookmarkDetailScreen extends ConsumerStatefulWidget {
  final Bookmark bookmark;

  const BookmarkDetailScreen({super.key, required this.bookmark});

  @override
  ConsumerState<BookmarkDetailScreen> createState() => _BookmarkDetailScreenState();
}

class _BookmarkDetailScreenState extends ConsumerState<BookmarkDetailScreen> {
  late Bookmark _bookmark;
  List<Tag> _tags = [];

  @override
  void initState() {
    super.initState();
    _bookmark = widget.bookmark;
    _loadTags();
  }

  Future<void> _loadTags() async {
    final tags = await DatabaseService.instance.getAllTags();
    if (mounted) {
      setState(() {
        _tags = tags;
      });
    }
  }

  Color _getPlatformColor(Platform platform) {
    switch (platform) {
      case Platform.zhihu:
        return const Color(0xFF0084FF);
      case Platform.bilibili:
        return const Color(0xFFFB7299);
      case Platform.browser:
        return const Color(0xFFFF9800);
      default:
        return Colors.grey;
    }
  }

  IconData _getPlatformIcon(Platform platform) {
    switch (platform) {
      case Platform.zhihu:
        return Icons.question_answer;
      case Platform.bilibili:
        return Icons.play_circle_fill;
      case Platform.browser:
        return Icons.language;
      default:
        return Icons.bookmark;
    }
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.parse(_bookmark.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('无法打开链接')),
        );
      }
    }
  }

  Future<void> _toggleFavorite() async {
    await DatabaseService.instance.toggleFavorite(_bookmark.id);
    final updated = await DatabaseService.instance.getBookmark(_bookmark.id);
    if (updated != null && mounted) {
      setState(() => _bookmark = updated);
    }
  }

  Future<void> _toggleRead() async {
    if (_bookmark.isRead) {
      final db = await DatabaseService.instance.database;
      await db.update(
        'bookmarks',
        {'is_read': 0, 'last_read_at': null},
        where: 'id = ?',
        whereArgs: [_bookmark.id],
      );
    } else {
      await DatabaseService.instance.markAsRead(_bookmark.id);
    }
    final updated = await DatabaseService.instance.getBookmark(_bookmark.id);
    if (updated != null && mounted) {
      setState(() => _bookmark = updated);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除「${_bookmark.title}」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseService.instance.deleteBookmark(_bookmark.id);
      if (mounted) Navigator.pop(context, true);
    }
  }

  Future<void> _showTagEditor() async {
    final selectedIds = List<String>.from(_bookmark.tagIds);
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => _TagPickerDialog(
        allTags: _tags,
        selectedIds: selectedIds,
      ),
    );

    if (result != null) {
      final db = await DatabaseService.instance.database;
      await db.update(
        'bookmarks',
        {'tag_ids': result.join(',')},
        where: 'id = ?',
        whereArgs: [_bookmark.id],
      );
      final updated = await DatabaseService.instance.getBookmark(_bookmark.id);
      if (updated != null && mounted) {
        setState(() => _bookmark = updated);
      }
    }
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}/${dt.month}/${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final platformColor = _getPlatformColor(_bookmark.platform);
    final tagMap = {for (final t in _tags) t.id: t};

    return Scaffold(
      appBar: AppBar(
        title: const Text('书签详情'),
        actions: [
          IconButton(
            icon: Icon(
              _bookmark.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _bookmark.isFavorite ? Colors.red : null,
            ),
            tooltip: _bookmark.isFavorite ? '取消收藏' : '收藏',
            onPressed: _toggleFavorite,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: '删除',
            onPressed: _delete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: platformColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_getPlatformIcon(_bookmark.platform), size: 16, color: platformColor),
                  const SizedBox(width: 6),
                  Text(
                    _bookmark.platform.displayName,
                    style: TextStyle(color: platformColor, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _bookmark.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            if (_bookmark.description != null && _bookmark.description!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _bookmark.description!,
                style: TextStyle(fontSize: 16, color: Colors.grey[700], height: 1.5),
              ),
            ],
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('链接', style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: _openInBrowser,
                      child: Text(
                        _bookmark.url,
                        style: const TextStyle(color: Colors.blue, fontSize: 14),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('标签', style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 8),
                    if (_bookmark.tagIds.isEmpty)
                      Text('暂无标签', style: TextStyle(color: Colors.grey[400]))
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: _bookmark.tagIds.map((id) {
                          final tag = tagMap[id];
                          final color = tag != null
                              ? Color(int.parse(tag.color.replaceFirst('#', '0xFF')))
                              : Colors.blue;
                          return Chip(
                            label: Text(tag?.name ?? id, style: const TextStyle(fontSize: 12)),
                            backgroundColor: color.withOpacity(0.1),
                            side: BorderSide.none,
                            visualDensity: VisualDensity.compact,
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('编辑标签'),
                        onPressed: _showTagEditor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('信息', style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 8),
                    _infoRow('创建时间', _formatDateTime(_bookmark.createdAt)),
                    if (_bookmark.lastReadAt != null)
                      _infoRow('最后阅读', _formatDateTime(_bookmark.lastReadAt!)),
                    _infoRow('状态', _bookmark.isRead ? '已读' : '未读'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: Icon(_bookmark.isRead ? Icons.visibility_off : Icons.visibility),
                    label: Text(_bookmark.isRead ? '标记未读' : '标记已读'),
                    onPressed: _toggleRead,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('在浏览器打开'),
                    onPressed: _openInBrowser,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _TagPickerDialog extends StatefulWidget {
  final List<Tag> allTags;
  final List<String> selectedIds;

  const _TagPickerDialog({required this.allTags, required this.selectedIds});

  @override
  State<_TagPickerDialog> createState() => _TagPickerDialogState();
}

class _TagPickerDialogState extends State<_TagPickerDialog> {
  late List<String> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = List.from(widget.selectedIds);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('编辑标签'),
      content: SizedBox(
        width: double.maxFinite,
        child: widget.allTags.isEmpty
            ? const Text('暂无可用标签，请先在标签页创建')
            : ListView(
                shrinkWrap: true,
                children: widget.allTags.map((tag) {
                  final isSelected = _selectedIds.contains(tag.id);
                  final color = Color(int.parse(tag.color.replaceFirst('#', '0xFF')));
                  return CheckboxListTile(
                    value: isSelected,
                    title: Text(tag.name),
                    secondary: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedIds.add(tag.id);
                        } else {
                          _selectedIds.remove(tag.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _selectedIds),
          child: const Text('保存'),
        ),
      ],
    );
  }
}
