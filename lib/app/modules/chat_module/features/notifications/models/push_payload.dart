import 'dart:convert';

/// String extras from a JPush notification or custom message.
class PushPayload {
  const PushPayload({
    required this.fields,
    required this.title,
    required this.alert,
  });

  final Map<String, String> fields;
  final String title;
  final String alert;

  String get type => fields['type'] ?? '';

  String? get conversationId => _value('conversation_id');
  String? get messageId => _value('message_id');
  String? get senderName => _value('sender_name');
  String? get groupName => _value('group_name');
  String? get userId => _value('user_id');
  String? get userName => _value('user_name');
  String? get callId => _value('call_id');
  String? get callerName => _value('caller_name');
  String? get preview => _value('preview');

  bool get expiredRing {
    final raw = _value('ringing_expires_at');
    if (raw == null) return false;
    final at = DateTime.tryParse(raw);
    if (at == null) return false;
    return DateTime.now().toUtc().isAfter(at.toUtc());
  }

  String get headline {
    if (title.isNotEmpty) return title;
    return senderName ?? groupName ?? userName ?? callerName ?? '';
  }

  String get body {
    if (alert.isNotEmpty) return alert;
    return preview ?? '';
  }

  String dedupeKey({required bool opened}) {
    return [
      opened ? 'open' : 'receive',
      type,
      callId ?? '',
      messageId ?? '',
      _value('request_id') ?? '',
      conversationId ?? '',
    ].join('|');
  }

  String? _value(String key) {
    final value = fields[key];
    if (value == null || value.isEmpty || value == 'null') return null;
    return value;
  }

  factory PushPayload.fromMessage(Map<String, dynamic> message) {
    return PushPayload(
      fields: readPushExtras(message),
      title: _text(message['title']),
      alert: _text(message['alert']),
    );
  }
}

String _text(Object? value) {
  if (value is String) return value.trim();
  return '';
}

/// Android puts the server map under `cn.jpush.android.EXTRA`, as a map or a JSON string.
Map<String, String> readPushExtras(Map<String, dynamic> message) {
  final candidates = <Object?>[
    message['extras'],
    message['cn.jpush.android.EXTRA'],
    message,
  ];
  for (final candidate in candidates) {
    final map = _decodeMap(candidate);
    if (map == null) continue;
    final nested = _decodeMap(map['cn.jpush.android.EXTRA']);
    final payload = nested ?? map;
    if (payload['type'] != null) return _strings(payload);
  }
  return const {};
}

Map<String, dynamic>? _decodeMap(Object? raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  if (raw is String && raw.isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {}
  }
  return null;
}

Map<String, String> _strings(Map<String, dynamic> source) {
  final out = <String, String>{};
  for (final entry in source.entries) {
    final value = entry.value;
    if (value == null || value is Map || value is List) continue;
    out[entry.key] = '$value';
  }
  return out;
}
