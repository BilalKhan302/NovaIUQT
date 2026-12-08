import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apis/call_repository.dart';
import '../models/call_log.dart';
import '../models/call_models.dart';
import 'call_controller.dart';

class CallHistoryState {
  const CallHistoryState({
    required this.items,
    required this.total,
    required this.offset,
    this.loadingMore = false,
  });

  final List<CallRecord> items;
  final int total;
  final int offset;
  final bool loadingMore;

  bool get hasMore => items.length < total;

  CallHistoryState copyWith({
    List<CallRecord>? items,
    int? total,
    int? offset,
    bool? loadingMore,
  }) {
    return CallHistoryState(
      items: items ?? this.items,
      total: total ?? this.total,
      offset: offset ?? this.offset,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

final callHistoryProvider =
    AsyncNotifierProvider<CallHistoryController, CallHistoryState>(
      CallHistoryController.new,
    );

class CallHistoryController extends AsyncNotifier<CallHistoryState> {
  static const _pageSize = 20;

  @override
  Future<CallHistoryState> build() async {
    ref.listen(callControllerProvider, (previous, next) {
      if (previous?.phase == next.phase) return;
      final wasLive =
          previous != null &&
          previous.phase != CallPhase.idle &&
          previous.phase != CallPhase.ended;
      final finished = next.phase == CallPhase.idle || next.phase == CallPhase.ended;
      if ((wasLive && finished) || next.phase == CallPhase.ended) {
        Future<void>(() => refresh());
      }
    });
    final page = await ref.read(callRepositoryProvider).history(limit: _pageSize);
    unawaited(publishPastCalls(ref, page.items));
    return CallHistoryState(
      items: page.items,
      total: page.total,
      offset: page.offset,
    );
  }

  Future<void> refresh() async {
    try {
      final page = await ref
          .read(callRepositoryProvider)
          .history(limit: _pageSize);
      state = AsyncData(
        CallHistoryState(
          items: page.items,
          total: page.total,
          offset: page.offset,
        ),
      );
      unawaited(publishPastCalls(ref, page.items));
    } catch (error, stack) {
      if (!state.hasValue) state = AsyncError(error, stack);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final page = await ref
          .read(callRepositoryProvider)
          .history(limit: _pageSize, offset: current.items.length);
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...page.items],
          total: page.total,
          offset: page.offset,
          loadingMore: false,
        ),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(loadingMore: false));
    }
  }
}
