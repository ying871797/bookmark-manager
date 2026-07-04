import 'package:flutter/material.dart';
import '../models/bookmark.dart';
import '../models/platform.dart';

const Color _zhihuColor = Color(0xFF0084FF);
const Color _bilibiliColor = Color(0xFFFB7299);
const Color _browserColor = Color(0xFFFF9800);
const Color _zhihuBg = Color(0x1A0084FF);
const Color _bilibiliBg = Color(0x1AFB7299);
const Color _browserBg = Color(0x1AFF9800);
const Color _otherBg = Color(0x1A9E9E9E);
const Color _selectedZhihu = Color(0x140084FF);
const Color _selectedBilibili = Color(0x14FB7299);
const Color _selectedBrowser = Color(0x14FF9800);
const Color _selectedOther = Color(0x149E9E9E);

class BookmarkCard extends StatelessWidget {
  final Bookmark bookmark;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onMarkAsRead;
  final bool isSelected;
  final bool showCheckbox;
  final Map<String, String> tagNames;

  const BookmarkCard({
    super.key,
    required this.bookmark,
    this.onTap,
    this.onLongPress,
    this.onFavoriteToggle,
    this.onMarkAsRead,
    this.isSelected = false,
    this.showCheckbox = false,
    this.tagNames = const {},
  });

  static Color _color(Platform p) {
    switch (p) { case Platform.zhihu: return _zhihuColor; case Platform.bilibili: return _bilibiliColor; case Platform.browser: return _browserColor; default: return Colors.grey; }
  }

  static Color _bg(Platform p) {
    switch (p) { case Platform.zhihu: return _zhihuBg; case Platform.bilibili: return _bilibiliBg; case Platform.browser: return _browserBg; default: return _otherBg; }
  }

  static Color _selected(Platform p) {
    switch (p) { case Platform.zhihu: return _selectedZhihu; case Platform.bilibili: return _selectedBilibili; case Platform.browser: return _selectedBrowser; default: return _selectedOther; }
  }

  static IconData _icon(Platform p) {
    switch (p) { case Platform.zhihu: return Icons.question_answer; case Platform.bilibili: return Icons.play_circle_fill; case Platform.browser: return Icons.language; default: return Icons.bookmark; }
  }

  @override
  Widget build(BuildContext context) {
    final platform = bookmark.platform;
    final color = _color(platform);
    final bg = _bg(platform);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isSelected ? _selected(platform) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected ? BorderSide(color: color, width: 1.5) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showCheckbox) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 12),
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => onTap?.call(),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_icon(platform), size: 14, color: color),
                              const SizedBox(width: 4),
                              Text(platform.displayName,
                                style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (!showCheckbox) ...[
                          if (!bookmark.isRead)
                            Container(
                              width: 8, height: 8,
                              decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                            ),
                          IconButton(
                            icon: Icon(bookmark.isFavorite ? Icons.favorite : Icons.favorite_border,
                              color: bookmark.isFavorite ? Colors.red : Colors.grey, size: 20),
                            onPressed: onFavoriteToggle,
                            padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(bookmark.title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (bookmark.description != null && bookmark.description!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(bookmark.description!,
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: Colors.grey[400]),
                        const SizedBox(width: 4),
                        Text(_formatDate(bookmark.createdAt),
                          style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                        const Spacer(),
                        if (bookmark.tagIds.isNotEmpty)
                          Expanded(
                            child: Wrap(
                              alignment: WrapAlignment.end, spacing: 4,
                              children: bookmark.tagIds.take(3).map((tagId) {
                                final tagName = tagNames[tagId] ?? tagId;
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
                                  child: Text(tagName.length > 6 ? '${tagName.substring(0, 6)}...' : tagName,
                                    style: const TextStyle(fontSize: 10, color: Colors.blue)),
                                );
                              }).toList(),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inDays > 7) return '${date.month}/${date.day}';
    if (difference.inDays > 0) return '${difference.inDays}天前';
    if (difference.inHours > 0) return '${difference.inHours}小时前';
    if (difference.inMinutes > 0) return '${difference.inMinutes}分钟前';
    return '刚刚';
  }
}
