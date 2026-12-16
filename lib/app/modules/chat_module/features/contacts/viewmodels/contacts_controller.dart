import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../shared/models/ws_events.dart';
import '../../../shared/services/chat_socket_service.dart';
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

class ProfilePatch {
  const ProfilePatch({this.displayName, this.username, this.profileImage});

  final String? displayName;
  final String? username;
  final String? profileImage;
}

class ProfilePatches extends Notifier<Map<String, ProfilePatch>> {
  @override
  Map<String, ProfilePatch> build() => const {};

  void apply(
    String userId, {
    String? displayName,
    String? username,
    String? profileImage,
  }) {
    if (userId.isEmpty) return;
    state = {
      ...state,
      userId: ProfilePatch(
        displayName: displayName,
        username: username,
        profileImage: profileImage,
      ),
    };
  }
}

final profilePatchesProvider =
    NotifierProvider<ProfilePatches, Map<String, ProfilePatch>>(
      ProfilePatches.new,
    );

class ContactsController extends AsyncNotifier<ContactsState> {
  var _pending = 0;
  var _stamp = 0;
  DateTime? _requestsAt;

  @override
  Future<ContactsState> build() {
    final socket = ref.read(chatSocketControllerProvider);
    final resumed = socket.resumed.listen((_) {
      unawaited(refreshRequests());
    });
    final live = socket.events.listen((event) {
      if (event is ContactNicknameUpdatedEvent) {
        applyNickname(event.userId, event.nickname);
        return;
      }
      if (event is FriendLiveEvent ||
          (event is UnknownWsEvent && event.type.startsWith('friend'))) {
        unawaited(refreshRequests(force: true));
      }
    });
    ref.onDispose(() {
      resumed.cancel();
      live.cancel();
    });
    return _load();
  }

  void rememberSent(SentFriendRequest item) {
    final current = state.value;
    if (current == null || item.id.isEmpty) return;
    if (current.sent.any((entry) => entry.id == item.id)) return;
    state = AsyncData(
      current.copyWith(sent: [item, ...current.sent], clearFailure: true),
    );
  }

  void applyProfile(
    String userId, {
    String? displayName,
    String? username,
    String? profileImage,
  }) {
    final current = state.value;
    if (current == null || userId.isEmpty) return;
    final image = profileImage?.trim();
    state = AsyncData(
      current.copyWith(
        friends: [
          for (final friend in current.friends)
            if (friend.id == userId)
              friend.copyWith(
                displayName: displayName,
                username: username,
                profileImage: image,
                clearImage: image != null && image.isEmpty,
              )
            else
              friend,
        ],
      ),
    );
  }

  /// Private alias. Only this account sees it. Empty clears it.
  void applyNickname(String userId, String? nickname) {
    final current = state.value;
    if (current == null || userId.isEmpty) return;
    final raw = nickname?.trim() ?? '';
    final cleared = raw.isEmpty;
    state = AsyncData(
      current.copyWith(
        friends: [
          for (final friend in current.friends)
            if (friend.id == userId)
              friend.copyWith(nickname: cleared ? null : raw, clearNickname: cleared)
            else
              friend,
        ],
      ),
    );
  }

  Future<void> refreshRequests({bool force = false}) async {
    if (_pending > 0) return;
    final now = DateTime.now();
    final last = _requestsAt;
    if (!force &&
        last != null &&
        now.difference(last) < const Duration(seconds: 30)) {
      return;
    }
    _requestsAt = now;
    final stamp = _stamp;
    final current = state.value;
    if (current == null) {
      if (force) unawaited(refresh());
      return;
    }
    try {
      final repository = ref.read(friendRepositoryProvider);
      final received = await repository.received();
      final sent = await repository.sent();
      final latest = state.value;
      if (!ref.mounted || latest == null || _pending > 0 || stamp != _stamp) {
        return;
      }
      if (_sameIds(latest.received.map((item) => item.id), received.items.map((item) => item.id)) &&
          _sameIds(latest.sent.map((item) => item.id), sent.items.map((item) => item.id))) {
        return;
      }
      state = AsyncData(
        latest.copyWith(
          received: received.items,
          sent: sent.items,
          clearFailure: true,
        ),
      );
    } catch (_) {}
  }

  Future<ContactsState> _load({
    int offset = 0,
    List<FriendSummary>? existing,
  }) async {
    final repository = ref.read(friendRepositoryProvider);
    final friends = await repository.list(limit: 200, offset: offset);
    final received = await repository.received();
    final sent = await repository.sent();
    FriendRelationCache.rememberFriends(friends.items.map((item) => item.id));
    FriendRelationCache.rememberSent(sent.items.map((item) => item.receiverId));
    FriendRelationCache.rememberReceived([
      for (final item in received.items) (userId: item.senderId, requestId: item.id),
    ]);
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

  Future<AppFailure?> accept(String requestId) {
    final kept = state.value?.received
            .where((item) => item.id == requestId)
            .toList() ??
        const <ReceivedFriendRequest>[];
    return _optimistic(
      apply: (value) => value.copyWith(
        received: [
          for (final item in value.received)
            if (item.id != requestId) item,
        ],
      ),
      action: () => ref.read(friendRepositoryProvider).accept(requestId),
      restore: (value) => value.copyWith(received: [...value.received, ...kept]),
      after: _reloadFriends,
    );
  }

  Future<AppFailure?> reject(String requestId) {
    final kept = state.value?.received
            .where((item) => item.id == requestId)
            .toList() ??
        const <ReceivedFriendRequest>[];
    return _optimistic(
      apply: (value) => value.copyWith(
        received: [
          for (final item in value.received)
            if (item.id != requestId) item,
        ],
      ),
      action: () => ref.read(friendRepositoryProvider).reject(requestId),
      restore: (value) => value.copyWith(received: [...value.received, ...kept]),
    );
  }

  Future<AppFailure?> cancel(String requestId) {
    final kept =
        state.value?.sent.where((item) => item.id == requestId).toList() ??
        const <SentFriendRequest>[];
    return _optimistic(
      apply: (value) => value.copyWith(
        sent: [
          for (final item in value.sent)
            if (item.id != requestId) item,
        ],
      ),
      action: () => ref.read(friendRepositoryProvider).cancel(requestId),
      restore: (value) => value.copyWith(sent: [...value.sent, ...kept]),
    );
  }

  Future<AppFailure?> remove(String userId) {
    final current = state.value;
    final kept =
        current?.friends.where((item) => item.id == userId).toList() ??
        const <FriendSummary>[];
    final total = current?.friendTotal ?? kept.length;
    return _optimistic(
      apply: (value) => value.copyWith(
        friends: [
          for (final item in value.friends)
            if (item.id != userId) item,
        ],
        friendTotal: value.friendTotal > 0 ? value.friendTotal - 1 : 0,
      ),
      action: () => ref.read(friendRepositoryProvider).remove(userId),
      restore: (value) =>
          value.copyWith(friends: [...kept, ...value.friends], friendTotal: total),
    );
  }

  Future<void> _reloadFriends() async {
    final current = state.value;
    if (current == null) return;
    try {
      final friends = await ref.read(friendRepositoryProvider).list(limit: 200);
      final latest = state.value;
      if (!ref.mounted || latest == null) return;
      state = AsyncData(
        latest.copyWith(friends: friends.items, friendTotal: friends.total),
      );
    } catch (_) {}
  }

  bool _sameIds(Iterable<String> current, Iterable<String> next) {
    final left = current.toList();
    final right = next.toList();
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (left[i] != right[i]) return false;
    }
    return true;
  }

  Future<AppFailure?> _optimistic({
    required ContactsState Function(ContactsState value) apply,
    required Future<Object> Function() action,
    required ContactsState Function(ContactsState value) restore,
    Future<void> Function()? after,
  }) async {
    final current = state.value;
    if (current == null) {
      try {
        await action();
        if (after != null) unawaited(after());
        return null;
      } on AppFailure catch (failure) {
        return failure;
      }
    }
    _stamp++;
    _pending++;
    state = AsyncData(apply(current).copyWith(clearFailure: true));
    try {
      await action();
      if (after != null) unawaited(after());
      return null;
    } on AppFailure catch (failure) {
      final latest = state.value;
      if (latest != null && ref.mounted) {
        state = AsyncData(restore(latest).copyWith(failure: failure));
      }
      return failure;
    } finally {
      _pending--;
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
      FriendRelationCache.save(status);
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
      FriendRelationCache.save(status);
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
    final previous = state.status;
    state = state.copyWith(
      busy: false,
      clearFailure: true,
      status: FriendshipStatus(userId: user.id, status: 'request_sent'),
    );
    try {
      final request = await ref.read(friendRepositoryProvider).send(user.id);
      ref.read(contactsProvider.notifier).rememberSent(
        SentFriendRequest(
          id: request.id,
          receiverId: request.receiverId.isEmpty ? user.id : request.receiverId,
          username: user.username,
          displayName: user.displayName,
          profileImage: user.profileImage,
          createdAt: request.createdAt ?? DateTime.now(),
        ),
      );
      unawaited(ref.read(contactsProvider.notifier).refreshRequests(force: true));
      return null;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return failure;
      state = state.copyWith(status: previous, failure: failure);
      return failure;
    }
  }

  Future<AppFailure?> acceptIncoming() async {
    final user = state.user;
    final requestId = state.failure?.requestId ?? state.status?.requestId;
    if (user == null || requestId == null) return null;
    final previous = state.status;
    state = state.copyWith(
      busy: false,
      clearFailure: true,
      status: FriendshipStatus(userId: user.id, status: 'friends'),
    );
    try {
      await ref.read(friendRepositoryProvider).accept(requestId);
      unawaited(ref.read(contactsProvider.notifier).refreshRequests());
      unawaited(ref.read(contactsProvider.notifier)._reloadFriends());
      return null;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return failure;
      state = state.copyWith(status: previous, failure: failure);
      return failure;
    }
  }
}
