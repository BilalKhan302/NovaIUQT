import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/storage/storage_providers.dart';
import '../viewmodels/call_controller.dart';

/// Tells Android which call to end if the user removes the app from recents.
abstract final class CallKillBridge {
  static const _channel = MethodChannel('com.pwtool.iuqtapp/call_end');

  static Future<void> sync(WidgetRef ref, CallState state) async {
    if (!Platform.isAndroid) return;
    try {
      final call = state.call;
      final action = appKillCallAction(state);
      if (call == null || action == null) {
        await _channel.invokeMethod<void>('disarm');
        return;
      }
      final token = await ref.read(secureStorageProvider).readAccessToken();
      if (token == null || token.isEmpty) return;
      final url = '${AppConfig.apiBaseUrl}/api/v1/calls/${call.id}/$action';
      await _channel.invokeMethod<void>('arm', {'url': url, 'token': token});
    } catch (_) {}
  }
}
