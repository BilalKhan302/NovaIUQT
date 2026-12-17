import 'dart:async';

import 'package:flutter/foundation.dart';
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
  var _ridRetry = false;
  var _booting = false;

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
    ref.onDispose(() {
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

  Future<void> _register() async {
    if (!_hasSession) return;
    final gateway = ref.read(jpushGatewayProvider);
    final platform = gateway.mobilePlatform;
    final userId = ref.read(sessionProvider).value?.profile?.id;
    if (platform == null || userId == null || userId.isEmpty) return;
    final registrationId = await gateway.registrationId();
    if (!ref.mounted) return;
    if (registrationId.isEmpty) {
      if (_ridRetry) return;
      _ridRetry = true;
      Future.delayed(const Duration(seconds: 2), () {
        if (!ref.mounted) return;
        unawaited(_register());
      });
      return;
    }
    try {
      await ref.read(deviceRepositoryProvider).register(
        userId: userId,
        registrationId: registrationId,
        platform: platform,
      );
    } on AppFailure catch (failure) {
      debugPrint('Device register failed: ${failure.code.name}');
    }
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
          _whenReady(() => _openConversation(payload));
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
    unawaited(_ackOpened(id, payload.messageId));
    if (_viewing(id)) return;
    final group = payload.groupName != null;
    ref.read(routerProvider).push(
      AppRoutes.conversationLocation(
        id,
        title: group ? payload.groupName : payload.senderName,
        kind: group ? 'group' : null,
        peerId: group ? null : payload.fields['sender_id'],
      ),
    );
  }

  Future<void> _ackOpened(String conversationId, String? messageId) async {
    try {
      ChatSync.invalidate(conversationId);
      final added = await ChatSync(
        ref.read(chatRepositoryProvider),
        ref.read(chatStoreProvider),
      ).catchUp(conversationId, force: true);
      if (!ref.mounted) return;
      await DeliveryReceipts(ref).ackCatchUp(
        conversationId,
        added,
        extraMessageId: messageId,
      );
    } catch (_) {}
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

  void _whenReady(void Function() action) {
    if (_canNavigate) {
      action();
      return;
    }
    _pending = action;
  }

  void _flush() {
    final action = _pending;
    if (action == null || !_canNavigate) return;
    _pending = null;
    action();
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
      (_, at) => now.difference(at) > const Duration(seconds: 4),
    );
    if (_seen.containsKey(key)) return false;
    _seen[key] = now;
    return true;
  }
}
