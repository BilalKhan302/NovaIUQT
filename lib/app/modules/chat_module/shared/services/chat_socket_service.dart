import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/io.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/network/network.dart';
import 'package:iuqt/app/core/storage/storage_providers.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import '../models/ws_events.dart';
import 'chat_store.dart';

final chatSocketControllerProvider = Provider<ChatSocketController>((ref) {
  final controller = ChatSocketController(ref);
  ref.onDispose(controller.dispose);
  ref.listen(sessionProvider, (previous, next) {
    final status = next.value?.status;
    if (status == SessionStatus.ready) {
      final userId = next.value?.profile?.id;
      if (userId != null && userId.isNotEmpty) {
        unawaited(ref.read(chatStoreProvider).bindOwner(userId));
      }
      unawaited(controller.connect());
    } else if (status == SessionStatus.signedOut) {
      unawaited(controller.disconnect());
      ref.read(chatStoreProvider).bindOwner(null);
    }
  }, fireImmediately: true);
  return controller;
});

class ChatSocketController with WidgetsBindingObserver {
  ChatSocketController(this._ref) {
    WidgetsBinding.instance.addObserver(this);
  }

  final Ref _ref;
  final _events = StreamController<ServerWsEvent>.broadcast();
  final _resumed = StreamController<void>.broadcast();
  final _backgrounded = StreamController<void>.broadcast();
  final _detached = StreamController<void>.broadcast();
  IOWebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retryTimer;
  Timer? _visibilityHeartbeat;
  bool _closed = false;
  bool _suppress = false;
  bool _reconnecting = false;
  bool _opening = false;
  int _attempt = 0;
  String _appState = 'foreground';
  String? _openConversationId;

  /// Server trusts visibility for 30s; refresh before that while foreground.
  static const _visibilityHeartbeatEvery = Duration(seconds: 15);

  Stream<ServerWsEvent> get events => _events.stream;
  Stream<void> get resumed => _resumed.stream;
  Stream<void> get backgrounded => _backgrounded.stream;
  Stream<void> get detached => _detached.stream;
  bool get isConnected => _channel != null && !_closed;
  bool get isInBackground => _appState == 'background';

  /// The open chat, or null when the user is on the inbox or another screen.
  void setOpenChat(String? conversationId) {
    _openConversationId = conversationId == null || conversationId.isEmpty
        ? null
        : conversationId;
    // Always clear server-side active chat when leaving a thread — even if the
    // app is backgrounded — so resume to inbox does not suppress tray push.
    if (_openConversationId == null) {
      _send('client.visibility', {
        'app_state': _appState,
        'clear_conversation': true,
      });
      return;
    }
    if (_appState != 'foreground') return;
    _reportVisibility();
  }

  /// True when the frame was written to a live socket.
  bool ackDelivered(String conversationId, List<String> messageIds) {
    if (conversationId.isEmpty || messageIds.isEmpty || !isConnected) {
      return false;
    }
    _send('message.ack_delivered', {
      'conversation_id': conversationId,
      'message_ids': messageIds,
    });
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _appState = 'foreground';
        unawaited(_onResume());
      case AppLifecycleState.detached:
        if (!_detached.isClosed) _detached.add(null);
        unawaited(disconnect());
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _appState = 'background';
        _reportVisibility();
        if (!_backgrounded.isClosed) _backgrounded.add(null);
    }
  }

  Future<void> connect() async {
    if (_closed) _closed = false;
    if (_channel != null || _opening) return;
    final opened = await _open();
    if (opened || _closed) return;
    final refreshed = await _ref.read(tokenRefresherProvider).refresh();
    if (_closed) return;
    if (refreshed) {
      final second = await _open();
      if (second || _closed) return;
    }
    await _scheduleReconnect();
  }

  void sendText(
    String conversationId,
    String content, {
    String? replyToMessageId,
  }) {
    _send('message.send', {
      'conversation_id': conversationId,
      'content': content,
      'reply_to_message_id': ?_serverReplyId(replyToMessageId),
    });
  }

  void sendImage(
    String conversationId,
    String mediaId, {
    String? replyToMessageId,
  }) {
    _send('message.send_image', {
      'conversation_id': conversationId,
      'media_id': mediaId,
      'reply_to_message_id': ?_serverReplyId(replyToMessageId),
    });
  }

  void sendVideo(
    String conversationId,
    String mediaId, {
    String? replyToMessageId,
  }) {
    _send('message.send_video', {
      'conversation_id': conversationId,
      'media_id': mediaId,
      'reply_to_message_id': ?_serverReplyId(replyToMessageId),
    });
  }

  void sendAudio(
    String conversationId,
    String mediaId,
    int? durationSeconds, {
    String? replyToMessageId,
  }) {
    _send('message.send_audio', {
      'conversation_id': conversationId,
      'media_id': mediaId,
      'duration_seconds': ?durationSeconds,
      'reply_to_message_id': ?_serverReplyId(replyToMessageId),
    });
  }

  void markRead(String conversationId, List<String> messageIds) {
    _send('message.read', {
      'conversation_id': conversationId,
      'message_ids': messageIds,
    });
  }

  Future<void> _kickIfOtherSession(SessionReplacedEvent event) async {
    final mine = await _ref.read(secureStorageProvider).readSessionId();
    if (mine != null && mine.isNotEmpty && mine == event.sessionId) return;
    _closed = true;
    _retryTimer?.cancel();
    _ref.read(sessionEventsProvider).notifyReplaced();
    await _dropChannel();
  }

  Future<void> disconnect() async {
    _closed = true;
    _retryTimer?.cancel();
    _stopVisibilityHeartbeat();
    await _dropChannel();
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    _stopVisibilityHeartbeat();
    await _subscription?.cancel();
    _subscription = null;
    await disconnect();
    await _events.close();
    await _resumed.close();
    await _backgrounded.close();
    await _detached.close();
  }

  Future<void> _onResume() async {
    final status = _ref.read(sessionProvider).value?.status;
    if (status != SessionStatus.ready || _closed) return;
    if (!isConnected) {
      await connect();
    }
    _reportVisibility();
    if (!_resumed.isClosed) _resumed.add(null);
  }

  void _reportVisibility({bool fromHeartbeat = false}) {
    if (_appState == 'background') {
      _send('client.visibility', {'app_state': 'background'});
      _stopVisibilityHeartbeat();
      return;
    }
    final chat = _openConversationId;
    if (chat == null || chat.isEmpty) {
      _send('client.visibility', {
        'app_state': 'foreground',
        'clear_conversation': true,
      });
    } else {
      _send('client.visibility', {
        'app_state': 'foreground',
        'conversation_id': chat,
      });
    }
    if (!fromHeartbeat) _ensureVisibilityHeartbeat();
  }

  void _ensureVisibilityHeartbeat() {
    if (_visibilityHeartbeat != null || _appState != 'foreground' || _closed) {
      return;
    }
    _visibilityHeartbeat = Timer.periodic(_visibilityHeartbeatEvery, (_) {
      if (_appState != 'foreground' || _closed || !isConnected) {
        _stopVisibilityHeartbeat();
        return;
      }
      _reportVisibility(fromHeartbeat: true);
    });
  }

  void _stopVisibilityHeartbeat() {
    _visibilityHeartbeat?.cancel();
    _visibilityHeartbeat = null;
  }

  Future<bool> _open() async {
    if (_opening) return false;
    _opening = true;
    try {
      final token = await _ref.read(secureStorageProvider).readAccessToken();
      if (token == null || token.isEmpty || _closed) return false;
      final uri = Uri.parse(
        AppConfig.wsBaseUrl,
      ).replace(queryParameters: {'token': token});
      final socket = await WebSocket.connect(uri.toString());
      if (_closed) {
        await socket.close();
        return false;
      }
      socket.pingInterval = const Duration(seconds: 54);
      final channel = IOWebSocketChannel(socket);
      _channel = channel;
      _subscription = channel.stream.listen(
        _onData,
        onError: (_) => unawaited(_scheduleReconnect()),
        onDone: () => unawaited(_scheduleReconnect()),
      );
      await channel.ready;
      _attempt = 0;
      return true;
    } catch (_) {
      await _dropChannel();
      return false;
    } finally {
      _opening = false;
    }
  }

  String? _serverReplyId(String? id) {
    if (id == null || id.isEmpty || id.startsWith('local-')) return null;
    return id;
  }

  void _send(String type, Map<String, dynamic> data) {
    final channel = _channel;
    if (channel == null || _closed) return;
    channel.sink.add(jsonEncode({'type': type, 'data': data}));
  }

  void _onData(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      final map = decoded is Map<String, dynamic>
          ? decoded
          : decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : null;
      if (map == null || _events.isClosed) return;
      final event = ServerWsEvent.parse(map);
      if (event is ConnectionReadyEvent) {
        _attempt = 0;
        _reportVisibility();
      }
      if (event is SessionReplacedEvent) {
        unawaited(_kickIfOtherSession(event));
      }
      _events.add(event);
    } catch (_) {
      if (!_events.isClosed) {
        _events.add(const UnknownWsEvent('invalid'));
      }
    }
  }

  Future<void> _scheduleReconnect() async {
    if (_suppress || _closed || _events.isClosed || _reconnecting) return;
    _reconnecting = true;
    await _dropChannel();
    _reconnecting = false;
    if (_closed || _events.isClosed) return;
    _attempt += 1;
    final seconds = _attempt > 5 ? 30 : 1 << (_attempt - 1);
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: seconds), () {
      unawaited(connect());
    });
  }

  Future<void> _dropChannel() async {
    _suppress = true;
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
    final channel = _channel;
    _channel = null;
    try {
      await channel?.sink.close();
    } catch (_) {}
    _suppress = false;
  }
}
