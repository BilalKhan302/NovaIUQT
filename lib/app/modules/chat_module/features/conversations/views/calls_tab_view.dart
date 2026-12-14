import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/errors/failure_message.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/widgets/app_widgets.dart';
import '../../../../../core/widgets/brand_refresh_indicator.dart';
import '../../../../chat_module/features/auth/session/viewmodels/session_controller.dart';
import '../../calling/viewmodels/call_history_controller.dart';
import '../widgets/call_history_tile.dart';
import '../widgets/conversation_skeleton.dart';

class CallsTabView extends ConsumerWidget {
  const CallsTabView({required this.query, super.key});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final history = ref.watch(callHistoryProvider);
    final me = ref.watch(sessionProvider).value?.profile?.id;
    return history.when(
      loading: () => const ConversationSkeleton(),
      error: (error, _) => ErrorBlock(
        message: error is AppFailure
            ? failureMessage(l10n, error)
            : l10n.errorsUnknown,
        retryLabel: l10n.commonRetry,
        onRetry: () => ref.read(callHistoryProvider.notifier).refresh(),
      ),
      data: (state) {
        final items = [
          for (final call in state.items)
            if (callHistoryMatches(call, me, query)) call,
        ];
        if (items.isEmpty) {
          return FeatureNotice(
            icon: Icons.call_outlined,
            title: l10n.callHistoryEmpty,
            body: l10n.chatEmptyBody,
          );
        }
        return BrandRefreshIndicator(
          onRefresh: () => ref.read(callHistoryProvider.notifier).refresh(),
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              final metrics = notification.metrics;
              if (metrics.axis == Axis.vertical &&
                  state.hasMore &&
                  !state.loadingMore &&
                  metrics.maxScrollExtent > 0 &&
                  metrics.pixels >= metrics.maxScrollExtent - 280) {
                ref.read(callHistoryProvider.notifier).loadMore();
              }
              return false;
            },
            child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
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
                      : () => ref.read(callHistoryProvider.notifier).loadMore(),
                  child: Text(
                    state.loadingMore
                        ? l10n.commonLoading
                        : l10n.commonLoadMore,
                  ),
                );
              }
              return CallHistoryTile(call: items[index], me: me);
            },
            ),
          ),
        );
      },
    );
  }
}
