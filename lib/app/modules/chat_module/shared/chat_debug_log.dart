import 'package:flutter/foundation.dart';

void chatDebug(String message) {
  if (kDebugMode) debugPrint('[IUQT chat] $message');
}

String chatTypeSummary(Iterable<String> types) {
  final counts = <String, int>{};
  for (final type in types) {
    counts[type] = (counts[type] ?? 0) + 1;
  }
  if (counts.isEmpty) return 'none';
  return counts.entries.map((entry) => '${entry.key}:${entry.value}').join(', ');
}
