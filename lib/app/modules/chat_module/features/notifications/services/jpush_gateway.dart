import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jpush_flutter/jpush_flutter.dart';
import 'package:jpush_flutter/jpush_interface.dart';

typedef PushDelivery = void Function(
  Map<String, dynamic> message, {
  required bool opened,
});

final jpushGatewayProvider = Provider<JPushGateway>((ref) => JPushGateway());

class JPushGateway {
  JPushFlutterInterface? _client;
  var _starting = false;
  var _handlersReady = false;
  var _setupDone = false;

  PushDelivery? onDelivery;
  void Function()? onConnected;

  bool get isReady => _setupDone;

  String? get mobilePlatform {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return null;
  }

  Future<void> start() async {
    if (_setupDone || _starting) return;
    if (!Platform.isAndroid && !Platform.isIOS) return;
    _starting = true;
    try {
      final client = _client ??= JPush.newJPush();
      if (!_handlersReady) {
        client.addEventHandler(
          onReceiveNotification: (message) async {
            onDelivery?.call(message, opened: false);
          },
          onOpenNotification: (message) async {
            onDelivery?.call(message, opened: true);
          },
          onReceiveMessage: (message) async {
            onDelivery?.call(message, opened: false);
          },
          onConnected: (message) async {
            onConnected?.call();
          },
          onReceiveNotificationAuthorization: (_) async {},
          onNotifyMessageUnShow: (_) async {},
          onInAppMessageClick: (message) async {
            onDelivery?.call(message, opened: true);
          },
          onInAppMessageShow: (_) async {},
          onNotifyButtonClick: (_) async {},
          onCommandResult: (_) async {},
          onReceiveDeviceToken: (_) async {
            onConnected?.call();
          },
          onVoipMessage: (_) async {},
        );
        _handlersReady = true;
      }
      client.setAuth(enable: true);
      client.setup(
        appKey: 'e45ecfab284363cbe6e86cca',
        channel: 'developer-default',
        production: false,
        debug: kDebugMode,
      );
      if (Platform.isIOS) {
        client.applyPushAuthority(
          const NotificationSettingsIOS(sound: true, alert: true, badge: true),
        );
      }
      if (Platform.isAndroid) client.requestRequiredPermission();
      _setupDone = true;
    } catch (error) {
      debugPrint('JPush setup failed: $error');
      return;
    } finally {
      _starting = false;
    }
    await _deliverLaunchNotification();
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      unawaited(_deliverLaunchNotification());
    });
  }

  Future<void> showTray({
    required int id,
    required String title,
    required String body,
    required Map<String, String> extras,
  }) async {
    final client = _client;
    if (client == null || !_setupDone || title.isEmpty) return;
    try {
      await client.sendLocalNotification(
        LocalNotification(
          id: id == 0 ? 1 : id,
          title: title,
          content: body.isEmpty ? title : body,
          fireTime: DateTime.now(),
          buildId: 0,
          extra: extras,
        ),
      );
    } catch (error) {
      debugPrint('JPush tray notification failed: $error');
    }
  }

  void clearNotification(int id) {
    final client = _client;
    if (client == null || !_setupDone || id == 0) return;
    client.clearNotification(notificationId: id);
  }

  Future<String> registrationId() async {
    final client = _client;
    if (client == null || !_setupDone) return '';
    try {
      return (await client.getRegistrationID()).trim();
    } catch (error) {
      debugPrint('JPush registration id failed: $error');
      return '';
    }
  }

  Future<void> _deliverLaunchNotification() async {
    final client = _client;
    if (client == null) return;
    try {
      final launch = await client.getLaunchAppNotification();
      if (launch.isEmpty) return;
      final message = <String, dynamic>{};
      launch.forEach((key, value) {
        message['$key'] = value;
      });
      onDelivery?.call(message, opened: true);
    } catch (error) {
      debugPrint('JPush launch notification failed: $error');
    }
  }
}
