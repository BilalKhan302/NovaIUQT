import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_notifications.dart';

final fcmGatewayProvider = Provider<FcmGateway>((ref) {
  final gateway = FcmGateway();
  ref.onDispose(gateway.dispose);
  return gateway;
});

/// Firebase Cloud Messaging for Android. iOS is left for a later pass.
class FcmGateway {
  final _delivery = StreamController<FcmDelivery>.broadcast();
  StreamSubscription<RemoteMessage>? _opened;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<String>? _tokens;
  var _started = false;

  Stream<FcmDelivery> get onDelivery => _delivery.stream;

  String? get mobilePlatform => Platform.isAndroid ? 'android' : null;

  Future<void> start() async {
    if (!Platform.isAndroid || _started) return;
    _started = true;
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    IuqtNotifications.onOpened = (data) {
      _delivery.add(FcmDelivery(data, opened: true));
    };
    await IuqtNotifications.ensure();
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);
    _foreground = FirebaseMessaging.onMessage.listen((message) {
      _delivery.add(FcmDelivery(_flatten(message), opened: false));
    });
    _opened = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _delivery.add(FcmDelivery(_flatten(message), opened: true));
    });
    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      _delivery.add(FcmDelivery(_flatten(initial), opened: true));
    }
    final launched = await IuqtNotifications.launchPayload();
    if (launched != null) {
      _delivery.add(FcmDelivery(launched, opened: true));
    }
  }

  Future<String?> token() async {
    if (!Platform.isAndroid) return null;
    if (Firebase.apps.isEmpty) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } on FirebaseException catch (error) {
      debugPrint('fcm token failed ${error.code}');
      return null;
    }
  }

  void listenForTokenRefresh(void Function() onRefresh) {
    if (!Platform.isAndroid) return;
    _tokens ??= FirebaseMessaging.instance.onTokenRefresh.listen((_) {
      onRefresh();
    });
  }

  Future<void> cancelConversation(String conversationId) {
    return IuqtNotifications.cancelConversation(conversationId);
  }

  void dispose() {
    _opened?.cancel();
    _foreground?.cancel();
    _tokens?.cancel();
    _delivery.close();
  }

  Map<String, dynamic> _flatten(RemoteMessage message) {
    final data = Map<String, dynamic>.from(message.data);
    final title = message.notification?.title;
    final body = message.notification?.body;
    if (title != null && title.isNotEmpty) {
      data.putIfAbsent('title', () => title);
    }
    if (body != null && body.isNotEmpty) {
      data.putIfAbsent('body', () => body);
    }
    return data;
  }
}

class FcmDelivery {
  const FcmDelivery(this.data, {required this.opened});

  final Map<String, dynamic> data;
  final bool opened;
}
