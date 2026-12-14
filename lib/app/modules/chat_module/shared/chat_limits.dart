abstract final class ChatLimits {
  static const messagePage = 20;

  /// Sender may edit their own text until this long after created_at.
  static const editWindow = Duration(minutes: 5);
}
