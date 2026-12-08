import 'package:intl/intl.dart';

String formatTimestamp(DateTime value, String localeName) {
  final local = value.toLocal();
  final now = DateTime.now();
  final sameDay =
      now.year == local.year &&
      now.month == local.month &&
      now.day == local.day;
  if (sameDay) {
    return DateFormat.jm(localeName).format(local);
  }
  return DateFormat.yMMMd(localeName).add_jm().format(local);
}

String formatLastSeen(
  DateTime value,
  String localeName, {
  required String today,
  required String yesterday,
}) {
  final local = value.toLocal();
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final time = DateFormat.jm(localeName).format(local);
  if (day == start) return '$today $time';
  if (day == start.subtract(const Duration(days: 1))) return '$yesterday $time';
  if (local.year == now.year) {
    return DateFormat.MMMd(localeName).add_jm().format(local);
  }
  return DateFormat.yMMMd(localeName).add_jm().format(local);
}

String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
