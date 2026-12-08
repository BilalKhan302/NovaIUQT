import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_failure.dart';
import '../apis/contact_repositories.dart';
import '../models/friend_models.dart';
import '../models/public_user.dart';

class ContactsState {
  const ContactsState({
    required this.friends,
    required this.friendTotal,
    required this.received,
    required this.sent,
    this.loadingMore = false,
    this.failure,
  });

  final List<FriendSummary> friends;
  final int friendTotal;
  final List<ReceivedFriendRequest> received;
  final List<SentFriendRequest> sent;
  final bool loadingMore;
  final AppFailure? failure;

  bool get hasMore => friends.length < friendTotal;

  ContactsState copyWith({
    List<FriendSummary>? friends,
    int? friendTotal,
    List<ReceivedFriendRequest>? received,
    List<SentFriendRequest>? sent,
    bool? loadingMore,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return ContactsState(
      friends: friends ?? this.friends,
      friendTotal: friendTotal ?? this.friendTotal,
      received: received ?? this.received,
      sent: sent ?? this.sent,
      loadingMore: loadingMore ?? this.loadingMore,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

final contactsProvider =
    AsyncNotifierProvider.autoDispose<ContactsController, ContactsState>(
      ContactsController.new,
    );

class ContactsController extends AsyncNotifier<ContactsState> {
  @override
  Future<ContactsState> build() => _load();

  Future<ContactsState> _load({
    int offset = 0,
    List<FriendSummary>? existing,
  }) async {
    final repository = ref.read(friendRepositoryProvider);
    final friends = await repository.list(offset: offset);
    final received = await repository.received();
    final sent = await repository.sent();
    return ContactsState(
      friends: [...?existing, ...friends.items],
      friendTotal: friends.total,
      received: received.items,
      sent: sent.items,
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_load);
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true, clearFailure: true));
    try {
      final loaded = await _load(
        offset: current.friends.length,
        existing: current.friends,
      );
      if (!ref.mounted) return;
      state = AsyncData(loaded);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(loadingMore: false, failure: failure));
    }
  }

  Future<AppFailure?> accept(String requestId) =>
      _mutate(() => ref.read(friendRepositoryProvider).accept(requestId));

  Future<AppFailure?> reject(String requestId) =>
      _mutate(() => ref.read(friendRepositoryProvider).reject(requestId));

  Future<AppFailure?> cancel(String requestId) =>
      _mutate(() => ref.read(friendRepositoryProvider).cancel(requestId));

  Future<AppFailure?> remove(String userId) =>
      _mutate(() => ref.read(friendRepositoryProvider).remove(userId));

  Future<AppFailure?> _mutate(Future<Object> Function() action) async {
    try {
      await action();
      if (!ref.mounted) return null;
      state = AsyncData(await _load());
      return null;
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null && ref.mounted) {
        state = AsyncData(current.copyWith(failure: failure));
      }
      return failure;
    }
  }
}

class UserSearchState {
  const UserSearchState({
    this.searching = false,
    this.user,
    this.status,
    this.failure,
    this.busy = false,
  });

  final bool searching;
  final PublicUser? user;
  final FriendshipStatus? status;
  final AppFailure? failure;
  final bool busy;

  UserSearchState copyWith({
    bool? searching,
    PublicUser? user,
    FriendshipStatus? status,
    AppFailure? failure,
    bool? busy,
    bool clearUser = false,
    bool clearFailure = false,
  }) {
    return UserSearchState(
      searching: searching ?? this.searching,
      user: clearUser ? null : (user ?? this.user),
      status: status ?? this.status,
      failure: clearFailure ? null : (failure ?? this.failure),
      busy: busy ?? this.busy,
    );
  }
}

final userSearchProvider =
    NotifierProvider.autoDispose<UserSearchController, UserSearchState>(
      UserSearchController.new,
    );

class UserSearchController extends Notifier<UserSearchState> {
  @override
  UserSearchState build() => const UserSearchState();

  Future<void> searchUsername(String username) async {
    state = const UserSearchState(searching: true);
    try {
      final user = await ref
          .read(userRepositoryProvider)
          .searchByUsername(username.trim().toLowerCase());
      final status = await ref.read(friendRepositoryProvider).status(user.id);
      if (!ref.mounted) return;
      state = UserSearchState(user: user, status: status);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = UserSearchState(failure: failure);
    }
  }

  Future<void> searchPhone({
    required String countryCode,
    required String phoneNumber,
  }) async {
    state = const UserSearchState(searching: true);
    try {
      final user = await ref
          .read(userRepositoryProvider)
          .searchByPhone(
            countryCode: countryCode.trim(),
            phoneNumber: phoneNumber.trim(),
          );
      final status = await ref.read(friendRepositoryProvider).status(user.id);
      if (!ref.mounted) return;
      state = UserSearchState(user: user, status: status);
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = UserSearchState(failure: failure);
    }
  }

  Future<AppFailure?> sendRequest() async {
    final user = state.user;
    if (user == null) return null;
    return _after(() => ref.read(friendRepositoryProvider).send(user.id));
  }

  Future<AppFailure?> acceptIncoming() async {
    final requestId = state.failure?.requestId ?? state.status?.requestId;
    if (requestId == null) return null;
    return _after(() => ref.read(friendRepositoryProvider).accept(requestId));
  }

  Future<AppFailure?> _after(Future<Object> Function() action) async {
    state = state.copyWith(busy: true, clearFailure: true);
    try {
      await action();
      final user = state.user;
      if (user == null || !ref.mounted) return null;
      final status = await ref.read(friendRepositoryProvider).status(user.id);
      ref.invalidate(contactsProvider);
      if (!ref.mounted) return null;
      state = state.copyWith(busy: false, status: status);
      return null;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return failure;
      state = state.copyWith(busy: false, failure: failure);
      return failure;
    }
  }
}
