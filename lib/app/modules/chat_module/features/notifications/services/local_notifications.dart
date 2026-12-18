import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Android channels the server addresses. Chat pushes are data-only, so this
/// app posts them. Calls and social pushes already include a system alert.
class IuqtNotifications {
  IuqtNotifications._();

  static const messagesChannel = 'iuqt_messages';
  static const callsChannel = 'iuqt_calls';
  static const socialChannel = 'iuqt_social';

  static final plugin = FlutterLocalNotificationsPlugin();
  static void Function(Map<String, dynamic> data)? onOpened;
  static var _ready = false;

  static Future<void> ensure() async {
    if (!Platform.isAndroid) return;
    if (!_ready) {
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_iuqt'),
        ),
        onDidReceiveNotificationResponse: (response) {
          final data = decodePayload(response.payload);
          if (data != null) onOpened?.call(data);
        },
      );
      _ready = true;
    }
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        messagesChannel,
        'Messages',
        description: 'New chat messages',
        importance: Importance.high,
      ),
    );
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        callsChannel,
        'Calls',
        description: 'Incoming and missed calls',
        importance: Importance.max,
      ),
    );
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        socialChannel,
        'Social',
        description: 'Friends, groups, and account alerts',
        importance: Importance.defaultImportance,
      ),
    );
    await android.requestNotificationsPermission();
  }

  /// Replaces the previous alert for this chat. Tag matches the server collapse key.
  static Future<void> showChat(Map<String, dynamic> data) async {
    if (!Platform.isAndroid) return;
    final conversationId = _text(data['conversation_id']);
    if (conversationId == null) return;
    await ensure();
    final sender = _text(data['sender_name']);
    final group = _text(data['group_name']);
    final title =
        _text(data['title']) ??
        (group == null
            ? (sender ?? 'IUQT')
            : sender == null
            ? group
            : '$sender · $group');
    final body = _text(data['body']) ?? _text(data['preview']) ?? 'New message';
    await plugin.show(
      id: notificationId('chat:$conversationId'),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          messagesChannel,
          'Messages',
          channelDescription: 'New chat messages',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_iuqt',
          tag: 'chat:$conversationId',
        ),
      ),
      payload: jsonEncode(data),
    );
  }

  static Future<void> cancelConversation(String conversationId) {
    return plugin.cancel(
      id: notificationId('chat:$conversationId'),
      tag: 'chat:$conversationId',
    );
  }

  static Future<Map<String, dynamic>?> launchPayload() async {
    final details = await plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return null;
    return decodePayload(details?.notificationResponse?.payload);
  }

  static Map<String, dynamic>? decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } on FormatException {
      return null;
    }
    return null;
  }

  static int notificationId(String key) => key.hashCode & 0x7fffffff;

  static String? _text(Object? value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text == 'null') return null;
    return text;
  }
}
