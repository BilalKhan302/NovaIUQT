import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/network/network.dart';
import '../../../../../core/routing/app_router.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/storage/storage_providers.dart';
import '../../auth/session/apis/auth_repository.dart';
import '../../auth/session/viewmodels/session_controller.dart';
import '../../calling/viewmodels/call_controller.dart';
import '../../conversations/viewmodels/conversation_list_controller.dart';
import '../../../shared/services/chat_socket_service.dart';
import '../../conversations/widgets/chat_list_style.dart';
import '../apis/device_repository.dart';
import '../models/push_payload.dart';
import '../../../shared/services/chat_store.dart';
import '../../../shared/services/chat_sync.dart';
import '../../../shared/services/delivery_receipts.dart';
import '../../conversations/apis/chat_repository.dart';
import '../../messages/group/apis/group_repository.dart';
import '../../../shared/models/ws_events.dart';
import '../services/fcm_gateway.dart';

class PushNotice {
  const PushNotice(this.payload);

  final PushPayload payload;
}

class PushState {
  const PushState({this.notice});

  final PushNotice? notice;
}

class PushListTabController extends Notifier<ChatListTab?> {
  @override
  ChatListTab? build() => null;

  void show(ChatListTab tab) => state = tab;

  void clear() => state = null;
}

final pushListTabProvider =
    NotifierProvider<PushListTabController, ChatListTab?>(
      PushListTabController.new,
    );

final pushControllerProvider = NotifierProvider<PushController, PushState>(
  PushController.new,
);

class PushController extends Notifier<PushState> {
  var _checkingReplacement = false;
  final _seen = <String, DateTime>{};
  void Function()? _pending;
  var _bannerToken = 0;
  var _booting = false;
  var _registerAttempt = 0;
  var _openAttempts = 0;
  var _flushing = false;
  String? _expectPath;
  Timer? _registerTimer;
  StreamSubscription<void>? _resumeSub;
  StreamSubscription<FcmDelivery>? _delivery;
  StreamSubscription<ServerWsEvent>? _clears;

  @override
  PushState build() {
    final gateway = ref.read(fcmGatewayProvider);
    _delivery = gateway.onDelivery.listen((event) {
      if (!ref.mounted) return;
      _handle(event.data, opened: event.opened);
    });
    gateway.listenForTokenRefresh(() {
      if (!ref.mounted) return;
      unawaited(_register(force: true));
    });
    ref.listen(sessionProvider, (previous, next) {
      final status = next.value?.status;
      if (status == SessionStatus.ready ||
          status == SessionStatus.needsProfile) {
        unawaited(_boot());
      }
      _flush();
    });
    final router = ref.read(routerProvider);
    router.routerDelegate.addListener(_flush);
    final socket = ref.read(chatSocketControllerProvider);
    _resumeSub = socket.resumed.listen((_) {
      if (!ref.mounted) return;
      unawaited(_register(force: true));
      unawaited(_clearReadTrays());
      unawaited(DeliveryReceipts(ref).flush());
    });
    _clears = socket.events.listen((event) {
      if (event is! UnknownWsEvent || event.type != 'notification.clear') {
        return;
      }
      final id = event.data['conversation_id']?.toString() ?? '';
      if (id.isEmpty) return;
      unawaited(gateway.cancelConversation(id));
    });
    ref.onDispose(() {
      _registerTimer?.cancel();
      _resumeSub?.cancel();
      _delivery?.cancel();
      _clears?.cancel();
      router.routerDelegate.removeListener(_flush);
    });
    Future.microtask(() {
      if (!ref.mounted) return;
      unawaited(_boot());
    });
    return const PushState();
  }

  Future<void> onPrivacyAccepted() async {
    await ref.read(preferencesServiceProvider).setPrivacyAccepted(true);
    if (!ref.mounted) return;
    await _boot();
  }

  void dismissNotice() {
    _bannerToken += 1;
    if (state.notice == null) return;
    state = const PushState();
  }

  void openNotice() {
    final payload = state.notice?.payload;
    dismissNotice();
    if (payload == null) return;
    _route(payload, opened: true);
  }

  Future<void> _boot() async {
    if (_booting) return;
    final preferences = ref.read(preferencesServiceProvider);
    if (!preferences.privacyAccepted && !_hasSession) return;
    _booting = true;
    try {
      if (_hasSession && !preferences.privacyAccepted) {
        await preferences.setPrivacyAccepted(true);
      }
      if (!ref.mounted) return;
      await ref.read(fcmGatewayProvider).start();
      if (!ref.mounted || !_hasSession) return;
      await _register();
    } finally {
      _booting = false;
    }
  }

  Future<void> _register({bool force = false}) async {
    if (!_hasSession) return;
    final gateway = ref.read(fcmGatewayProvider);
    final platform = gateway.mobilePlatform;
    final userId = ref.read(sessionProvider).value?.profile?.id;
    if (platform == null || userId == null || userId.isEmpty) return;
    final token = await gateway.token();
    if (!ref.mounted) return;
    if (ref.read(sessionProvider).value?.profile?.id != userId) return;
    if (token == null || token.isEmpty) {
      _scheduleRegister();
      return;
    }
    try {
      await ref
          .read(deviceRepositoryProvider)
          .register(
            userId: userId,
            registrationId: token,
            platform: platform,
            force: force,
          );
      _registerAttempt = 0;
      debugPrint('Device register ok user=$userId token=${_mask(token)}');
    } on AppFailure catch (failure) {
      debugPrint('Device register failed: ${failure.code.name}');
      _scheduleRegister();
    }
  }

  void _scheduleRegister() {
    if (_registerAttempt >= 6) return;
    _registerAttempt += 1;
    final seconds = [2, 4, 8, 15, 30, 60][_registerAttempt - 1];
    _registerTimer?.cancel();
    _registerTimer = Timer(Duration(seconds: seconds), () {
      if (!ref.mounted) return;
      unawaited(_register());
    });
  }

  String _mask(String value) {
    if (value.length <= 8) return '****';
    return '${value.substring(0, 4)}…${value.substring(value.length - 4)}';
  }

  void _handle(Map<String, dynamic> message, {required bool opened}) {
    final payload = PushPayload.fromMessage(message);
    if (payload.type.isEmpty) return;
    if (payload.type == 'session_replaced') {
      unawaited(_confirmReplacement());
      return;
    }
    if (!_fresh(payload.dedupeKey(opened: opened))) return;
    _route(payload, opened: opened);
  }

  /// The server sends this to the previous session's devices. A login on this
  /// phone can receive it while the new token is still valid. Log out only
  /// when the API says this session is dead.
  Future<void> _confirmReplacement() async {
    if (_checkingReplacement) return;
    _checkingReplacement = true;
    try {
      await ref.read(authRepositoryProvider).me();
      if (!ref.mounted) return;
    } on AppFailure catch (failure) {
      if (!ref.mounted || !isSessionReplacement(failure)) return;
      ref.read(sessionEventsProvider).notifyReplaced();
    } finally {
      _checkingReplacement = false;
    }
  }

  Future<void> _clearReadTrays() async {
    final items = ref.read(conversationListProvider).value?.items;
    if (items == null) return;
    final gateway = ref.read(fcmGatewayProvider);
    for (final item in items) {
      if (item.unreadCount == 0) {
        await gateway.cancelConversation(item.conversationId);
      }
    }
  }

  void _route(PushPayload payload, {required bool opened}) {
    switch (payload.type) {
      case 'new_message':
        if (opened) {
          final id = payload.conversationId;
          _whenReady(
            () => unawaited(_openConversation(payload)),
            expectPath: id == null ? null : '/conversations/$id',
          );
          return;
        }
        if (ref.read(chatSocketControllerProvider).isInBackground) return;
        if (_viewing(payload.conversationId)) {
          final id = payload.conversationId;
          if (id != null) {
            unawaited(ref.read(fcmGatewayProvider).cancelConversation(id));
          }
          return;
        }
        _showNotice(payload);
        return;
      case 'friend_request':
        if (opened) {
          _whenReady(() => _push(AppRoutes.friendRequests));
          return;
        }
        _showNotice(payload);
        return;
      case 'friend_accepted':
        if (opened) {
          _whenReady(() => _openAccepted(payload));
          return;
        }
        _showNotice(payload);
        return;
      case 'group_added':
        if (opened) {
          _whenReady(() => unawaited(_openConversation(payload)));
          return;
        }
        _showNotice(payload);
        return;
      case 'group_removed':
        _refreshInbox();
        if (opened || _viewing(payload.conversationId)) {
          _whenReady(_leaveRemovedGroup);
          return;
        }
        _showNotice(payload);
        return;
      case 'incoming_call':
        _whenReady(() => unawaited(_presentIncoming(payload, opened: opened)));
        return;
      case 'call_cancelled':
      case 'call_ended':
      case 'call_missed':
        final callId = payload.callId;
        if (callId != null) {
          ref.read(callControllerProvider.notifier).closeIfMatches(callId);
        }
        if (payload.type != 'call_missed') return;
        if (opened) {
          _whenReady(_openCallHistory);
          return;
        }
        _showNotice(payload);
        return;
      default:
        return;
    }
  }

  Future<void> _presentIncoming(
    PushPayload payload, {
    required bool opened,
  }) async {
    if (payload.expiredRing) {
      if (opened) _openCallHistory();
      return;
    }
    await ref.read(callControllerProvider.notifier).restore();
    if (!ref.mounted || !opened) return;
    final phase = ref.read(callControllerProvider).phase;
    if (phase == CallPhase.incoming || phase == CallPhase.active) return;
    _openCallHistory();
  }

  Future<void> _openConversation(PushPayload payload) async {
    final id = payload.conversationId;
    if (id == null) return;
    unawaited(ref.read(fcmGatewayProvider).cancelConversation(id));
    unawaited(_ackOpened(id));
    if (_viewing(id)) return;
    final group = await _resolveGroup(id);
    if (!ref.mounted || _viewing(id)) return;
    ref
        .read(routerProvider)
        .push(
          AppRoutes.conversationLocation(
            id,
            title: group == true ? payload.groupName : payload.senderName,
            kind: group == true ? 'group' : null,
            peerId: group == false ? payload.fields['sender_id'] : null,
          ),
        );
  }

  /// True for a group, false for a private chat, null when the type is unknown.
  Future<bool?> _resolveGroup(String conversationId) async {
    final known = _knownGroup(conversationId);
    if (known != null) return known;
    final saved = await ref
        .read(chatStoreProvider)
        .conversation(conversationId);
    if (saved != null) return saved.isGroup;
    if (!ref.mounted) return null;
    final listed = await _listedGroup(conversationId);
    if (listed != null) return listed;
    if (!ref.mounted) return null;
    try {
      await ref.read(groupRepositoryProvider).get(conversationId);
      return true;
    } on AppFailure catch (failure) {
      if (failure.code == FailureCode.notFound) return null;
      debugPrint('Notification conversation type unavailable: $failure');
      return null;
    }
  }

  Future<bool?> _listedGroup(String conversationId) async {
    final repository = ref.read(chatRepositoryProvider);
    var offset = 0;
    for (var page = 0; page < 10; page++) {
      final result = await repository.listConversations(
        limit: 50,
        offset: offset,
      );
      for (final item in result.items) {
        if (item.conversationId == conversationId) return item.isGroup;
      }
      offset += result.items.length;
      if (result.items.isEmpty || offset >= result.total) return null;
    }
    return null;
  }

  bool? _knownGroup(String conversationId) {
    final items = ref.read(conversationListProvider).value?.items;
    if (items == null) return null;
    for (final item in items) {
      if (item.conversationId == conversationId) return item.isGroup;
    }
    return null;
  }

  Future<void> _ackOpened(String conversationId) async {
    try {
      await ChatSync(
        ref.read(chatRepositoryProvider),
        ref.read(chatStoreProvider),
      ).catchUp(conversationId);
      if (!ref.mounted) return;
      await DeliveryReceipts(ref).ackConversation(conversationId);
    } catch (error) {
      debugPrint('Notification sync failed: $error');
    }
  }

  void _openAccepted(PushPayload payload) {
    final userId = payload.userId;
    if (userId == null) {
      _push(AppRoutes.contacts);
      return;
    }
    _push(
      AppRoutes.friendInfoLocation(
        userId,
        title: payload.userName,
        friend: true,
      ),
    );
  }

  void _leaveRemovedGroup() => _openHome();

  void _openCallHistory() {
    ref.read(pushListTabProvider.notifier).show(ChatListTab.calls);
    _openHome();
  }

  void _openHome() {
    final router = ref.read(routerProvider);
    if (router.state.uri.path == AppRoutes.chats) return;
    router.go(AppRoutes.chats);
  }

  bool _viewing(String? conversationId) {
    if (conversationId == null || conversationId.isEmpty) return false;
    return ref.read(routerProvider).state.uri.path ==
        '/conversations/$conversationId';
  }

  void _push(String location) {
    final router = ref.read(routerProvider);
    if (router.state.uri.toString() == location) return;
    router.push(location);
  }

  void _refreshInbox() {
    if (!ref.exists(conversationListProvider)) return;
    unawaited(ref.read(conversationListProvider.notifier).refresh(force: true));
  }

  void _showNotice(PushPayload payload) {
    if (payload.headline.isEmpty && payload.body.isEmpty) return;
    final token = ++_bannerToken;
    state = PushState(notice: PushNotice(payload));
    Future.delayed(const Duration(seconds: 4), () {
      if (!ref.mounted || token != _bannerToken) return;
      state = const PushState();
    });
  }

  void _whenReady(void Function() action, {String? expectPath}) {
    _expectPath = expectPath;
    _pending = action;
    if (_canNavigate) _flush();
  }

  void _flush() {
    final action = _pending;
    if (action == null || !_canNavigate || _flushing) return;
    _runPending(action);
  }

  void _runPending(void Function() action) {
    _flushing = true;
    action();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _flushing = false;
      if (!ref.mounted) return;
      final path = ref.read(routerProvider).state.uri.path;
      final blocked = !_canNavigate;
      final missed = _expectPath != null && path != _expectPath;
      if ((blocked || missed) && _openAttempts < 4 && _pending != null) {
        _openAttempts += 1;
        _flush();
        return;
      }
      _pending = null;
      _expectPath = null;
      _openAttempts = 0;
    });
  }

  bool get _canNavigate {
    if (ref.read(sessionProvider).value?.status != SessionStatus.ready) {
      return false;
    }
    final path = ref.read(routerProvider).state.uri.path;
    return path != AppRoutes.splash &&
        path != AppRoutes.onboarding &&
        path != AppRoutes.phone &&
        path != AppRoutes.otp &&
        path != AppRoutes.profileSetup;
  }

  bool get _hasSession {
    final status = ref.read(sessionProvider).value?.status;
    return status == SessionStatus.ready ||
        status == SessionStatus.needsProfile;
  }

  bool _fresh(String key) {
    final now = DateTime.now();
    _seen.removeWhere(
      (_, at) => now.difference(at) > const Duration(minutes: 2),
    );
    final seenAt = _seen[key];
    final window = key.startsWith('open|')
        ? const Duration(seconds: 30)
        : const Duration(minutes: 2);
    if (seenAt != null && now.difference(seenAt) < window) return false;
    _seen[key] = now;
    return true;
  }
}
