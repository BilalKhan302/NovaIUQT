import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';

class ConversationSkeleton extends StatelessWidget {
  const ConversationSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: Theme.of(context).colorScheme.surface,
      child: ListView.builder(
        itemCount: 6,
        itemBuilder: (_, _) => ListTile(
          leading: CircleAvatar(radius: 26.r),
          title: const SizedBox(
            height: 14,
            child: ColoredBox(color: Colors.white),
          ),
          subtitle: const SizedBox(
            height: 12,
            child: ColoredBox(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
