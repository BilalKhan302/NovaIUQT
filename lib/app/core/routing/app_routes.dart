abstract final class AppRoutes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const phone = '/auth/phone';
  static const otp = '/auth/otp';
  static const profileSetup = '/profile/setup';
  static const chats = '/chats';
  static const discover = '/discover';
  static const contacts = '/contacts';
  static const video = '/video';
  static const profile = '/profile';
  static const personalInfo = '/personal';
  static const settings = '/settings';
  static const profileEdit = '/profile/edit';
  static const group = '/messages/group';
  static const groupInfo = '/groups/:conversationId';
  static const audioCall = '/calls/audio';
  static const videoCall = '/calls/video';

  static const conversation = '/conversations/:conversationId';
  static const mediaViewer = '/chat/media/:mediaId';
  static const scan = '/scan';
  static const scanResult = '/scan/result';
  static const qrCode = '/qr';
  static const friendInfo = '/contacts/friend';
  static const newFriends = '/contacts/new';
  static const friendRequests = '/contacts/requests';

  static String conversationLocation(
    String id, {
    String? title,
    String? peerId,
    String? image,
    String? kind,
  }) {
    return Uri(
      path: '/conversations/$id',
      queryParameters: {
        if (title != null && title.isNotEmpty) 'title': title,
        if (peerId != null && peerId.isNotEmpty) 'peer': peerId,
        if (image != null && image.isNotEmpty) 'image': image,
        if (kind != null && kind.isNotEmpty) 'kind': kind,
      },
    ).toString();
  }

  static String groupInfoLocation(String id) => '/groups/$id';

  static String scanResultLocation(String payload) {
    return Uri(path: scanResult, queryParameters: {'code': payload}).toString();
  }

  static String friendInfoLocation(
    String userId, {
    String? title,
    String? username,
    String? image,
    bool friend = false,
  }) {
    return Uri(
      path: friendInfo,
      queryParameters: {
        'id': userId,
        if (title != null && title.isNotEmpty) 'title': title,
        if (username != null && username.isNotEmpty) 'username': username,
        if (image != null && image.isNotEmpty) 'image': image,
        if (friend) 'friend': '1',
      },
    ).toString();
  }

  static String qrCodeLocation({
    required String payload,
    required String title,
    String subtitle = '',
    String image = '',
  }) {
    return Uri(
      path: qrCode,
      queryParameters: {
        'payload': payload,
        'title': title,
        if (subtitle.isNotEmpty) 'subtitle': subtitle,
        if (image.isNotEmpty) 'image': image,
      },
    ).toString();
  }

  static String mediaLocation(String id, String category, {String? file}) {
    return Uri(
      path: '/chat/media/$id',
      queryParameters: {
        'category': category,
        if (file != null && file.isNotEmpty) 'file': file,
      },
    ).toString();
  }
}
