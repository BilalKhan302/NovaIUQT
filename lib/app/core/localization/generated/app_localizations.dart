import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
    Locale('zh', 'CN'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'IUQT'**
  String get appTitle;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Private conversations, kept simple.'**
  String get splashTagline;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Talk with people you trust'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In en, this message translates to:
  /// **'IUQT is built around private, one-to-one conversations with the people you choose.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Share photos, video, and voice'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In en, this message translates to:
  /// **'Send a picture, a clip, or a voice note. Files stay protected behind your account.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Your language, your theme'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In en, this message translates to:
  /// **'Switch between English and Simplified Chinese, and choose light, dark, or system appearance, without leaving the screen you are on.'**
  String get onboardingBody3;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get commonSend;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get commonOptional;

  /// No description provided for @commonRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get commonRefresh;

  /// No description provided for @commonOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Some actions will wait until you reconnect.'**
  String get commonOffline;

  /// No description provided for @commonLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get commonLoadMore;

  /// No description provided for @navChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get navChats;

  /// No description provided for @navContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get navContacts;

  /// No description provided for @navMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get navMedia;

  /// No description provided for @navShopping.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get navShopping;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @navDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get navDiscover;

  /// No description provided for @navVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get navVideo;

  /// No description provided for @navMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get navMine;

  /// No description provided for @videoTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get videoTabTitle;

  /// No description provided for @videoTabBody.
  ///
  /// In en, this message translates to:
  /// **'Video is not available yet.'**
  String get videoTabBody;

  /// No description provided for @chatSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search Chats'**
  String get chatSearchHint;

  /// No description provided for @chatTabChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatTabChats;

  /// No description provided for @chatTabGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get chatTabGroups;

  /// No description provided for @chatTabCalls.
  ///
  /// In en, this message translates to:
  /// **'Calls'**
  String get chatTabCalls;

  /// No description provided for @chatCreateGroup.
  ///
  /// In en, this message translates to:
  /// **'Create Group'**
  String get chatCreateGroup;

  /// No description provided for @chatSeen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get chatSeen;

  /// No description provided for @chatNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get chatNow;

  /// No description provided for @chatToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatYesterday;

  /// No description provided for @chatGroupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No groups yet'**
  String get chatGroupsEmpty;

  /// No description provided for @callIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get callIncoming;

  /// No description provided for @callOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get callOutgoing;

  /// No description provided for @callDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get callDeclined;

  /// No description provided for @callBusy.
  ///
  /// In en, this message translates to:
  /// **'The person is on another call.'**
  String get callBusy;

  /// No description provided for @callMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get callMissed;

  /// No description provided for @callHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No calls yet'**
  String get callHistoryEmpty;

  /// No description provided for @callCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get callCompleted;

  /// No description provided for @callCompletedWithDuration.
  ///
  /// In en, this message translates to:
  /// **'Completed ({duration})'**
  String callCompletedWithDuration(String duration);

  /// No description provided for @callCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get callCancelled;

  /// No description provided for @callGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Group call'**
  String get callGroupTitle;

  /// No description provided for @authWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to IUQT'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Use your phone number. We will send a one-time code. There is no password.'**
  String get authWelcomeBody;

  /// No description provided for @authPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get authPhoneLabel;

  /// No description provided for @authCountryCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get authCountryCodeLabel;

  /// No description provided for @authPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'3409086301'**
  String get authPhoneHint;

  /// No description provided for @authCountryCodeHint.
  ///
  /// In en, this message translates to:
  /// **'+92'**
  String get authCountryCodeHint;

  /// No description provided for @authRegister.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authRegister;

  /// No description provided for @authLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authLogin;

  /// No description provided for @authOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get authOtpTitle;

  /// No description provided for @authOtpBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent for {phone}.'**
  String authOtpBody(String phone);

  /// No description provided for @authOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'One-time code'**
  String get authOtpLabel;

  /// No description provided for @authVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get authVerify;

  /// No description provided for @authChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Use a different number'**
  String get authChangeNumber;

  /// No description provided for @authAccountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account created. Enter the login code to open your session.'**
  String get authAccountCreated;

  /// No description provided for @authStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get authStartOver;

  /// No description provided for @validationPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter 7 to 15 digits. Leading zeros are removed.'**
  String get validationPhone;

  /// No description provided for @validationCountryCode.
  ///
  /// In en, this message translates to:
  /// **'Enter a country code such as +92.'**
  String get validationCountryCode;

  /// No description provided for @validationOtp.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get validationOtp;

  /// No description provided for @validationUsername.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 30 characters: lowercase letters, numbers, and underscores.'**
  String get validationUsername;

  /// No description provided for @validationDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Enter a display name.'**
  String get validationDisplayName;

  /// No description provided for @validationEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validationEmail;

  /// No description provided for @validationMessageEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write a message before sending.'**
  String get validationMessageEmpty;

  /// No description provided for @validationMessageTooLong.
  ///
  /// In en, this message translates to:
  /// **'Messages can be at most 5000 characters.'**
  String get validationMessageTooLong;

  /// No description provided for @validationProfileImageUrl.
  ///
  /// In en, this message translates to:
  /// **'Use an HTTPS Cloudinary image URL, or leave this empty.'**
  String get validationProfileImageUrl;

  /// No description provided for @validationDuration.
  ///
  /// In en, this message translates to:
  /// **'Voice notes must be between 1 and 600 seconds.'**
  String get validationDuration;

  /// No description provided for @profileSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your profile'**
  String get profileSetupTitle;

  /// No description provided for @profileSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a username and display name. You can add the rest later.'**
  String get profileSetupBody;

  /// No description provided for @profileUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get profileUsername;

  /// No description provided for @profileDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get profileDisplayName;

  /// No description provided for @profileGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get profileGender;

  /// No description provided for @profileAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get profileAddress;

  /// No description provided for @profileImageUrl.
  ///
  /// In en, this message translates to:
  /// **'Profile image URL'**
  String get profileImageUrl;

  /// No description provided for @profileImageUrlHelp.
  ///
  /// In en, this message translates to:
  /// **'HTTPS Cloudinary URL only. Chat photos use a separate upload.'**
  String get profileImageUrlHelp;

  /// No description provided for @profileCheckUsername.
  ///
  /// In en, this message translates to:
  /// **'Check availability'**
  String get profileCheckUsername;

  /// No description provided for @profileUsernameAvailable.
  ///
  /// In en, this message translates to:
  /// **'This username is available.'**
  String get profileUsernameAvailable;

  /// No description provided for @profileUsernameTaken.
  ///
  /// In en, this message translates to:
  /// **'This username is taken.'**
  String get profileUsernameTaken;

  /// No description provided for @profileUsernameOwn.
  ///
  /// In en, this message translates to:
  /// **'This is already your username.'**
  String get profileUsernameOwn;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get profileSave;

  /// No description provided for @profileGenderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get profileGenderMale;

  /// No description provided for @profileGenderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get profileGenderFemale;

  /// No description provided for @profileGenderNonBinary.
  ///
  /// In en, this message translates to:
  /// **'Non-binary'**
  String get profileGenderNonBinary;

  /// No description provided for @profileGenderPreferNot.
  ///
  /// In en, this message translates to:
  /// **'Prefer not to say'**
  String get profileGenderPreferNot;

  /// No description provided for @profileGenderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get profileGenderOther;

  /// No description provided for @profileGenderNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get profileGenderNone;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEditTitle;

  /// No description provided for @profilePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get profilePhone;

  /// No description provided for @profileEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get profileEmail;

  /// No description provided for @profileEmailMissing.
  ///
  /// In en, this message translates to:
  /// **'No email added'**
  String get profileEmailMissing;

  /// No description provided for @profileEmailUnverified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get profileEmailUnverified;

  /// No description provided for @profileEmailVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get profileEmailVerified;

  /// No description provided for @profileHomeCountry.
  ///
  /// In en, this message translates to:
  /// **'Home country'**
  String get profileHomeCountry;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageChinese.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get settingsLanguageChinese;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get settingsLogout;

  /// No description provided for @settingsLogoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out of this device?'**
  String get settingsLogoutTitle;

  /// No description provided for @settingsLogoutBody.
  ///
  /// In en, this message translates to:
  /// **'This session will be revoked. Other devices stay signed in.'**
  String get settingsLogoutBody;

  /// No description provided for @settingsEmailBind.
  ///
  /// In en, this message translates to:
  /// **'Add email'**
  String get settingsEmailBind;

  /// No description provided for @settingsEmailVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get settingsEmailVerify;

  /// No description provided for @settingsEmailResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get settingsEmailResend;

  /// No description provided for @settingsEmailCode.
  ///
  /// In en, this message translates to:
  /// **'Email code'**
  String get settingsEmailCode;

  /// No description provided for @settingsServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// No description provided for @settingsServerCheck.
  ///
  /// In en, this message translates to:
  /// **'Check connection'**
  String get settingsServerCheck;

  /// No description provided for @settingsServerOnline.
  ///
  /// In en, this message translates to:
  /// **'Server responded: {message}'**
  String settingsServerOnline(String message);

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Find a friend, then start a private chat.'**
  String get chatEmptyBody;

  /// No description provided for @chatCannotMessage.
  ///
  /// In en, this message translates to:
  /// **'You can read this history, but you are no longer friends, so new messages are turned off.'**
  String get chatCannotMessage;

  /// No description provided for @chatTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatTypeMessage;

  /// No description provided for @chatRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get chatRead;

  /// No description provided for @chatDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get chatDelivered;

  /// No description provided for @chatSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get chatSent;

  /// No description provided for @chatAttachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get chatAttachment;

  /// No description provided for @chatPickImage.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPickImage;

  /// No description provided for @chatPickVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get chatPickVideo;

  /// No description provided for @chatPickAudio.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get chatPickAudio;

  /// No description provided for @chatPickCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get chatPickCamera;

  /// No description provided for @chatHoldToRecord.
  ///
  /// In en, this message translates to:
  /// **'Hold to record'**
  String get chatHoldToRecord;

  /// No description provided for @chatReleaseToCancel.
  ///
  /// In en, this message translates to:
  /// **'Release to cancel'**
  String get chatReleaseToCancel;

  /// No description provided for @chatVoiceTooShort.
  ///
  /// In en, this message translates to:
  /// **'Hold a little longer to send a voice note.'**
  String get chatVoiceTooShort;

  /// No description provided for @chatMicPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access to record a voice note.'**
  String get chatMicPermission;

  /// No description provided for @chatUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get chatUploading;

  /// No description provided for @chatSendFailed.
  ///
  /// In en, this message translates to:
  /// **'The message was not sent.'**
  String get chatSendFailed;

  /// No description provided for @chatGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Group chat'**
  String get chatGroupTitle;

  /// No description provided for @chatGroupBody.
  ///
  /// In en, this message translates to:
  /// **'Create a group with friends. Messages, photos, video, and voice notes use the same chat.'**
  String get chatGroupBody;

  /// No description provided for @chatCallsTitle.
  ///
  /// In en, this message translates to:
  /// **'Calls'**
  String get chatCallsTitle;

  /// No description provided for @chatCallsAudioBody.
  ///
  /// In en, this message translates to:
  /// **'Audio calls are not available. The server does not provide a calling API yet.'**
  String get chatCallsAudioBody;

  /// No description provided for @chatCallsVideoBody.
  ///
  /// In en, this message translates to:
  /// **'Video calls are not available. The server does not provide a calling API yet.'**
  String get chatCallsVideoBody;

  /// No description provided for @chatOpenGroup.
  ///
  /// In en, this message translates to:
  /// **'Group chat'**
  String get chatOpenGroup;

  /// No description provided for @chatOpenAudioCall.
  ///
  /// In en, this message translates to:
  /// **'Audio call'**
  String get chatOpenAudioCall;

  /// No description provided for @chatOpenVideoCall.
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get chatOpenVideoCall;

  /// No description provided for @chatMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Members'**
  String chatMemberCount(int count);

  /// No description provided for @chatOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get chatOnline;

  /// No description provided for @chatOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get chatOffline;

  /// No description provided for @chatLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen {time}'**
  String chatLastSeen(String time);

  /// No description provided for @unreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No unread messages} =1{1 unread message} other{{count} unread messages}}'**
  String unreadCount(int count);

  /// No description provided for @chatPreviewImage.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPreviewImage;

  /// No description provided for @chatPreviewVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get chatPreviewVideo;

  /// No description provided for @chatPreviewAudio.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get chatPreviewAudio;

  /// No description provided for @chatLoadNewer.
  ///
  /// In en, this message translates to:
  /// **'Load earlier messages'**
  String get chatLoadNewer;

  /// No description provided for @chatCannotMessageGroup.
  ///
  /// In en, this message translates to:
  /// **'You can read this history, but you can no longer send messages in this group.'**
  String get chatCannotMessageGroup;

  /// No description provided for @chatSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get chatSending;

  /// No description provided for @chatGroupCreate.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get chatGroupCreate;

  /// No description provided for @chatGroupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get chatGroupName;

  /// No description provided for @chatGroupDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get chatGroupDescription;

  /// No description provided for @chatGroupPickFriends.
  ///
  /// In en, this message translates to:
  /// **'Choose friends'**
  String get chatGroupPickFriends;

  /// No description provided for @chatGroupCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get chatGroupCreateAction;

  /// No description provided for @chatGroupNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a group name of 1 to 100 characters.'**
  String get chatGroupNameRequired;

  /// No description provided for @chatGroupInfo.
  ///
  /// In en, this message translates to:
  /// **'Group info'**
  String get chatGroupInfo;

  /// No description provided for @chatInfoPrivate.
  ///
  /// In en, this message translates to:
  /// **'Chat info'**
  String get chatInfoPrivate;

  /// No description provided for @chatGroupNotice.
  ///
  /// In en, this message translates to:
  /// **'Group notice'**
  String get chatGroupNotice;

  /// No description provided for @chatGroupNoticeHint.
  ///
  /// In en, this message translates to:
  /// **'What this group is about'**
  String get chatGroupNoticeHint;

  /// No description provided for @chatGroupQrHint.
  ///
  /// In en, this message translates to:
  /// **'Share a QR code for a quick join'**
  String get chatGroupQrHint;

  /// No description provided for @chatGroupMedia.
  ///
  /// In en, this message translates to:
  /// **'Group media'**
  String get chatGroupMedia;

  /// No description provided for @chatGroupMediaHint.
  ///
  /// In en, this message translates to:
  /// **'Photos, videos and files'**
  String get chatGroupMediaHint;

  /// No description provided for @chatSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'Search chat history'**
  String get chatSearchHistory;

  /// No description provided for @chatSearchHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Find messages in this chat'**
  String get chatSearchHistoryHint;

  /// No description provided for @chatStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage management'**
  String get chatStorage;

  /// No description provided for @chatStorageHint.
  ///
  /// In en, this message translates to:
  /// **'Clear messages saved on this device'**
  String get chatStorageHint;

  /// No description provided for @chatClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get chatClearHistory;

  /// No description provided for @chatClearHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'This removes cached messages on this phone. It does not delete them for other people.'**
  String get chatClearHistoryBody;

  /// No description provided for @chatMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get chatMembers;

  /// No description provided for @chatViewMembers.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get chatViewMembers;

  /// No description provided for @chatSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'Selected: {count}'**
  String chatSelectedCount(int count);

  /// No description provided for @chatAddMembersCount.
  ///
  /// In en, this message translates to:
  /// **'Add members ({count})'**
  String chatAddMembersCount(int count);

  /// No description provided for @chatScanToJoin.
  ///
  /// In en, this message translates to:
  /// **'Scan to join this group'**
  String get chatScanToJoin;

  /// No description provided for @chatScanToAdd.
  ///
  /// In en, this message translates to:
  /// **'Scan to add me'**
  String get chatScanToAdd;

  /// No description provided for @chatGroupIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Group ID: {id}'**
  String chatGroupIdLabel(String id);

  /// No description provided for @chatSaveQr.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get chatSaveQr;

  /// No description provided for @chatQrSaved.
  ///
  /// In en, this message translates to:
  /// **'QR image saved on this device'**
  String get chatQrSaved;

  /// No description provided for @chatGroupLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get chatGroupLeave;

  /// No description provided for @chatGroupAdd.
  ///
  /// In en, this message translates to:
  /// **'Add members'**
  String get chatGroupAdd;

  /// No description provided for @chatGroupRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get chatGroupRemove;

  /// No description provided for @chatGroupMakeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get chatGroupMakeAdmin;

  /// No description provided for @chatGroupMakeMember.
  ///
  /// In en, this message translates to:
  /// **'Make member'**
  String get chatGroupMakeMember;

  /// No description provided for @chatGroupRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get chatGroupRoleAdmin;

  /// No description provided for @chatGroupRoleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get chatGroupRoleMember;

  /// No description provided for @callVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get callVoice;

  /// No description provided for @callVideo.
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get callVideo;

  /// No description provided for @callCalling.
  ///
  /// In en, this message translates to:
  /// **'Calling'**
  String get callCalling;

  /// No description provided for @callRinging.
  ///
  /// In en, this message translates to:
  /// **'Ringing'**
  String get callRinging;

  /// No description provided for @callAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get callAccept;

  /// No description provided for @callDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get callDecline;

  /// No description provided for @callEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get callEnd;

  /// No description provided for @callLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get callLeave;

  /// No description provided for @callMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get callMute;

  /// No description provided for @callSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get callSpeaker;

  /// No description provided for @callCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get callCamera;

  /// No description provided for @callAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get callAdd;

  /// No description provided for @callEnded.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callEnded;

  /// No description provided for @callConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get callConnected;

  /// No description provided for @chatPreviewWithSender.
  ///
  /// In en, this message translates to:
  /// **'{name}: {preview}'**
  String chatPreviewWithSender(String name, String preview);

  /// No description provided for @contactsFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get contactsFriends;

  /// No description provided for @contactsReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get contactsReceived;

  /// No description provided for @contactsSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get contactsSent;

  /// No description provided for @contactsEmptyFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends you add will show up here.'**
  String get contactsEmptyFriends;

  /// No description provided for @contactsEmptyRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests in this list.'**
  String get contactsEmptyRequests;

  /// No description provided for @contactsSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Find people'**
  String get contactsSearchTitle;

  /// No description provided for @contactsSearchUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get contactsSearchUsername;

  /// No description provided for @contactsSearchPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get contactsSearchPhone;

  /// No description provided for @contactsSearchModeUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get contactsSearchModeUsername;

  /// No description provided for @contactsSearchModePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get contactsSearchModePhone;

  /// No description provided for @contactsAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get contactsAddFriend;

  /// No description provided for @contactsAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get contactsAccept;

  /// No description provided for @contactsReject.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get contactsReject;

  /// No description provided for @contactsCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get contactsCancelRequest;

  /// No description provided for @contactsUnfriend.
  ///
  /// In en, this message translates to:
  /// **'Unfriend'**
  String get contactsUnfriend;

  /// No description provided for @contactsUnfriendTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this friend?'**
  String get contactsUnfriendTitle;

  /// No description provided for @contactsUnfriendBody.
  ///
  /// In en, this message translates to:
  /// **'Existing chat history stays readable. You will not be able to send new messages.'**
  String get contactsUnfriendBody;

  /// No description provided for @contactsMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get contactsMessage;

  /// No description provided for @contactsStatusNone.
  ///
  /// In en, this message translates to:
  /// **'Not friends'**
  String get contactsStatusNone;

  /// No description provided for @contactsStatusSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get contactsStatusSent;

  /// No description provided for @contactsStatusReceived.
  ///
  /// In en, this message translates to:
  /// **'Request waiting'**
  String get contactsStatusReceived;

  /// No description provided for @contactsStatusFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get contactsStatusFriends;

  /// No description provided for @contactsIncomingHint.
  ///
  /// In en, this message translates to:
  /// **'This person already sent you a request. Accept it instead of sending another.'**
  String get contactsIncomingHint;

  /// No description provided for @contactsAcceptIncoming.
  ///
  /// In en, this message translates to:
  /// **'Accept request'**
  String get contactsAcceptIncoming;

  /// No description provided for @contactsFriendsSince.
  ///
  /// In en, this message translates to:
  /// **'Friends since {time}'**
  String contactsFriendsSince(String time);

  /// No description provided for @contactsNoUser.
  ///
  /// In en, this message translates to:
  /// **'No one matched that search.'**
  String get contactsNoUser;

  /// No description provided for @mediaEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing uploaded yet'**
  String get mediaEmptyTitle;

  /// No description provided for @mediaEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Photos, videos, and voice notes you upload in this session appear here. The server has no media library list.'**
  String get mediaEmptyBody;

  /// No description provided for @mediaUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get mediaUpload;

  /// No description provided for @mediaPickImage.
  ///
  /// In en, this message translates to:
  /// **'Upload photo'**
  String get mediaPickImage;

  /// No description provided for @mediaPickVideo.
  ///
  /// In en, this message translates to:
  /// **'Upload video'**
  String get mediaPickVideo;

  /// No description provided for @mediaPickAudio.
  ///
  /// In en, this message translates to:
  /// **'Upload audio'**
  String get mediaPickAudio;

  /// No description provided for @mediaUploadSuccess.
  ///
  /// In en, this message translates to:
  /// **'Upload finished.'**
  String get mediaUploadSuccess;

  /// No description provided for @mediaCategoryImage.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get mediaCategoryImage;

  /// No description provided for @mediaCategoryVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get mediaCategoryVideo;

  /// No description provided for @mediaCategoryAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get mediaCategoryAudio;

  /// No description provided for @mediaOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get mediaOpen;

  /// No description provided for @mediaPlaybackTitle.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get mediaPlaybackTitle;

  /// No description provided for @mediaFileSize.
  ///
  /// In en, this message translates to:
  /// **'{size}'**
  String mediaFileSize(String size);

  /// No description provided for @mediaPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing media'**
  String get mediaPreparing;

  /// No description provided for @shoppingUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping is not available'**
  String get shoppingUnavailableTitle;

  /// No description provided for @shoppingUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'The IUQT server does not expose product, cart, checkout, or order APIs. This section is reserved so a shopping module can be added without changing the rest of the app.'**
  String get shoppingUnavailableBody;

  /// No description provided for @errorsNetwork.
  ///
  /// In en, this message translates to:
  /// **'We could not reach the server. Check your connection and try again.'**
  String get errorsNetwork;

  /// No description provided for @errorsTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Try again.'**
  String get errorsTimeout;

  /// No description provided for @errorsUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session is no longer valid. Please sign in again.'**
  String get errorsUnauthorized;

  /// No description provided for @errorsForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to do that.'**
  String get errorsForbidden;

  /// No description provided for @errorsNotFound.
  ///
  /// In en, this message translates to:
  /// **'We could not find that.'**
  String get errorsNotFound;

  /// No description provided for @errorsValidation.
  ///
  /// In en, this message translates to:
  /// **'Some of the information is not valid.'**
  String get errorsValidation;

  /// No description provided for @errorsConflict.
  ///
  /// In en, this message translates to:
  /// **'That action conflicts with the current state.'**
  String get errorsConflict;

  /// No description provided for @errorsTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too large. The limit is 5 MB.'**
  String get errorsTooLarge;

  /// No description provided for @errorsUnsupportedMedia.
  ///
  /// In en, this message translates to:
  /// **'That file type is not supported.'**
  String get errorsUnsupportedMedia;

  /// No description provided for @errorsServer.
  ///
  /// In en, this message translates to:
  /// **'The server could not complete the request.'**
  String get errorsServer;

  /// No description provided for @errorsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorsUnknown;

  /// No description provided for @errorsSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get errorsSessionExpired;

  /// No description provided for @errorsPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission is required to choose that file.'**
  String get errorsPermission;

  /// No description provided for @errorsCancelled.
  ///
  /// In en, this message translates to:
  /// **'The request was cancelled.'**
  String get errorsCancelled;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundTitle;

  /// No description provided for @notFoundBody.
  ///
  /// In en, this message translates to:
  /// **'That screen does not exist.'**
  String get notFoundBody;

  /// No description provided for @notFoundHome.
  ///
  /// In en, this message translates to:
  /// **'Go to chats'**
  String get notFoundHome;

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scanTitle;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at a friend or group code'**
  String get scanHint;

  /// No description provided for @scanInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is not an IUQT friend or group.'**
  String get scanInvalid;

  /// No description provided for @scanUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get scanUnknown;

  /// No description provided for @scanGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get scanGroup;

  /// No description provided for @scanMine.
  ///
  /// In en, this message translates to:
  /// **'This is your code'**
  String get scanMine;

  /// No description provided for @scanAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get scanAddFriend;

  /// No description provided for @scanRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent'**
  String get scanRequestSent;

  /// No description provided for @scanOpenFriend.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get scanOpenFriend;

  /// No description provided for @scanJoin.
  ///
  /// In en, this message translates to:
  /// **'Join group'**
  String get scanJoin;

  /// No description provided for @scanOpenGroup.
  ///
  /// In en, this message translates to:
  /// **'Group info'**
  String get scanOpenGroup;

  /// No description provided for @friendInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get friendInfoTitle;

  /// No description provided for @scanMyCode.
  ///
  /// In en, this message translates to:
  /// **'My QR code'**
  String get scanMyCode;

  /// No description provided for @scanGroupCode.
  ///
  /// In en, this message translates to:
  /// **'Group QR code'**
  String get scanGroupCode;

  /// No description provided for @authWelcomeWord.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get authWelcomeWord;

  /// No description provided for @authBackWord.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get authBackWord;

  /// No description provided for @authCreateWord.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get authCreateWord;

  /// No description provided for @authAccountWord.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get authAccountWord;

  /// No description provided for @authVerificationWord.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get authVerificationWord;

  /// No description provided for @authCodeWord.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get authCodeWord;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered phone number to sign in'**
  String get authLoginSubtitle;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number to get started'**
  String get authRegisterSubtitle;

  /// No description provided for @authOtpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to your phone number'**
  String get authOtpSubtitle;

  /// No description provided for @authContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get authContinue;

  /// No description provided for @authPhoneNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get authPhoneNumberHint;

  /// No description provided for @authSearchCountry.
  ///
  /// In en, this message translates to:
  /// **'Search country'**
  String get authSearchCountry;

  /// No description provided for @authNoCountry.
  ///
  /// In en, this message translates to:
  /// **'No country found'**
  String get authNoCountry;

  /// No description provided for @authTermsLead.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get authTermsLead;

  /// No description provided for @authTermsName.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get authTermsName;

  /// No description provided for @authTermsJoin.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get authTermsJoin;

  /// No description provided for @authPrivacyName.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get authPrivacyName;

  /// No description provided for @authTermsEnd.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get authTermsEnd;

  /// No description provided for @authPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your phone number first.'**
  String get authPhoneRequired;

  /// No description provided for @authPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid phone number.'**
  String get authPhoneInvalid;

  /// No description provided for @authTermsRequired.
  ///
  /// In en, this message translates to:
  /// **'Please accept the Terms of Service and Privacy Policy to continue.'**
  String get authTermsRequired;

  /// No description provided for @authOtpRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the verification code.'**
  String get authOtpRequired;

  /// No description provided for @authOtpIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Please enter the complete 6-digit verification code.'**
  String get authOtpIncomplete;

  /// No description provided for @authResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend Code in'**
  String get authResendIn;

  /// No description provided for @authResendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend Code'**
  String get authResendCode;

  /// No description provided for @authWrongNumber.
  ///
  /// In en, this message translates to:
  /// **'Wrong number?'**
  String get authWrongNumber;

  /// No description provided for @authChangeNumberAction.
  ///
  /// In en, this message translates to:
  /// **'Change Number'**
  String get authChangeNumberAction;

  /// No description provided for @authCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Verification code sent.'**
  String get authCodeSent;

  /// No description provided for @authSwitchToRegister.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authSwitchToRegister;

  /// No description provided for @authSwitchToLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSwitchToLogin;

  /// No description provided for @authLegalSoon.
  ///
  /// In en, this message translates to:
  /// **'This page will be available soon.'**
  String get authLegalSoon;

  /// No description provided for @authNoSession.
  ///
  /// In en, this message translates to:
  /// **'Request a code with your phone number to continue.'**
  String get authNoSession;

  /// No description provided for @authNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get authNoAccount;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccount;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'CN':
            return AppLocalizationsZhCn();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
