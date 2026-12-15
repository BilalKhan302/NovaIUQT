abstract final class ChatLimits {
  static const messagePage = 20;

  /// Page size for messages missed while the app was offline.
  /// Still 20. A longer gap is the next page, not one huge download.
  static const catchUpPage = 20;

  /// Sender may edit their own text until this long after created_at.
  static const editWindow = Duration(minutes: 5);
}
