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
  String get mediaSaved => 'Saved to your gallery';

  @override
  String get mediaSaveFailed => 'Could not save this file.';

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
  String get chatBlockedMine =>
      'You blocked this user, so you are no longer friends. After you unblock, send a friend request. You can message only after they accept.';

  @override
  String get chatBlockedTheirs =>
      'This user blocked you. You can\'t send messages or a friend request until they unblock you.';

  @override
  String get chatNeedFriend =>
      'You are not friends. Send a friend request. Messaging stays off until they accept.';

  @override
  String get chatRequestSentWait =>
      'Friend request sent. You can message after they accept.';

  @override
  String get chatRequestReceivedWait =>
      'This person sent you a friend request. Accept it to message again.';

  @override
  String get contactsUnblock => 'Unblock';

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
  String get chatPickImage => 'Photos';

  @override
  String get chatPickVideo => 'Videos';

  @override
  String get chatPickDocs => 'Docs';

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
  String get chatSelectMembers => 'Select members';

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
  String get chatGroupNotice => 'Group Notice';

  @override
  String get chatGroupNoticeHint => 'What this group is about';

  @override
  String get chatGroupQrHint => 'Share a QR code for quick join';

  @override
  String get chatGroupMedia => 'Group Media';

  @override
  String get chatGroupMediaHint => 'Photos, videos and files';

  @override
  String get chatPrivateMedia => 'Chat Media';

  @override
  String get chatMediaImages => 'Images';

  @override
  String get chatMediaVideos => 'Videos';

  @override
  String get chatMediaAudios => 'Audios';

  @override
  String get chatMediaFiles => 'Files';

  @override
  String get chatMediaEmpty => 'Nothing saved here yet';

  @override
  String get chatSearchHistory => 'Search Chat History';

  @override
  String get chatSearchHistoryHint => 'Find messages, media and more';

  @override
  String get chatStorage => 'Storage Management';

  @override
  String get chatStorageHint => 'View usage and clear cache';

  @override
  String get chatClearHistory => 'Clear history';

  @override
  String get chatClearHistoryBody =>
      'These messages are removed for you, including ones the other person already read. They still have them. Later messages still appear.';

  @override
  String get chatReply => 'Reply';

  @override
  String get chatCopy => 'Copy';

  @override
  String get chatDeleteForMe => 'Delete for me';

  @override
  String get chatDeleteForMeBody =>
      'This message is removed on this phone only. The other person still has it.';

  @override
  String get chatUnpin => 'Unpin';

  @override
  String get chatEdit => 'Edit';

  @override
  String get chatEditing => 'Editing';

  @override
  String get chatEdited => 'Edited';

  @override
  String get chatMessageDeleted => 'This message was deleted';

  @override
  String get chatReplyDeleted => 'Original message was deleted';

  @override
  String get chatDeleteForEveryone => 'Delete for everyone';

  @override
  String get chatDeleteMessageTitle => 'Delete message';

  @override
  String get chatDeleteChoiceBody =>
      'Delete for me removes it on your phones. Delete for everyone removes it for the other person too.';

  @override
  String get chatMembers => 'Members';

  @override
  String chatMemberHeading(int count) {
    return 'Member ($count)';
  }

  @override
  String get chatViewMembers => 'View All Members';

  @override
  String get chatViewFullMembers => 'View full members';

  @override
  String get chatShowFewerMembers => 'Show less';

  @override
  String get chatStickyOnTop => 'Sticky on Top';

  @override
  String get chatStickyHint => 'Keep this chat at the top of your chats';

  @override
  String get chatArchiveHint => 'Hide this chat until you search for it';

  @override
  String chatSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String chatAddMembersCount(int count) {
    return 'Add Members ($count)';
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
  String get chatGroupLeave => 'Leave Group';

  @override
  String get chatGroupAdd => 'Add Members';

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
  String get callConnecting => 'Connecting';

  @override
  String get callAddAfterAnswer =>
      'Wait until the other person joins before adding someone.';

  @override
  String get callShrink => 'Small screen';

  @override
  String get callAccept => 'Accept';

  @override
  String get callDecline => 'Decline';

  @override
  String get callMinimize => 'Minimize';

  @override
  String get callReturn => 'Return to call';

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
  String get callFlip => 'Flip';

  @override
  String get callAdd => 'Add';

  @override
  String get callAddPeople => 'Add to call';

  @override
  String get callAddEmpty => 'No one else to add';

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
  String get scanScannerTitle => 'QR Scanner';

  @override
  String get scanScannerSubtitle =>
      'Scan a QR code to quickly open, chat, or add';

  @override
  String get scanPosition => 'Position the QR code within the frame';

  @override
  String get scanMyQr => 'My QR Code';

  @override
  String get scanAlbum => 'Album';

  @override
  String get scanNoQr => 'This image does not have a QR code.';

  @override
  String get authRegistered => 'Account created. Sign in to continue.';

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
  String get scanGroupCode => 'Group QR Code';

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

  @override
  String get chatPin => 'Pin';

  @override
  String get chatArchive => 'Archive';

  @override
  String get chatUnarchive => 'Unarchive';

  @override
  String get chatDelete => 'Delete';

  @override
  String get chatDeleteTitle => 'Delete this chat?';

  @override
  String get chatDeleteBody =>
      'This removes the chat from your list and clears messages on this phone. The other person keeps the chat. It comes back when a new message arrives.';

  @override
  String get chatArchived => 'Archived';

  @override
  String get chatArchivedEmpty => 'No archived chats';

  @override
  String get chatJoinGroup => 'Join group';

  @override
  String get chatCallEveryone => 'Call everyone';

  @override
  String get chatCallSelected => 'Call selected';

  @override
  String callRemoteEnded(String name) {
    return '$name ended the call';
  }

  @override
  String callRemoteCancelled(String name) {
    return '$name cancelled the call';
  }

  @override
  String callRemoteDeclined(String name) {
    return '$name declined the call';
  }

  @override
  String get callRemoteEndedUnknown => 'The call ended';

  @override
  String get chatGroupCreateTitle => 'Create Group';

  @override
  String get chatGroupUpdateTitle => 'Update Group';

  @override
  String get chatGroupCreateButton => 'Create';

  @override
  String get chatGroupNameHint => 'Update your group name';

  @override
  String get chatGroupNoticeRules => 'Set a group announcement or rules';

  @override
  String get chatGroupBackground => 'Group Background';

  @override
  String get chatGroupBackgroundHint => 'Choose a chat background';

  @override
  String get chatGroupAlias => 'My Alias in Group';

  @override
  String get chatGroupAliasHint =>
      'Shown in this group only. Your username stays the same';

  @override
  String get chatGroupAddMemberTitle => 'Add Member';

  @override
  String get chatGroupAddMemberHint => 'Add friends to this group';

  @override
  String get contactsGroupChat => 'Group Chat';

  @override
  String get contactsGroupChatHint => 'Create group';

  @override
  String get contactsNewFriends => 'New Friends';

  @override
  String get contactsNewFriendsHint => 'Add new friends';

  @override
  String get contactsFaceToFace => 'Create a Group Face to Face';

  @override
  String get contactsFaceToFaceHint => 'Join a group with friends nearby';

  @override
  String get contactsSearchChats => 'Search Chats';

  @override
  String get contactsRequestsTitle => 'Friend requests';

  @override
  String get friendInfoProfile => 'Profile';

  @override
  String get friendInfoProfileHint => 'Add alias, phone number, tag, remark';

  @override
  String get friendInfoMoments => 'Moments';

  @override
  String get friendInfoSendMessage => 'Send Message';

  @override
  String get friendInfoVideoCall => 'Video Call';

  @override
  String get friendInfoVoiceCall => 'Voice Call';

  @override
  String friendInfoId(String id) {
    return 'ID: $id';
  }

  @override
  String friendInfoRegion(String region) {
    return 'Region: $region';
  }

  @override
  String get friendInfoRegionUnknown => 'Unknown';

  @override
  String get contactsAddTitle => 'Add Contacts';

  @override
  String get contactsSearchAccount => 'Account/Mobile Number';

  @override
  String get contactsScanQr => 'Scan QR Code';

  @override
  String get contactsScanQrHint => 'Scan a friend\'s QR code';

  @override
  String get contactsMobile => 'Mobile Contacts';

  @override
  String get contactsMobileHint => 'Add from mobile';

  @override
  String contactsMyId(String id) {
    return 'My IUQT ID: $id';
  }

  @override
  String get contactsBlockUser => 'Block User';

  @override
  String get contactsBlockReport => 'Block & Report';

  @override
  String get contactsActionUnavailable =>
      'Block and report are not available yet';

  @override
  String get featureNotReady => 'This is not available yet.';

  @override
  String get discoverCircleTitle => 'My circle of Friend';

  @override
  String get discoverCircleBody => 'Discover new friends';

  @override
  String get discoverWorldTitle => 'Global Community';

  @override
  String get discoverWorldBody => 'Connect with world';

  @override
  String get discoverMediaTitle => 'My Self Media';

  @override
  String get discoverMediaBody => 'View your media';

  @override
  String get discoverBottleTitle => 'Drift Bottle';

  @override
  String get discoverBottleBody => 'Find interesting content';

  @override
  String get discoverGameTitle => 'Game';

  @override
  String get discoverGameBody => 'Play exciting games';

  @override
  String get discoverToolsTitle => 'Tool Box';

  @override
  String get discoverToolsBody => 'More useful tools';

  @override
  String get discoverShop => 'Shop';

  @override
  String get discoverMallTitle => 'IU Mall';

  @override
  String get discoverMallBody => 'Shop your favorite items';

  @override
  String get mineTheme => 'Theme';

  @override
  String get mineThemeBody => 'Switch between light and dark mode';

  @override
  String get mineDiamonds => 'Diamonds';

  @override
  String get minePosts => 'My Posts';

  @override
  String get mineCard => 'Card';

  @override
  String get mineSupport => 'Support Center';

  @override
  String mineId(String id) {
    return 'IUQT ID: $id';
  }

  @override
  String mineGenderLine(String gender) {
    return 'Gender: $gender';
  }

  @override
  String get personalTitle => 'Personal Information';

  @override
  String get personalAvatar => 'Avatar';

  @override
  String get personalName => 'Name';

  @override
  String get personalArea => 'Area';

  @override
  String get personalNoAddress => 'No Address';

  @override
  String get personalPhone => 'Phone Number';

  @override
  String get personalUserId => 'IUQT ID';

  @override
  String get personalQr => 'My QR Code';

  @override
  String get personalSign => 'Sign';

  @override
  String get personalSignEmpty => 'Not set';

  @override
  String get profilePhotoCamera => 'Camera';

  @override
  String get profilePhotoGallery => 'Gallery';

  @override
  String get photoUpdated => 'Photo updated';

  @override
  String get settingsSecurity => 'Account Security';

  @override
  String get settingsMyInfo => 'My Information & Authorizations';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsFriendsPermissions => 'Friends Permissions';

  @override
  String get settingsStorage => 'Storage';

  @override
  String get settingsMore => 'More';

  @override
  String get settingsFeatures => 'Features';

  @override
  String get settingsChats => 'Chats';

  @override
  String get settingsCalls => 'Audio & Video Call';

  @override
  String get settingsChatHistory => 'Chat History Management';

  @override
  String get settingsOtherFeatures => 'Other Features';

  @override
  String get settingsHelp => 'Help & About';

  @override
  String get settingsFeedback => 'Help & Feedback';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsSwitchAccount => 'Switch Account';

  @override
  String get settingsSearch => 'Search';

  @override
  String get sessionReplaced =>
      'This account was signed in on another device. Sign in again to continue.';

  @override
  String get chatClearCache => 'Clear cache';

  @override
  String get chatClearCacheBody =>
      'This removes downloaded photos, videos, and voice notes from this phone. Messages stay, and files can be downloaded again.';

  @override
  String get chatClearCacheDone => 'Downloaded files were cleared.';

  @override
  String get chatForward => 'Forward';

  @override
  String get chatForwarded => 'Forwarded';

  @override
  String get chatForwardedMany => 'Forwarded many times';

  @override
  String get chatForwardLimit =>
      'Choose up to 20 messages that are still available.';

  @override
  String get chatPin24h => 'Pin for 24 hours';

  @override
  String get chatPin7d => 'Pin for 7 days';

  @override
  String get chatPin30d => 'Pin for 30 days';

  @override
  String get chatMultiSelect => 'Select';

  @override
  String get chatPinLimit => 'You can pin up to 3 messages.';

  @override
  String get chatShareContact => 'Share contact';

  @override
  String get chatShareConfirm => 'Share this contact?';

  @override
  String get chatContactCard => 'Contact';

  @override
  String get chatAddFriend => 'Add friend';

  @override
  String get chatMessageContact => 'Message';

  @override
  String get chatMyContact => 'My contact';

  @override
  String get chatNickname => 'Alias';

  @override
  String get chatNicknameHint => 'Only you can see this name';

  @override
  String get chatNicknameSaved => 'Alias saved';

  @override
  String get chatNicknameCleared => 'Alias cleared';

  @override
  String get chatAliasTooLong => 'Alias can be at most 50 characters';

  @override
  String chatEventYouAdded(String names) {
    return 'You added $names';
  }

  @override
  String chatEventAdded(String actor, String names) {
    return '$actor added $names';
  }

  @override
  String chatEventAddedYou(String actor) {
    return '$actor added you';
  }

  @override
  String chatEventAddedYouAnd(String actor, String names) {
    return '$actor added you, $names';
  }

  @override
  String get chatEventYouJoined => 'You joined';

  @override
  String chatEventJoined(String name) {
    return '$name joined';
  }

  @override
  String chatEventYouRemoved(String names) {
    return 'You removed $names';
  }

  @override
  String chatEventRemoved(String actor, String names) {
    return '$actor removed $names';
  }

  @override
  String chatEventRemovedYou(String actor) {
    return '$actor removed you';
  }

  @override
  String chatEventRemovedYouAnd(String actor, String names) {
    return '$actor removed you and $names';
  }

  @override
  String chatEventRemovedUnknown(String names) {
    return '$names was removed';
  }

  @override
  String get chatEventYouCreated => 'You created this group';

  @override
  String get chatEventYouLeft => 'You left';

  @override
  String chatEventLeft(String name) {
    return '$name left';
  }

  @override
  String chatEventYouMadeAdmin(String name) {
    return 'You made $name an admin';
  }

  @override
  String chatEventMadeAdmin(String actor, String name) {
    return '$actor made $name an admin';
  }

  @override
  String chatEventMadeYouAdmin(String actor) {
    return '$actor made you an admin';
  }

  @override
  String get chatEventYouAreAdmin => 'You\'re now an admin';

  @override
  String chatEventNowAdmin(String name) {
    return '$name is now an admin';
  }

  @override
  String get chatEventYouDemoted => 'You\'re no longer an admin';

  @override
  String chatEventDemoted(String name) {
    return '$name is no longer an admin';
  }

  @override
  String get chatSearchDate => 'Search by date';

  @override
  String get chatSearchRange => 'Date range';

  @override
  String get chatSearchEmpty => 'No matching messages';

  @override
  String get chatJumpBefore => 'Before';

  @override
  String get chatJumpAfter => 'After';

  @override
  String chatJumpCount(int current, int total) {
    return '$current of $total';
  }

  @override
  String get chatGalleryLinks => 'Links';

  @override
  String get chatPreviewContact => 'Contact';

  @override
  String chatPreviewContactNamed(String name) {
    return 'Contact: $name';
  }

  @override
  String chatDeleteMixed(int eligible, int total) {
    return '$eligible of $total can be deleted for everyone';
  }
}
