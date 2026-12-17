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
import '../services/jpush_gateway.dart';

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

final pushListTabProvider = NotifierProvider<PushListTabController, ChatListTab?>(
  PushListTabController.new,
);

final pushControllerProvider = NotifierProvider<PushController, PushState>(
  PushController.new,
);

class PushController extends Notifier<PushState> {
  var _checkingReplacement = false;
  int? _replacementNoticeId;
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

  @override
  PushState build() {
    final gateway = ref.read(jpushGatewayProvider);
    gateway.onDelivery = (message, {required opened}) {
      if (!ref.mounted) return;
      _handle(message, opened: opened);
    };
    gateway.onConnected = () {
      if (!ref.mounted) return;
      unawaited(_register());
    };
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
      unawaited(DeliveryReceipts(ref).flush());
    });
    ref.onDispose(() {
      _registerTimer?.cancel();
      _resumeSub?.cancel();
      router.routerDelegate.removeListener(_flush);
      gateway.onDelivery = null;
      gateway.onConnected = null;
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
      await ref.read(jpushGatewayProvider).start();
      if (!ref.mounted || !_hasSession) return;
      await _register();
    } finally {
      _booting = false;
    }
  }

  Future<void> _register({bool force = false}) async {
    if (!_hasSession) return;
    final gateway = ref.read(jpushGatewayProvider);
    final platform = gateway.mobilePlatform;
    final userId = ref.read(sessionProvider).value?.profile?.id;
    if (platform == null || userId == null || userId.isEmpty) return;
    final registrationId = await gateway.registrationId();
    if (!ref.mounted) return;
    if (ref.read(sessionProvider).value?.profile?.id != userId) return;
    if (registrationId.isEmpty) {
      _scheduleRegister();
      return;
    }
    try {
      await ref.read(deviceRepositoryProvider).register(
        userId: userId,
        registrationId: registrationId,
        platform: platform,
        force: force,
      );
      _registerAttempt = 0;
      debugPrint(
        'Device register ok user=$userId rid=${_mask(registrationId)}',
      );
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
      unawaited(_confirmReplacement(message));
      return;
    }
    if (!_fresh(payload.dedupeKey(opened: opened))) return;
    _route(payload, opened: opened);
  }

  /// The server sends this to the previous session's devices. A login on this
  /// phone keeps the same registration id, so the alert arrives here while the
  /// new token is still valid. Log out only when the API says this session is dead.
  Future<void> _confirmReplacement(Map<String, dynamic> message) async {
    final noticeId = _notificationId(message);
    if (noticeId != null) _replacementNoticeId = noticeId;
    if (_checkingReplacement) return;
    _checkingReplacement = true;
    try {
      await ref.read(authRepositoryProvider).me();
      if (!ref.mounted) return;
      final pending = _replacementNoticeId;
      if (pending != null) {
        ref.read(jpushGatewayProvider).clearNotification(pending);
      }
    } on AppFailure catch (failure) {
      if (!ref.mounted || !isSessionReplacement(failure)) return;
      ref.read(sessionEventsProvider).notifyReplaced();
    } finally {
      _checkingReplacement = false;
      _replacementNoticeId = null;
    }
  }

  int? _notificationId(Map<String, dynamic> message) {
    final extras = message['extras'];
    if (extras is! Map) return null;
    final raw = extras['cn.jpush.android.NOTIFICATION_ID'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw');
  }

  void _route(PushPayload payload, {required bool opened}) {
    switch (payload.type) {
      case 'new_message':
        if (opened) {
          final id = payload.conversationId;
          _whenReady(
            () => _openConversation(payload),
            expectPath: id == null ? null : '/conversations/$id',
          );
          return;
        }
        if (ref.read(chatSocketControllerProvider).isInBackground) return;
        if (!_viewing(payload.conversationId)) _showNotice(payload);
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
          _whenReady(() => _openConversation(payload));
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

  void _openConversation(PushPayload payload) {
    final id = payload.conversationId;
    if (id == null) return;
    unawaited(_ackOpened(id));
    if (_viewing(id)) return;
    final known = _knownGroup(id);
    final group = known ?? false;
    ref.read(routerProvider).push(
      AppRoutes.conversationLocation(
        id,
        title: group ? payload.groupName : payload.senderName,
        kind: known == true ? 'group' : null,
        peerId: known == true ? null : payload.fields['sender_id'],
      ),
    );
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
    unawaited(
      ref.read(conversationListProvider.notifier).refresh(force: true),
    );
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
