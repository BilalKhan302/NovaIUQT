abstract final class ApiPaths {
  static const health = '/';
  static const register = '/api/v1/auth/register';
  static const registerVerify = '/api/v1/auth/register/verify';
  static const login = '/api/v1/auth/login';
  static const loginVerify = '/api/v1/auth/login/verify';
  static const me = '/api/v1/auth/me';
  static const refresh = '/api/v1/auth/refresh';
  static const logout = '/api/v1/auth/logout';
  static const emailBind = '/api/v1/auth/email/bind';
  static const emailVerify = '/api/v1/auth/email/verify';
  static const emailResend = '/api/v1/auth/email/resend-code';
  static const profileMe = '/api/v1/profile/me';
  static const usernameCheck = '/api/v1/profile/username/check';
  static const userSearch = '/api/v1/users/search';
  static const friendRequests = '/api/v1/friends/requests';
  static const friendRequestsReceived = '/api/v1/friends/requests/received';
  static const friendRequestsSent = '/api/v1/friends/requests/sent';
  static const friends = '/api/v1/friends';
  static const mediaUpload = '/api/v1/media/upload';
  static const conversations = '/api/v1/chat/conversations';
  static const groups = '/api/v1/chat/groups';
  static const unreadCount = '/api/v1/chat/unread-count';
  static const calls = '/api/v1/calls';
  static const callsGroup = '/api/v1/calls/group';
  static const callsActive = '/api/v1/calls/active';
  static const callsHistory = '/api/v1/calls/history';
  static const countries = '/api/v1/countries';
  static const devices = '/api/v1/devices';

  static String friendRequestAccept(String requestId) =>
      '/api/v1/friends/requests/$requestId/accept';

  static String friendRequestReject(String requestId) =>
      '/api/v1/friends/requests/$requestId/reject';

  static String friendRequest(String requestId) =>
      '/api/v1/friends/requests/$requestId';

  static String friend(String userId) => '/api/v1/friends/$userId';

  static const friendBlock = '/api/v1/friends/block';

  static String friendUnblock(String userId) => '/api/v1/friends/block/$userId';

  static String friendStatus(String userId) => '/api/v1/friends/status/$userId';

  static String friendNickname(String userId) =>
      '/api/v1/friends/nicknames/$userId';

  static String media(String mediaId) => '/api/v1/media/$mediaId';

  static String conversation(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId';

  static String messages(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/messages';

  static String deleteMessages(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/messages/delete';

  static String editMessage(String conversationId, String messageId) =>
      '/api/v1/chat/conversations/$conversationId/messages/$messageId';

  static String messagePin(String conversationId, String messageId) =>
      '/api/v1/chat/conversations/$conversationId/messages/$messageId/pin';

  static String conversationPins(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/pins';

  static String conversationMedia(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/media';

  static String messageSearch(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/messages/search';

  static String messageAround(String conversationId, String messageId) =>
      '/api/v1/chat/conversations/$conversationId/messages/around/$messageId';

  static const forwardMessages = '/api/v1/chat/messages/forward';

  static const shareContact = '/api/v1/chat/messages/share-contact';

  static String sendContact(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/messages/contact';

  static String mediaMessage(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/messages/media';

  static String markRead(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/read';

  static String markDelivered(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/delivered';

  static String group(String conversationId) =>
      '/api/v1/chat/groups/$conversationId';

  static String groupNickname(String conversationId) =>
      '/api/v1/chat/groups/$conversationId/nickname';

  static String groupMembers(String conversationId) =>
      '/api/v1/chat/groups/$conversationId/members';

  static String groupMember(String conversationId, String userId) =>
      '/api/v1/chat/groups/$conversationId/members/$userId';

  static String groupLeave(String conversationId) =>
      '/api/v1/chat/groups/$conversationId/leave';

  static String groupJoin(String conversationId) =>
      '/api/v1/chat/groups/$conversationId/join';

  static String conversationPin(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/pin';

  static String conversationArchive(String conversationId) =>
      '/api/v1/chat/conversations/$conversationId/archive';

  static const archivedConversations = '/api/v1/chat/conversations/archived';

  static String call(String callId) => '/api/v1/calls/$callId';

  static String callAccept(String callId) => '/api/v1/calls/$callId/accept';

  static String callJoin(String callId) => '/api/v1/calls/$callId/join';

  static String callParticipants(String callId) =>
      '/api/v1/calls/$callId/participants';

  static String callDecline(String callId) => '/api/v1/calls/$callId/decline';

  static String callCancel(String callId) => '/api/v1/calls/$callId/cancel';

  static String callLeave(String callId) => '/api/v1/calls/$callId/leave';

  static String callEnd(String callId) => '/api/v1/calls/$callId/end';

  static String callToken(String callId) => '/api/v1/calls/$callId/token';

  static String callMediaMode(String callId) =>
      '/api/v1/calls/$callId/media-mode';

  static String callSignal(String callId) => '/api/v1/calls/$callId/signal';

  static String device(String deviceId) =>
      '$devices/${Uri.encodeComponent(deviceId)}';

  static String groupMemberRole(String conversationId, String userId) =>
      '/api/v1/chat/groups/$conversationId/members/$userId/role';

  static const publicPaths = <String>{
    health,
    register,
    registerVerify,
    login,
    loginVerify,
    refresh,
    countries,
  };

  static bool skipsAccessToken(String path) {
    final bare = path.split('?').first;
    return publicPaths.contains(bare);
  }
}
