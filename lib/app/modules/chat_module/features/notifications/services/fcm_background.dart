import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../../core/config/app_config.dart';
import '../../../../../core/constants/api_paths.dart';
import '../../../../../core/constants/storage_keys.dart';
import 'local_notifications.dart';

/// Runs in a separate isolate when Android is backgrounded or the process
/// was closed. Chat pushes have no system alert, so this posts one.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid) return;
  await Firebase.initializeApp();
  final data = Map<String, dynamic>.from(message.data);
  if (data['type'] != 'new_message') return;
  await IuqtNotifications.showChat(data);
  await _ackLatest(data);
}

/// Delivery of the newest id only. The next sync acknowledges the rest.
Future<void> _ackLatest(Map<String, dynamic> data) async {
  final conversationId = data['conversation_id']?.toString() ?? '';
  final messageId = data['message_id']?.toString() ?? '';
  if (conversationId.isEmpty || messageId.isEmpty) return;
  const storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: true),
  );
  final token = await storage.read(key: StorageKeys.accessToken);
  if (token == null || token.isEmpty) return;
  try {
    await Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: {'Authorization': 'Bearer $token'},
      ),
    ).post<void>(
      ApiPaths.markDelivered(conversationId),
      data: {
        'message_ids': [messageId],
      },
    );
  } on DioException {
    // The open app acknowledges the same id again after it stores the row.
  }
}
