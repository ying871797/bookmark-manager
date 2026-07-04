import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../services/database.dart';
import '../models/tag.dart';
import '../widgets/tag_chip.dart';
import '../widgets/skeletons.dart';
import '../main.dart';

final tagsProvider = FutureProvider<List<Tag>>((ref) async {
  return DatabaseService.instance.getAllTags();
});

final bookmarksByTagProvider = FutureProvider<Map<String, int>>((ref) async {
  final bookmarks = await DatabaseService.instance.getAllBookmarks();
  final count = <String, int>{};
  for (final b in bookmarks) {
    for (final tagId in b.tagIds) {
      count[tagId] = (count[tagId] ?? 0) + 1;
    }
  }
  return count;
});

class TagsScreen extends ConsumerStatefulWidget {
  const TagsScreen({super.key});

  @override
  ConsumerState<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends ConsumerState<TagsScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedColor = '#2196F3';

  final _colors = [
    '#F44336', '#E91E63', '#9C27B0', '#673AB7',
    '#3F51B5', '#2196F3', '#03A9F4', '#00BCD4',
    '#009688', '#4CAF50', '#8BC34A', '#CDDC39',
    '#FFEB3B', '#FFC107', '#FF9800', '#FF5722',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _showAddTagDialog() {
    _nameController.clear();
    _descriptionController.clear();
    _selectedColor = '#2196F3';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('添加标签'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: '标签名称',
                hintText: '例如：技术、设计、学习',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: '描述（可选）',
                hintText: '标签的简短描述',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('选择颜色'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _colors.map((color) {
                final parsedColor = Color(int.parse(color.replaceFirst('#', '0xFF')));
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColor = color;
                    });
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: parsedColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _selectedColor == color
                            ? Colors.black
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: _selectedColor == color
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              if (_nameController.text.isNotEmpty) {
                final tag = Tag(
                  id: const Uuid().v4(),
                  name: _nameController.text,
                  color: _selectedColor,
                  description: _descriptionController.text.isNotEmpty
                      ? _descriptionController.text
                      : null,
                );
                await DatabaseService.instance.insertTag(tag);
                ref.invalidate(tagsProvider);
                ref.invalidate(bookmarksByTagProvider);
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );
  }

  void _onTagTap(Tag tag) {
    ref.read(selectedTagIdProvider.notifier).set(tag.id);
    ref.read(currentTabIndexProvider.notifier).set(1);
  }

  @override
  Widget build(BuildContext context) {
    final tagsAsync = ref.watch(tagsProvider);
    final countsAsync = ref.watch(bookmarksByTagProvider);
    final counts = countsAsync.asData?.value ?? {};

    return Scaffold(
      appBar: AppBar(
        title: const Text('标签管理'),
      ),
      body: tagsAsync.when(
        data: (tags) {
          if (tags.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.label_outline, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    '暂无标签',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '点击右下角按钮添加标签',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _showAddTagDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('添加标签'),
                  ),
                ],
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tags.map((tag) {
                final count = counts[tag.id] ?? 0;
                return TagChip(
                  tag: tag,
                  count: count,
                  onTap: () => _onTagTap(tag),
                  onDelete: () async {
                    await DatabaseService.instance.deleteTag(tag.id);
                    ref.invalidate(tagsProvider);
                    ref.invalidate(bookmarksByTagProvider);
                  },
                );
              }).toList(),
            ),
          );
        },
        loading: () => const TagListSkeleton(),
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
                onPressed: () { ref.invalidate(tagsProvider); ref.invalidate(bookmarksByTagProvider); },
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTagDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
