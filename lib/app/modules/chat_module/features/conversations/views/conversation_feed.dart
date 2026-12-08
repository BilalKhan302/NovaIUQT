import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/errors/failure_message.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/widgets/app_widgets.dart';
import '../../../../../core/widgets/brand_refresh_indicator.dart';
import '../models/conversation_models.dart';
import '../viewmodels/conversation_list_controller.dart';
import '../widgets/conversation_skeleton.dart';
import '../widgets/conversation_tile.dart';

class ConversationFeed extends ConsumerWidget {
  const ConversationFeed({
    required this.query,
    required this.groupsOnly,
    super.key,
  });

  final String query;
  final bool groupsOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final conversations = ref.watch(conversationListProvider);
    return conversations.when(
      loading: () => const ConversationSkeleton(),
      error: (error, _) => ErrorBlock(
        message: error is AppFailure
            ? failureMessage(l10n, error)
            : l10n.errorsUnknown,
        retryLabel: l10n.commonRetry,
        onRetry: () => ref.read(conversationListProvider.notifier).refresh(),
      ),
      data: (state) {
        final items = [
          for (final item in state.items)
            if (!groupsOnly || item.isGroup)
              if (_matches(item, query)) item,
        ];
        if (items.isEmpty) {
          return FeatureNotice(
            icon: Icons.forum_outlined,
            title: groupsOnly ? l10n.chatGroupsEmpty : l10n.chatEmptyTitle,
            body: l10n.chatEmptyBody,
          );
        }
        return BrandRefreshIndicator(
          onRefresh: () =>
              ref.read(conversationListProvider.notifier).refresh(),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              4.w,
              8.h,
              4.w,
              MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: items.length + 1,
            separatorBuilder: (_, _) => Divider(
              height: 1,
              indent: 86.w,
              color: const Color(0xFFF0F1F5),
            ),
            itemBuilder: (context, index) {
              if (index == items.length) {
                if (!state.hasMore) return SizedBox(height: 12.h);
                return TextButton(
                  onPressed: state.loadingMore
                      ? null
                      : () => ref
                            .read(conversationListProvider.notifier)
                            .loadMore(),
                  child: Text(
                    state.loadingMore
                        ? l10n.commonLoading
                        : l10n.commonLoadMore,
                  ),
                );
              }
              return ConversationTile(item: items[index]);
            },
          ),
        );
      },
    );
  }

  bool _matches(ConversationSummary item, String query) {
    if (query.isEmpty) return true;
    return item.title.toLowerCase().contains(query) ||
        (item.lastMessage?.content ?? '').toLowerCase().contains(query);
  }
}
