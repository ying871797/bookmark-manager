import 'package:flutter/material.dart';
import '../models/tag.dart';

class TagChip extends StatelessWidget {
  final Tag tag;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final int count;

  const TagChip({
    super.key,
    required this.tag,
    this.onTap,
    this.onDelete,
    this.count = 0,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(int.parse(tag.color.replaceFirst('#', '0xFF')));
    final bg = color.withValues(alpha: 0.1);
    final border = color.withValues(alpha: 0.3);

    return InputChip(
      avatar: Container(
        width: 10, height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      label: Text(count > 0 ? '${tag.name} ($count)' : tag.name, style: TextStyle(color: color)),
      onPressed: onTap,
      onDeleted: onDelete,
      deleteIconColor: color,
      backgroundColor: bg,
      side: BorderSide(color: border),
      visualDensity: VisualDensity.comfortable,
    );
  }
}
