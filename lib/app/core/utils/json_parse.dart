String? jsonString(Object? value) {
  if (value is String) return value;
  return null;
}

bool? jsonBool(Object? value) {
  if (value is bool) return value;
  return null;
}

int? jsonInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

DateTime? jsonDate(Object? value) {
  final raw = jsonString(value);
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

Map<String, dynamic>? jsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

List<Map<String, dynamic>> jsonMapList(Object? value) {
  if (value is! List) return const [];
  final items = <Map<String, dynamic>>[];
  for (final entry in value) {
    final map = jsonMap(entry);
    if (map != null) items.add(map);
  }
  return items;
}

List<String> jsonStringList(Object? value) {
  if (value is! List) return const [];
  return [
    for (final entry in value)
      if (entry is String) entry,
  ];
}
