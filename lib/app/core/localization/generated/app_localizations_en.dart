// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'IUQT';

  @override
  String get splashTagline => 'Private conversations, kept simple.';

  @override
  String get onboardingTitle1 => 'Talk with people you trust';

  @override
  String get onboardingBody1 =>
      'IUQT is built around private, one-to-one conversations with the people you choose.';

  @override
  String get onboardingTitle2 => 'Share photos, video, and voice';

  @override
  String get onboardingBody2 =>
      'Send a picture, a clip, or a voice note. Files stay protected behind your account.';

  @override
  String get onboardingTitle3 => 'Your language, your theme';

  @override
  String get onboardingBody3 =>
      'Switch between English and Simplified Chinese, and choose light, dark, or system appearance, without leaving the screen you are on.';

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSend => 'Send';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonBack => 'Back';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDone => 'Done';

  @override
  String get commonOk => 'OK';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonOptional => 'Optional';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get commonOffline =>
      'You are offline. Some actions will wait until you reconnect.';

  @override
  String get commonLoadMore => 'Load more';

  @override
  String get navChats => 'Chats';

  @override
  String get navContacts => 'Contacts';

  @override
  String get navMedia => 'Media';

  @override
  String get navShopping => 'Shop';

  @override
  String get navProfile => 'Profile';

  @override
  String get navChat => 'Chat';

  @override
  String get navDiscover => 'Discover';

  @override
  String get navVideo => 'Video';

  @override
  String get navMine => 'Mine';

  @override
  String get videoTabTitle => 'Video';

  @override
  String get videoTabBody => 'Video is not available yet.';

  @override
  String get chatSearchHint => 'Search Chats';

  @override
  String get chatTabChats => 'Chats';

  @override
  String get chatTabGroups => 'Groups';

  @override
  String get chatTabCalls => 'Calls';

  @override
  String get chatCreateGroup => 'Create Group';

  @override
  String get chatSeen => 'Seen';

  @override
  String get chatNow => 'Now';

  @override
  String get chatToday => 'Today';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String get chatGroupsEmpty => 'No groups yet';

  @override
  String get callIncoming => 'Incoming call';

  @override
  String get callOutgoing => 'Outgoing';

  @override
  String get callDeclined => 'Declined';

  @override
  String get callBusy => 'The person is on another call.';

  @override
  String get callMissed => 'Missed';

  @override
  String get callHistoryEmpty => 'No calls yet';

  @override
  String get callCompleted => 'Completed';

  @override
  String callCompletedWithDuration(String duration) {
    return 'Completed ($duration)';
  }

  @override
  String get callCancelled => 'Cancelled';

  @override
  String get callGroupTitle => 'Group call';

  @override
  String get authWelcomeTitle => 'Welcome to IUQT';

  @override
  String get authWelcomeBody =>
      'Use your phone number. We will send a one-time code. There is no password.';

  @override
  String get authPhoneLabel => 'Phone number';

  @override
  String get authCountryCodeLabel => 'Country code';

  @override
  String get authPhoneHint => '3409086301';

  @override
  String get authCountryCodeHint => '+92';

  @override
  String get authRegister => 'Create account';

  @override
  String get authLogin => 'Sign in';

  @override
  String get authOtpTitle => 'Enter the code';

  @override
  String authOtpBody(String phone) {
    return 'Enter the 6-digit code sent for $phone.';
  }

  @override
  String get authOtpLabel => 'One-time code';

  @override
  String get authVerify => 'Verify';

  @override
  String get authChangeNumber => 'Use a different number';

  @override
  String get authAccountCreated =>
      'Account created. Enter the login code to open your session.';

  @override
  String get authStartOver => 'Start again';

  @override
  String get validationPhone =>
      'Enter 7 to 15 digits. Leading zeros are removed.';

  @override
  String get validationCountryCode => 'Enter a country code such as +92.';

  @override
  String get validationOtp => 'Enter the 6-digit code.';

  @override
  String get validationUsername =>
      'Use 3 to 30 characters: lowercase letters, numbers, and underscores.';

  @override
  String get validationDisplayName => 'Enter a display name.';

  @override
  String get validationEmail => 'Enter a valid email address.';

  @override
  String get validationMessageEmpty => 'Write a message before sending.';

  @override
  String get validationMessageTooLong =>
      'Messages can be at most 5000 characters.';

  @override
  String get validationProfileImageUrl =>
      'Use an HTTPS Cloudinary image URL, or leave this empty.';

  @override
  String get validationDuration =>
      'Voice notes must be between 1 and 600 seconds.';

  @override
  String get profileSetupTitle => 'Set up your profile';

  @override
  String get profileSetupBody =>
      'Choose a username and display name. You can add the rest later.';

  @override
  String get profileUsername => 'Username';

  @override
  String get profileDisplayName => 'Display name';

  @override
  String get profileGender => 'Gender';

  @override
  String get profileAddress => 'Address';

  @override
  String get profileImageUrl => 'Profile image URL';

  @override
  String get profileImageUrlHelp =>
      'HTTPS Cloudinary URL only. Chat photos use a separate upload.';

  @override
  String get profileCheckUsername => 'Check availability';

  @override
  String get profileUsernameAvailable => 'This username is available.';

  @override
  String get profileUsernameTaken => 'This username is taken.';

  @override
  String get profileUsernameOwn => 'This is already your username.';

  @override
  String get profileSave => 'Save profile';

  @override
  String get profileGenderMale => 'Male';

  @override
  String get profileGenderFemale => 'Female';

  @override
  String get profileGenderNonBinary => 'Non-binary';

  @override
  String get profileGenderPreferNot => 'Prefer not to say';

  @override
  String get profileGenderOther => 'Other';

  @override
  String get profileGenderNone => 'Not set';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileEditTitle => 'Edit profile';

  @override
  String get profilePhone => 'Phone';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileEmailMissing => 'No email added';

  @override
  String get profileEmailUnverified => 'Not verified';

  @override
  String get profileEmailVerified => 'Verified';

  @override
  String get profileHomeCountry => 'Home country';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsLogout => 'Log out';

  @override
  String get settingsLogoutTitle => 'Log out of this device?';

  @override
  String get settingsLogoutBody =>
      'This session will be revoked. Other devices stay signed in.';

  @override
  String get settingsEmailBind => 'Add email';

  @override
  String get settingsEmailVerify => 'Verify email';

  @override
  String get settingsEmailResend => 'Resend code';

  @override
  String get settingsEmailCode => 'Email code';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsServerCheck => 'Check connection';

  @override
  String settingsServerOnline(String message) {
    return 'Server responded: $message';
  }

  @override
  String get chatEmptyTitle => 'No conversations yet';

  @override
  String get chatEmptyBody => 'Find a friend, then start a private chat.';

  @override
  String get chatCannotMessage =>
      'You can read this history, but you are no longer friends, so new messages are turned off.';

  @override
  String get chatTypeMessage => 'Message';

  @override
  String get chatRead => 'Read';

  @override
  String get chatDelivered => 'Delivered';

  @override
  String get chatSent => 'Sent';

  @override
  String get chatAttachment => 'Attachment';

  @override
  String get chatPickImage => 'Photo';

  @override
  String get chatPickVideo => 'Video';

  @override
  String get chatPickAudio => 'Voice note';

  @override
  String get chatPickCamera => 'Camera';

  @override
  String get chatHoldToRecord => 'Hold to record';

  @override
  String get chatReleaseToCancel => 'Release to cancel';

  @override
  String get chatVoiceTooShort => 'Hold a little longer to send a voice note.';

  @override
  String get chatMicPermission =>
      'Allow microphone access to record a voice note.';

  @override
  String get chatUploading => 'Uploading';

  @override
  String get chatSendFailed => 'The message was not sent.';

  @override
  String get chatGroupTitle => 'Group chat';

  @override
  String get chatGroupBody =>
      'Create a group with friends. Messages, photos, video, and voice notes use the same chat.';

  @override
  String get chatCallsTitle => 'Calls';

  @override
  String get chatCallsAudioBody =>
      'Audio calls are not available. The server does not provide a calling API yet.';

  @override
  String get chatCallsVideoBody =>
      'Video calls are not available. The server does not provide a calling API yet.';

  @override
  String get chatOpenGroup => 'Group chat';

  @override
  String get chatOpenAudioCall => 'Audio call';

  @override
  String get chatOpenVideoCall => 'Video call';

  @override
  String chatMemberCount(int count) {
    return '$count Members';
  }

  @override
  String get chatOnline => 'Online';

  @override
  String get chatOffline => 'Offline';

  @override
  String chatLastSeen(String time) {
    return 'Last seen $time';
  }

  @override
  String unreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
      zero: 'No unread messages',
    );
    return '$_temp0';
  }

  @override
  String get chatPreviewImage => 'Photo';

  @override
  String get chatPreviewVideo => 'Video';

  @override
  String get chatPreviewAudio => 'Voice note';

  @override
  String get chatLoadNewer => 'Load earlier messages';

  @override
  String get chatCannotMessageGroup =>
      'You can read this history, but you can no longer send messages in this group.';

  @override
  String get chatSending => 'Sending';

  @override
  String get chatGroupCreate => 'New group';

  @override
  String get chatGroupName => 'Group name';

  @override
  String get chatGroupDescription => 'Description';

  @override
  String get chatGroupPickFriends => 'Choose friends';

  @override
  String get chatGroupCreateAction => 'Create group';

  @override
  String get chatGroupNameRequired =>
      'Enter a group name of 1 to 100 characters.';

  @override
  String get chatGroupInfo => 'Group info';

  @override
  String get chatInfoPrivate => 'Chat info';

  @override
  String get chatGroupNotice => 'Group notice';

  @override
  String get chatGroupNoticeHint => 'What this group is about';

  @override
  String get chatGroupQrHint => 'Share a QR code for a quick join';

  @override
  String get chatGroupMedia => 'Group media';

  @override
  String get chatGroupMediaHint => 'Photos, videos and files';

  @override
  String get chatSearchHistory => 'Search chat history';

  @override
  String get chatSearchHistoryHint => 'Find messages in this chat';

  @override
  String get chatStorage => 'Storage management';

  @override
  String get chatStorageHint => 'Clear messages saved on this device';

  @override
  String get chatClearHistory => 'Clear history';

  @override
  String get chatClearHistoryBody =>
      'This removes cached messages on this phone. It does not delete them for other people.';

  @override
  String get chatMembers => 'Members';

  @override
  String get chatViewMembers => 'View all';

  @override
  String chatSelectedCount(int count) {
    return 'Selected: $count';
  }

  @override
  String chatAddMembersCount(int count) {
    return 'Add members ($count)';
  }

  @override
  String get chatScanToJoin => 'Scan to join this group';

  @override
  String get chatScanToAdd => 'Scan to add me';

  @override
  String chatGroupIdLabel(String id) {
    return 'Group ID: $id';
  }

  @override
  String get chatSaveQr => 'Save image';

  @override
  String get chatQrSaved => 'QR image saved on this device';

  @override
  String get chatGroupLeave => 'Leave group';

  @override
  String get chatGroupAdd => 'Add members';

  @override
  String get chatGroupRemove => 'Remove';

  @override
  String get chatGroupMakeAdmin => 'Make admin';

  @override
  String get chatGroupMakeMember => 'Make member';

  @override
  String get chatGroupRoleAdmin => 'Admin';

  @override
  String get chatGroupRoleMember => 'Member';

  @override
  String get callVoice => 'Voice call';

  @override
  String get callVideo => 'Video call';

  @override
  String get callCalling => 'Calling';

  @override
  String get callRinging => 'Ringing';

  @override
  String get callAccept => 'Accept';

  @override
  String get callDecline => 'Decline';

  @override
  String get callEnd => 'End';

  @override
  String get callLeave => 'Leave';

  @override
  String get callMute => 'Mute';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callCamera => 'Camera';

  @override
  String get callAdd => 'Add';

  @override
  String get callEnded => 'Call ended';

  @override
  String get callConnected => 'Connected';

  @override
  String chatPreviewWithSender(String name, String preview) {
    return '$name: $preview';
  }

  @override
  String get contactsFriends => 'Friends';

  @override
  String get contactsReceived => 'Received';

  @override
  String get contactsSent => 'Sent';

  @override
  String get contactsEmptyFriends => 'Friends you add will show up here.';

  @override
  String get contactsEmptyRequests => 'No requests in this list.';

  @override
  String get contactsSearchTitle => 'Find people';

  @override
  String get contactsSearchUsername => 'Username';

  @override
  String get contactsSearchPhone => 'Phone number';

  @override
  String get contactsSearchModeUsername => 'Username';

  @override
  String get contactsSearchModePhone => 'Phone';

  @override
  String get contactsAddFriend => 'Add friend';

  @override
  String get contactsAccept => 'Accept';

  @override
  String get contactsReject => 'Decline';

  @override
  String get contactsCancelRequest => 'Cancel request';

  @override
  String get contactsUnfriend => 'Unfriend';

  @override
  String get contactsUnfriendTitle => 'Remove this friend?';

  @override
  String get contactsUnfriendBody =>
      'Existing chat history stays readable. You will not be able to send new messages.';

  @override
  String get contactsMessage => 'Message';

  @override
  String get contactsStatusNone => 'Not friends';

  @override
  String get contactsStatusSent => 'Request sent';

  @override
  String get contactsStatusReceived => 'Request waiting';

  @override
  String get contactsStatusFriends => 'Friends';

  @override
  String get contactsIncomingHint =>
      'This person already sent you a request. Accept it instead of sending another.';

  @override
  String get contactsAcceptIncoming => 'Accept request';

  @override
  String contactsFriendsSince(String time) {
    return 'Friends since $time';
  }

  @override
  String get contactsNoUser => 'No one matched that search.';

  @override
  String get mediaEmptyTitle => 'Nothing uploaded yet';

  @override
  String get mediaEmptyBody =>
      'Photos, videos, and voice notes you upload in this session appear here. The server has no media library list.';

  @override
  String get mediaUpload => 'Upload';

  @override
  String get mediaPickImage => 'Upload photo';

  @override
  String get mediaPickVideo => 'Upload video';

  @override
  String get mediaPickAudio => 'Upload audio';

  @override
  String get mediaUploadSuccess => 'Upload finished.';

  @override
  String get mediaCategoryImage => 'Photo';

  @override
  String get mediaCategoryVideo => 'Video';

  @override
  String get mediaCategoryAudio => 'Audio';

  @override
  String get mediaOpen => 'Open';

  @override
  String get mediaPlaybackTitle => 'Media';

  @override
  String mediaFileSize(String size) {
    return '$size';
  }

  @override
  String get mediaPreparing => 'Preparing media';

  @override
  String get shoppingUnavailableTitle => 'Shopping is not available';

  @override
  String get shoppingUnavailableBody =>
      'The IUQT server does not expose product, cart, checkout, or order APIs. This section is reserved so a shopping module can be added without changing the rest of the app.';

  @override
  String get errorsNetwork =>
      'We could not reach the server. Check your connection and try again.';

  @override
  String get errorsTimeout => 'The request timed out. Try again.';

  @override
  String get errorsUnauthorized =>
      'Your session is no longer valid. Please sign in again.';

  @override
  String get errorsForbidden => 'You do not have permission to do that.';

  @override
  String get errorsNotFound => 'We could not find that.';

  @override
  String get errorsValidation => 'Some of the information is not valid.';

  @override
  String get errorsConflict => 'That action conflicts with the current state.';

  @override
  String get errorsTooLarge => 'That file is too large. The limit is 5 MB.';

  @override
  String get errorsUnsupportedMedia => 'That file type is not supported.';

  @override
  String get errorsServer => 'The server could not complete the request.';

  @override
  String get errorsUnknown => 'Something went wrong. Please try again.';

  @override
  String get errorsSessionExpired =>
      'Your session expired. Please sign in again.';

  @override
  String get errorsPermission => 'Permission is required to choose that file.';

  @override
  String get errorsCancelled => 'The request was cancelled.';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundBody => 'That screen does not exist.';

  @override
  String get notFoundHome => 'Go to chats';

  @override
  String get scanTitle => 'Scan';

  @override
  String get scanHint => 'Point the camera at a friend or group code';

  @override
  String get scanInvalid => 'That code is not an IUQT friend or group.';

  @override
  String get scanUnknown => 'Unknown';

  @override
  String get scanGroup => 'Group';

  @override
  String get scanMine => 'This is your code';

  @override
  String get scanAddFriend => 'Add friend';

  @override
  String get scanRequestSent => 'Friend request sent';

  @override
  String get scanOpenFriend => 'View profile';

  @override
  String get scanJoin => 'Join group';

  @override
  String get scanOpenGroup => 'Group info';

  @override
  String get friendInfoTitle => 'Friend';

  @override
  String get scanMyCode => 'My QR code';

  @override
  String get scanGroupCode => 'Group QR code';

  @override
  String get authWelcomeWord => 'Welcome';

  @override
  String get authBackWord => 'Back';

  @override
  String get authCreateWord => 'Create';

  @override
  String get authAccountWord => 'Account';

  @override
  String get authVerificationWord => 'Verification';

  @override
  String get authCodeWord => 'Code';

  @override
  String get authLoginSubtitle =>
      'Enter your registered phone number to sign in';

  @override
  String get authRegisterSubtitle => 'Enter your phone number to get started';

  @override
  String get authOtpSubtitle =>
      'Enter the 6-digit code sent to your phone number';

  @override
  String get authContinue => 'Continue';

  @override
  String get authPhoneNumberHint => 'Phone Number';

  @override
  String get authSearchCountry => 'Search country';

  @override
  String get authNoCountry => 'No country found';

  @override
  String get authTermsLead => 'By continuing, you agree to our ';

  @override
  String get authTermsName => 'Terms of Service';

  @override
  String get authTermsJoin => ' and ';

  @override
  String get authPrivacyName => 'Privacy Policy';

  @override
  String get authTermsEnd => '.';

  @override
  String get authPhoneRequired => 'Please enter your phone number first.';

  @override
  String get authPhoneInvalid => 'Please enter a valid phone number.';

  @override
  String get authTermsRequired =>
      'Please accept the Terms of Service and Privacy Policy to continue.';

  @override
  String get authOtpRequired => 'Please enter the verification code.';

  @override
  String get authOtpIncomplete =>
      'Please enter the complete 6-digit verification code.';

  @override
  String get authResendIn => 'Resend Code in';

  @override
  String get authResendCode => 'Resend Code';

  @override
  String get authWrongNumber => 'Wrong number?';

  @override
  String get authChangeNumberAction => 'Change Number';

  @override
  String get authCodeSent => 'Verification code sent.';

  @override
  String get authSwitchToRegister => 'Create account';

  @override
  String get authSwitchToLogin => 'Sign in';

  @override
  String get authLegalSoon => 'This page will be available soon.';

  @override
  String get authNoSession =>
      'Request a code with your phone number to continue.';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authHaveAccount => 'Already have an account?';
}
