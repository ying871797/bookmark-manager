import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class SkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 4,
  });

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    final highlight = Theme.of(context).colorScheme.outlineVariant;
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: highlight,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class BookmarkCardSkeleton extends StatelessWidget {
  const BookmarkCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SkeletonBox(width: 80, height: 24, borderRadius: 4),
                const Spacer(),
                SkeletonBox(width: 20, height: 20, borderRadius: 10),
              ],
            ),
            const SizedBox(height: 12),
            const SkeletonBox(height: 20),
            const SizedBox(height: 8),
            const SkeletonBox(height: 16, width: 200),
            const SizedBox(height: 12),
            Row(
              children: [
                const SkeletonBox(width: 60, height: 14),
                const Spacer(),
                SkeletonBox(width: 40, height: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BookmarkListSkeleton extends StatelessWidget {
  final int itemCount;

  const BookmarkListSkeleton({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: itemCount,
      itemBuilder: (_, __) => const BookmarkCardSkeleton(),
    );
  }
}

class TagListSkeleton extends StatelessWidget {
  const TagListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: List.generate(8, (_) => const SkeletonBox(width: 80, height: 32, borderRadius: 16)),
      ),
    );
  }
}

class DetailTagSkeleton extends StatelessWidget {
  const DetailTagSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 40, height: 14),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8, runSpacing: 4,
              children: List.generate(3, (_) => const SkeletonBox(width: 60, height: 28, borderRadius: 14)),
            ),
          ],
        ),
      ),
    );
  }
}
