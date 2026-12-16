// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'IUQT';

  @override
  String get splashTagline => '私密对话，简单直接。';

  @override
  String get onboardingTitle1 => '只和信任的人交谈';

  @override
  String get onboardingBody1 => 'IUQT 围绕一对一私密对话而设计，由你决定和谁联系。';

  @override
  String get onboardingTitle2 => '分享照片、视频和语音';

  @override
  String get onboardingBody2 => '发送图片、短片或语音。文件受你的账号保护，不会公开访问。';

  @override
  String get onboardingTitle3 => '语言和主题随你切换';

  @override
  String get onboardingBody3 => '可在英语和简体中文之间切换，并选择浅色、深色或跟随系统，无需离开当前页面。';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get onboardingSkip => '跳过';

  @override
  String get onboardingNext => '下一步';

  @override
  String get commonContinue => '继续';

  @override
  String get commonCancel => '取消';

  @override
  String get commonConfirm => '确认';

  @override
  String get commonRetry => '重试';

  @override
  String get commonSave => '保存';

  @override
  String get commonSend => '发送';

  @override
  String get commonSearch => '搜索';

  @override
  String get commonLoading => '正在加载';

  @override
  String get commonBack => '返回';

  @override
  String get commonClose => '关闭';

  @override
  String get commonDone => '完成';

  @override
  String get mediaSaved => '已保存到相册';

  @override
  String get mediaSaveFailed => '无法保存这个文件。';

  @override
  String get commonOk => '好';

  @override
  String get commonDelete => '删除';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonOptional => '选填';

  @override
  String get commonRefresh => '刷新';

  @override
  String get commonOffline => '当前没有网络。恢复连接后才能继续这些操作。';

  @override
  String get commonLoadMore => '加载更多';

  @override
  String get navChats => '聊天';

  @override
  String get navContacts => '联系人';

  @override
  String get navMedia => '媒体';

  @override
  String get navShopping => '购物';

  @override
  String get navProfile => '我的';

  @override
  String get navChat => '聊天';

  @override
  String get navDiscover => '发现';

  @override
  String get navVideo => '视频';

  @override
  String get navMine => '我的';

  @override
  String get videoTabTitle => '视频';

  @override
  String get videoTabBody => '视频功能即将开放。';

  @override
  String get chatSearchHint => '搜索聊天';

  @override
  String get chatTabChats => '聊天';

  @override
  String get chatTabGroups => '群聊';

  @override
  String get chatTabCalls => '通话';

  @override
  String get chatCreateGroup => '创建群聊';

  @override
  String get chatSeen => '已读';

  @override
  String get chatNow => '刚刚';

  @override
  String get chatToday => '今天';

  @override
  String get chatYesterday => '昨天';

  @override
  String get chatGroupsEmpty => '暂无群聊';

  @override
  String get callIncoming => '来电';

  @override
  String get callOutgoing => '去电';

  @override
  String get callDeclined => '已拒绝';

  @override
  String get callBusy => '对方正在通话中。';

  @override
  String get callMissed => '未接';

  @override
  String get callHistoryEmpty => '暂无通话记录';

  @override
  String get callCompleted => '已完成';

  @override
  String callCompletedWithDuration(String duration) {
    return '已完成（$duration）';
  }

  @override
  String get callCancelled => '已取消';

  @override
  String get callGroupTitle => '群组通话';

  @override
  String get authWelcomeTitle => '欢迎使用 IUQT';

  @override
  String get authWelcomeBody => '使用手机号登录。我们会发送一次性验证码，不需要密码。';

  @override
  String get authPhoneLabel => '手机号';

  @override
  String get authCountryCodeLabel => '国家区号';

  @override
  String get authPhoneHint => '3409086301';

  @override
  String get authCountryCodeHint => '+92';

  @override
  String get authRegister => '创建账号';

  @override
  String get authLogin => '登录';

  @override
  String get authOtpTitle => '输入验证码';

  @override
  String authOtpBody(String phone) {
    return '请输入发送至 $phone 的 6 位验证码。';
  }

  @override
  String get authOtpLabel => '一次性验证码';

  @override
  String get authVerify => '验证';

  @override
  String get authChangeNumber => '更换号码';

  @override
  String get authAccountCreated => '账号已创建。请输入登录验证码以开始会话。';

  @override
  String get authStartOver => '重新开始';

  @override
  String get validationPhone => '请输入 7 到 15 位数字，开头的 0 会被去掉。';

  @override
  String get validationCountryCode => '请输入国家区号，例如 +92。';

  @override
  String get validationOtp => '请输入 6 位验证码。';

  @override
  String get validationUsername => '请使用 3 到 30 位小写字母、数字或下划线。';

  @override
  String get validationDisplayName => '请输入显示名称。';

  @override
  String get validationEmail => '请输入有效的邮箱地址。';

  @override
  String get validationMessageEmpty => '发送前请先输入内容。';

  @override
  String get validationMessageTooLong => '消息最多 5000 个字符。';

  @override
  String get validationProfileImageUrl => '请填写 HTTPS 的 Cloudinary 图片地址，或留空。';

  @override
  String get validationDuration => '语音时长需要在 1 到 600 秒之间。';

  @override
  String get profileSetupTitle => '完善个人资料';

  @override
  String get profileSetupBody => '请设置用户名和显示名称，其余信息可以稍后补充。';

  @override
  String get profileUsername => '用户名';

  @override
  String get profileDisplayName => '显示名称';

  @override
  String get profileGender => '性别';

  @override
  String get profileAddress => '地址';

  @override
  String get profileImageUrl => '头像地址';

  @override
  String get profileImageUrlHelp => '仅支持 HTTPS 的 Cloudinary 地址。聊天图片使用单独的上传接口。';

  @override
  String get profileCheckUsername => '检查是否可用';

  @override
  String get profileUsernameAvailable => '这个用户名可以使用。';

  @override
  String get profileUsernameTaken => '这个用户名已被占用。';

  @override
  String get profileUsernameOwn => '这已经是你的用户名。';

  @override
  String get profileSave => '保存资料';

  @override
  String get profileGenderMale => '男';

  @override
  String get profileGenderFemale => '女';

  @override
  String get profileGenderNonBinary => '非二元';

  @override
  String get profileGenderPreferNot => '不愿透露';

  @override
  String get profileGenderOther => '其他';

  @override
  String get profileGenderNone => '未设置';

  @override
  String get profileTitle => '个人资料';

  @override
  String get profileEditTitle => '编辑资料';

  @override
  String get profilePhone => '手机号';

  @override
  String get profileEmail => '邮箱';

  @override
  String get profileEmailMissing => '尚未添加邮箱';

  @override
  String get profileEmailUnverified => '未验证';

  @override
  String get profileEmailVerified => '已验证';

  @override
  String get profileHomeCountry => '所属国家';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsAccount => '账号';

  @override
  String get settingsLogout => '退出登录';

  @override
  String get settingsLogoutTitle => '退出此设备上的登录？';

  @override
  String get settingsLogoutBody => '当前会话会被撤销，其他设备仍保持登录。';

  @override
  String get settingsEmailBind => '添加邮箱';

  @override
  String get settingsEmailVerify => '验证邮箱';

  @override
  String get settingsEmailResend => '重新发送验证码';

  @override
  String get settingsEmailCode => '邮箱验证码';

  @override
  String get settingsServer => '服务器';

  @override
  String get settingsServerCheck => '检查连接';

  @override
  String settingsServerOnline(String message) {
    return '服务器已响应：$message';
  }

  @override
  String get chatEmptyTitle => '还没有会话';

  @override
  String get chatEmptyBody => '找到朋友后即可开始私聊。';

  @override
  String get chatCannotMessage => '你们已不再是好友。历史记录仍可阅读，但不能发送新消息。';

  @override
  String get chatBlockedMine => '你已拉黑对方，好友关系已解除。解除拉黑后需要重新发送好友申请，对方同意后才能发消息。';

  @override
  String get chatBlockedTheirs => '对方已将你拉黑。在对方解除拉黑之前，你无法发消息，也无法添加好友。';

  @override
  String get chatNeedFriend => '你们还不是好友。请发送好友申请，对方同意后才能发消息。';

  @override
  String get chatRequestSentWait => '好友申请已发送。对方同意后才能发消息。';

  @override
  String get chatRequestReceivedWait => '对方请求加你为好友。同意后才能互相发消息。';

  @override
  String get contactsUnblock => '解除拉黑';

  @override
  String get chatTypeMessage => '输入消息';

  @override
  String get chatRead => '已读';

  @override
  String get chatDelivered => '已送达';

  @override
  String get chatSent => '已发送';

  @override
  String get chatAttachment => '附件';

  @override
  String get chatPickImage => '照片';

  @override
  String get chatPickVideo => '视频';

  @override
  String get chatPickDocs => '文档';

  @override
  String get chatPickAudio => '语音';

  @override
  String get chatPickCamera => '拍摄';

  @override
  String get chatHoldToRecord => '按住录音';

  @override
  String get chatReleaseToCancel => '松手取消';

  @override
  String get chatVoiceTooShort => '按住久一点再发送语音。';

  @override
  String get chatMicPermission => '请允许使用麦克风以录制语音。';

  @override
  String get chatUploading => '正在上传';

  @override
  String get chatSendFailed => '消息没有发送成功。';

  @override
  String get chatGroupTitle => '群聊';

  @override
  String get chatGroupBody => '和好友创建群聊。文字、图片、视频和语音都走同一套会话。';

  @override
  String get chatCallsTitle => '通话';

  @override
  String get chatCallsAudioBody => '语音通话暂不可用。服务器尚未提供通话接口。';

  @override
  String get chatCallsVideoBody => '视频通话暂不可用。服务器尚未提供通话接口。';

  @override
  String get chatOpenGroup => '群聊';

  @override
  String get chatOpenAudioCall => '语音通话';

  @override
  String get chatOpenVideoCall => '视频通话';

  @override
  String chatMemberCount(int count) {
    return '$count 位成员';
  }

  @override
  String get chatOnline => '在线';

  @override
  String get chatOffline => '离线';

  @override
  String chatLastSeen(String time) {
    return '上次在线 $time';
  }

  @override
  String unreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条未读消息',
    );
    return '$_temp0';
  }

  @override
  String get chatPreviewImage => '照片';

  @override
  String get chatPreviewVideo => '视频';

  @override
  String get chatPreviewAudio => '语音';

  @override
  String get chatLoadNewer => '加载更早的消息';

  @override
  String get chatCannotMessageGroup => '你可以查看记录，但已不能在这个群里发消息。';

  @override
  String get chatSending => '发送中';

  @override
  String get chatGroupCreate => '新建群聊';

  @override
  String get chatGroupName => '群名称';

  @override
  String get chatGroupDescription => '群简介';

  @override
  String get chatGroupPickFriends => '选择好友';

  @override
  String get chatSelectMembers => '选择成员';

  @override
  String get chatGroupCreateAction => '创建群聊';

  @override
  String get chatGroupNameRequired => '请输入 1 到 100 个字符的群名称。';

  @override
  String get chatGroupInfo => '群资料';

  @override
  String get chatInfoPrivate => '聊天信息';

  @override
  String get chatGroupNotice => '群公告';

  @override
  String get chatGroupNoticeHint => '这个群是做什么的';

  @override
  String get chatGroupQrHint => '分享二维码，方便加入';

  @override
  String get chatGroupMedia => '群文件';

  @override
  String get chatGroupMediaHint => '图片、视频和文件';

  @override
  String get chatPrivateMedia => '聊天媒体';

  @override
  String get chatMediaImages => '图片';

  @override
  String get chatMediaVideos => '视频';

  @override
  String get chatMediaAudios => '音频';

  @override
  String get chatMediaFiles => '文件';

  @override
  String get chatMediaEmpty => '这里还没有内容';

  @override
  String get chatSearchHistory => '搜索聊天记录';

  @override
  String get chatSearchHistoryHint => '在这个聊天里查找消息';

  @override
  String get chatStorage => '存储管理';

  @override
  String get chatStorageHint => '清除保存在这台设备上的消息';

  @override
  String get chatClearHistory => '清除记录';

  @override
  String get chatClearHistoryBody => '这些消息会从你这边消失，包括对方已经读过的。对方仍然保留。之后的新消息仍会显示。';

  @override
  String get chatReply => '回复';

  @override
  String get chatCopy => '复制';

  @override
  String get chatDeleteForMe => '仅为我删除';

  @override
  String get chatDeleteForMeBody => '这条消息只从这台手机删除，对方仍然保留。';

  @override
  String get chatUnpin => '取消置顶';

  @override
  String get chatEdit => '编辑';

  @override
  String get chatEditing => '正在编辑';

  @override
  String get chatEdited => '已编辑';

  @override
  String get chatMessageDeleted => '此消息已删除';

  @override
  String get chatReplyDeleted => '原消息已删除';

  @override
  String get chatDeleteForEveryone => '为所有人删除';

  @override
  String get chatDeleteMessageTitle => '删除消息';

  @override
  String get chatDeleteChoiceBody => '仅为我删除只从你的手机移除。为所有人删除后对方也看不到。';

  @override
  String get chatMembers => '成员';

  @override
  String chatMemberHeading(int count) {
    return '成员 ($count)';
  }

  @override
  String get chatViewMembers => '查看全部成员';

  @override
  String get chatViewFullMembers => '查看全部成员';

  @override
  String get chatShowFewerMembers => '收起';

  @override
  String get chatStickyOnTop => '置顶';

  @override
  String get chatStickyHint => '将此聊天固定在列表顶部';

  @override
  String get chatArchiveHint => '从列表隐藏，搜索后可以打开';

  @override
  String chatSelectedCount(int count) {
    return '已选择 $count';
  }

  @override
  String chatAddMembersCount(int count) {
    return '添加成员 ($count)';
  }

  @override
  String get chatScanToJoin => '扫码加入此群';

  @override
  String get chatScanToAdd => '扫码添加我';

  @override
  String chatGroupIdLabel(String id) {
    return '群 ID：$id';
  }

  @override
  String get chatSaveQr => '保存图片';

  @override
  String get chatQrSaved => '二维码已保存在这台设备上';

  @override
  String get chatGroupLeave => '退出群聊';

  @override
  String get chatGroupAdd => '添加成员';

  @override
  String get chatGroupRemove => '移出';

  @override
  String get chatGroupMakeAdmin => '设为管理员';

  @override
  String get chatGroupMakeMember => '设为成员';

  @override
  String get chatGroupRoleAdmin => '管理员';

  @override
  String get chatGroupRoleMember => '成员';

  @override
  String get callVoice => '语音通话';

  @override
  String get callVideo => '视频通话';

  @override
  String get callCalling => '正在呼叫';

  @override
  String get callRinging => '响铃中';

  @override
  String get callConnecting => '连接中';

  @override
  String get callAddAfterAnswer => '等对方接通后再添加。';

  @override
  String get callShrink => '小窗';

  @override
  String get callAccept => '接听';

  @override
  String get callDecline => '拒绝';

  @override
  String get callMinimize => '最小化';

  @override
  String get callReturn => '返回通话';

  @override
  String get callEnd => '挂断';

  @override
  String get callLeave => '离开';

  @override
  String get callMute => '静音';

  @override
  String get callSpeaker => '扬声器';

  @override
  String get callCamera => '摄像头';

  @override
  String get callFlip => '翻转';

  @override
  String get callAdd => '邀请';

  @override
  String get callAddPeople => '加入通话';

  @override
  String get callAddEmpty => '没有可以加入的人';

  @override
  String get callEnded => '通话已结束';

  @override
  String get callConnected => '已接通';

  @override
  String chatPreviewWithSender(String name, String preview) {
    return '$name：$preview';
  }

  @override
  String get contactsFriends => '好友';

  @override
  String get contactsReceived => '收到的申请';

  @override
  String get contactsSent => '发出的申请';

  @override
  String get contactsEmptyFriends => '添加的好友会显示在这里。';

  @override
  String get contactsEmptyRequests => '这个列表里没有申请。';

  @override
  String get contactsSearchTitle => '查找用户';

  @override
  String get contactsSearchUsername => '用户名';

  @override
  String get contactsSearchPhone => '手机号';

  @override
  String get contactsSearchModeUsername => '用户名';

  @override
  String get contactsSearchModePhone => '手机号';

  @override
  String get contactsAddFriend => '添加好友';

  @override
  String get contactsAccept => '接受';

  @override
  String get contactsReject => '拒绝';

  @override
  String get contactsCancelRequest => '取消申请';

  @override
  String get contactsUnfriend => '解除好友';

  @override
  String get contactsUnfriendTitle => '解除这位好友？';

  @override
  String get contactsUnfriendBody => '已有的聊天记录仍可阅读，但不能再发送新消息。';

  @override
  String get contactsMessage => '发消息';

  @override
  String get contactsStatusNone => '还不是好友';

  @override
  String get contactsStatusSent => '已发送申请';

  @override
  String get contactsStatusReceived => '待处理申请';

  @override
  String get contactsStatusFriends => '已是好友';

  @override
  String get contactsIncomingHint => '对方已经向你发送了申请。请直接接受，不必再次发送。';

  @override
  String get contactsAcceptIncoming => '接受申请';

  @override
  String contactsFriendsSince(String time) {
    return '成为好友于 $time';
  }

  @override
  String get contactsNoUser => '没有找到匹配的用户。';

  @override
  String get mediaEmptyTitle => '还没有上传内容';

  @override
  String get mediaEmptyBody => '本次使用中上传的照片、视频和语音会显示在这里。服务器没有媒体库列表接口。';

  @override
  String get mediaUpload => '上传';

  @override
  String get mediaPickImage => '上传照片';

  @override
  String get mediaPickVideo => '上传视频';

  @override
  String get mediaPickAudio => '上传音频';

  @override
  String get mediaUploadSuccess => '上传完成。';

  @override
  String get mediaCategoryImage => '照片';

  @override
  String get mediaCategoryVideo => '视频';

  @override
  String get mediaCategoryAudio => '音频';

  @override
  String get mediaOpen => '打开';

  @override
  String get mediaPlaybackTitle => '媒体';

  @override
  String mediaFileSize(String size) {
    return '$size';
  }

  @override
  String get mediaPreparing => '正在准备媒体';

  @override
  String get shoppingUnavailableTitle => '购物暂不可用';

  @override
  String get shoppingUnavailableBody =>
      'IUQT 服务器目前没有商品、购物车、结算或订单接口。这里为购物模块预留位置，以后可以单独加入，而不必改动其他模块。';

  @override
  String get errorsNetwork => '无法连接服务器。请检查网络后重试。';

  @override
  String get errorsTimeout => '请求超时，请重试。';

  @override
  String get errorsUnauthorized => '登录状态已失效，请重新登录。';

  @override
  String get errorsForbidden => '你没有权限执行此操作。';

  @override
  String get errorsNotFound => '没有找到相关内容。';

  @override
  String get errorsValidation => '部分信息无效。';

  @override
  String get errorsConflict => '当前状态不允许这个操作。';

  @override
  String get errorsTooLarge => '文件过大，上限为 5 MB。';

  @override
  String get errorsUnsupportedMedia => '不支持这个文件类型。';

  @override
  String get errorsServer => '服务器暂时无法完成请求。';

  @override
  String get errorsUnknown => '出现问题，请重试。';

  @override
  String get errorsSessionExpired => '登录已过期，请重新登录。';

  @override
  String get errorsPermission => '选择文件需要相应权限。';

  @override
  String get errorsCancelled => '请求已取消。';

  @override
  String get notFoundTitle => '找不到页面';

  @override
  String get notFoundBody => '这个页面不存在。';

  @override
  String get notFoundHome => '返回聊天';

  @override
  String get scanTitle => '扫一扫';

  @override
  String get scanHint => '将相机对准好友或群二维码';

  @override
  String get scanInvalid => '这不是 IUQT 的好友或群二维码。';

  @override
  String get scanScannerTitle => '扫一扫';

  @override
  String get scanScannerSubtitle => '扫描二维码，快速打开、聊天或添加';

  @override
  String get scanPosition => '将二维码放入框内';

  @override
  String get scanMyQr => '我的二维码';

  @override
  String get scanAlbum => '相册';

  @override
  String get scanNoQr => '这张图片里没有二维码。';

  @override
  String get authRegistered => '账号已创建，请登录。';

  @override
  String get scanUnknown => '未知';

  @override
  String get scanGroup => '群聊';

  @override
  String get scanMine => '这是你自己的二维码';

  @override
  String get scanAddFriend => '添加好友';

  @override
  String get scanRequestSent => '好友请求已发送';

  @override
  String get scanOpenFriend => '查看资料';

  @override
  String get scanJoin => '加入群聊';

  @override
  String get scanOpenGroup => '群资料';

  @override
  String get friendInfoTitle => '好友';

  @override
  String get scanMyCode => '我的二维码';

  @override
  String get scanGroupCode => '群二维码';

  @override
  String get authWelcomeWord => '欢迎';

  @override
  String get authBackWord => '回来';

  @override
  String get authCreateWord => '创建';

  @override
  String get authAccountWord => '账户';

  @override
  String get authVerificationWord => '验证';

  @override
  String get authCodeWord => '码';

  @override
  String get authLoginSubtitle => '输入已注册的手机号以登录';

  @override
  String get authRegisterSubtitle => '输入手机号开始使用';

  @override
  String get authOtpSubtitle => '输入发送到你手机号的 6 位验证码';

  @override
  String get authContinue => '继续';

  @override
  String get authPhoneNumberHint => '手机号';

  @override
  String get authSearchCountry => '搜索国家';

  @override
  String get authNoCountry => '没有找到国家';

  @override
  String get authTermsLead => '继续即表示你同意我们的';

  @override
  String get authTermsName => '服务条款';

  @override
  String get authTermsJoin => '和';

  @override
  String get authPrivacyName => '隐私政策';

  @override
  String get authTermsEnd => '。';

  @override
  String get authPhoneRequired => '请先输入你的手机号。';

  @override
  String get authPhoneInvalid => '请输入有效的手机号。';

  @override
  String get authTermsRequired => '请先接受服务条款和隐私政策后再继续。';

  @override
  String get authOtpRequired => '请输入验证码。';

  @override
  String get authOtpIncomplete => '请输入完整的 6 位验证码。';

  @override
  String get authResendIn => '重新发送验证码';

  @override
  String get authResendCode => '重新发送验证码';

  @override
  String get authWrongNumber => '号码不对？';

  @override
  String get authChangeNumberAction => '更换号码';

  @override
  String get authCodeSent => '验证码已发送。';

  @override
  String get authSwitchToRegister => '创建账户';

  @override
  String get authSwitchToLogin => '登录';

  @override
  String get authLegalSoon => '此页面即将开放。';

  @override
  String get authNoSession => '请先用手机号获取验证码。';

  @override
  String get authNoAccount => '还没有账户？';

  @override
  String get authHaveAccount => '已有账户？';

  @override
  String get chatPin => '置顶';

  @override
  String get chatArchive => '归档';

  @override
  String get chatUnarchive => '取消归档';

  @override
  String get chatDelete => '删除';

  @override
  String get chatDeleteTitle => '删除此聊天？';

  @override
  String get chatDeleteBody =>
      '这会从你的列表中移除该聊天，并清除此手机上的消息。对方仍保留聊天记录。有新消息时它会重新出现。';

  @override
  String get chatArchived => '已归档';

  @override
  String get chatArchivedEmpty => '没有已归档的聊天';

  @override
  String get chatJoinGroup => '加入群组';

  @override
  String get chatCallEveryone => '呼叫所有人';

  @override
  String get chatCallSelected => '呼叫已选';

  @override
  String callRemoteEnded(String name) {
    return '$name 结束了通话';
  }

  @override
  String callRemoteCancelled(String name) {
    return '$name 取消了通话';
  }

  @override
  String callRemoteDeclined(String name) {
    return '$name 拒绝了通话';
  }

  @override
  String get callRemoteEndedUnknown => '通话已结束';

  @override
  String get chatGroupCreateTitle => '创建群组';

  @override
  String get chatGroupUpdateTitle => '编辑群组';

  @override
  String get chatGroupCreateButton => '创建';

  @override
  String get chatGroupNameHint => '修改群名称';

  @override
  String get chatGroupNoticeRules => '设置群公告或规则';

  @override
  String get chatGroupBackground => '群背景';

  @override
  String get chatGroupBackgroundHint => '选择聊天背景';

  @override
  String get chatGroupAlias => '我在群里的昵称';

  @override
  String get chatGroupAliasHint => '只在本群显示，不会修改你的用户名';

  @override
  String get chatGroupAddMemberTitle => '添加成员';

  @override
  String get chatGroupAddMemberHint => '添加好友到此群';

  @override
  String get contactsGroupChat => '群聊';

  @override
  String get contactsGroupChatHint => '创建群组';

  @override
  String get contactsNewFriends => '新的朋友';

  @override
  String get contactsNewFriendsHint => '添加新朋友';

  @override
  String get contactsFaceToFace => '面对面建群';

  @override
  String get contactsFaceToFaceHint => '和身边的朋友加入群组';

  @override
  String get contactsSearchChats => '搜索';

  @override
  String get contactsRequestsTitle => '好友请求';

  @override
  String get friendInfoProfile => '资料';

  @override
  String get friendInfoProfileHint => '添加别名、电话、标签、备注';

  @override
  String get friendInfoMoments => '朋友圈';

  @override
  String get friendInfoSendMessage => '发消息';

  @override
  String get friendInfoVideoCall => '视频通话';

  @override
  String get friendInfoVoiceCall => '语音通话';

  @override
  String friendInfoId(String id) {
    return 'ID: $id';
  }

  @override
  String friendInfoRegion(String region) {
    return '地区: $region';
  }

  @override
  String get friendInfoRegionUnknown => '未知';

  @override
  String get contactsAddTitle => '添加联系人';

  @override
  String get contactsSearchAccount => '账号/手机号';

  @override
  String get contactsScanQr => '扫描二维码';

  @override
  String get contactsScanQrHint => '扫描好友的二维码';

  @override
  String get contactsMobile => '手机通讯录';

  @override
  String get contactsMobileHint => '从手机添加';

  @override
  String contactsMyId(String id) {
    return '我的 IUQT ID: $id';
  }

  @override
  String get contactsBlockUser => '拉黑';

  @override
  String get contactsBlockReport => '拉黑并举报';

  @override
  String get contactsActionUnavailable => '拉黑和举报暂不可用';

  @override
  String get featureNotReady => '暂未开放。';

  @override
  String get discoverCircleTitle => '我的好友圈';

  @override
  String get discoverCircleBody => '发现新朋友';

  @override
  String get discoverWorldTitle => '全球社区';

  @override
  String get discoverWorldBody => '与世界连接';

  @override
  String get discoverMediaTitle => '我的自媒体';

  @override
  String get discoverMediaBody => '查看你的内容';

  @override
  String get discoverBottleTitle => '漂流瓶';

  @override
  String get discoverBottleBody => '发现有趣内容';

  @override
  String get discoverGameTitle => '游戏';

  @override
  String get discoverGameBody => '玩有趣的游戏';

  @override
  String get discoverToolsTitle => '工具箱';

  @override
  String get discoverToolsBody => '更多实用工具';

  @override
  String get discoverShop => '商店';

  @override
  String get discoverMallTitle => 'IU 商城';

  @override
  String get discoverMallBody => '选购你喜欢的商品';

  @override
  String get mineTheme => '主题';

  @override
  String get mineThemeBody => '切换浅色和深色模式';

  @override
  String get mineDiamonds => '钻石';

  @override
  String get minePosts => '我的动态';

  @override
  String get mineCard => '卡包';

  @override
  String get mineSupport => '客服中心';

  @override
  String mineId(String id) {
    return 'IUQT ID: $id';
  }

  @override
  String mineGenderLine(String gender) {
    return '性别: $gender';
  }

  @override
  String get personalTitle => '个人信息';

  @override
  String get personalAvatar => '头像';

  @override
  String get personalName => '名字';

  @override
  String get personalArea => '地区';

  @override
  String get personalNoAddress => '暂无地址';

  @override
  String get personalPhone => '手机号';

  @override
  String get personalUserId => 'IUQT ID';

  @override
  String get personalQr => '我的二维码';

  @override
  String get personalSign => '签名';

  @override
  String get personalSignEmpty => '未设置';

  @override
  String get profilePhotoCamera => '拍照';

  @override
  String get profilePhotoGallery => '相册';

  @override
  String get photoUpdated => '头像已更新';

  @override
  String get settingsSecurity => '账号安全';

  @override
  String get settingsMyInfo => '我的信息与授权';

  @override
  String get settingsGeneral => '通用';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsFriendsPermissions => '朋友权限';

  @override
  String get settingsStorage => '存储空间';

  @override
  String get settingsMore => '更多';

  @override
  String get settingsFeatures => '功能';

  @override
  String get settingsChats => '聊天';

  @override
  String get settingsCalls => '语音与视频通话';

  @override
  String get settingsChatHistory => '聊天记录管理';

  @override
  String get settingsOtherFeatures => '其他功能';

  @override
  String get settingsHelp => '帮助与关于';

  @override
  String get settingsFeedback => '帮助与反馈';

  @override
  String get settingsAbout => '关于';

  @override
  String settingsVersion(String version) {
    return '版本 $version';
  }

  @override
  String get settingsSwitchAccount => '切换账号';

  @override
  String get settingsSearch => '搜索';

  @override
  String get sessionReplaced => '此账号已在其他设备登录。请重新登录以继续。';

  @override
  String get chatClearCache => '清除缓存';

  @override
  String get chatClearCacheBody => '这会删除此手机上下载的图片、视频和语音。消息会保留，文件可以重新下载。';

  @override
  String get chatClearCacheDone => '已清除下载的文件。';

  @override
  String get chatForward => '转发';

  @override
  String get chatForwarded => '已转发';

  @override
  String get chatForwardedMany => '转发多次';

  @override
  String get chatForwardLimit => '最多选择 20 条仍可转发的消息。';

  @override
  String get chatPin24h => '置顶 24 小时';

  @override
  String get chatPin7d => '置顶 7 天';

  @override
  String get chatPin30d => '置顶 30 天';

  @override
  String get chatMultiSelect => '多选';

  @override
  String get chatPinLimit => '最多只能置顶 3 条消息。';

  @override
  String get chatShareContact => '分享联系人';

  @override
  String get chatShareConfirm => '分享这个联系人？';

  @override
  String get chatContactCard => '联系人';

  @override
  String get chatAddFriend => '添加好友';

  @override
  String get chatMessageContact => '发消息';

  @override
  String get chatMyContact => '我的名片';

  @override
  String get chatNickname => '备注';

  @override
  String get chatNicknameHint => '只有你能看到这个名字';

  @override
  String get chatNicknameSaved => '备注已保存';

  @override
  String get chatNicknameCleared => '备注已清除';

  @override
  String get chatAliasTooLong => '备注最多 50 个字符';

  @override
  String chatEventYouAdded(String names) {
    return '你添加了 $names';
  }

  @override
  String chatEventAdded(String actor, String names) {
    return '$actor 添加了 $names';
  }

  @override
  String chatEventAddedYou(String actor) {
    return '$actor 添加了你';
  }

  @override
  String chatEventAddedYouAnd(String actor, String names) {
    return '$actor 添加了你和 $names';
  }

  @override
  String get chatEventYouJoined => '你加入了群聊';

  @override
  String chatEventJoined(String name) {
    return '$name 加入了群聊';
  }

  @override
  String chatEventYouRemoved(String names) {
    return '你将 $names 移出了群聊';
  }

  @override
  String chatEventRemoved(String actor, String names) {
    return '$actor 将 $names 移出了群聊';
  }

  @override
  String chatEventRemovedYou(String actor) {
    return '$actor 将你移出了群聊';
  }

  @override
  String chatEventRemovedYouAnd(String actor, String names) {
    return '$actor 将你和 $names 移出了群聊';
  }

  @override
  String chatEventRemovedUnknown(String names) {
    return '$names 已被移出群聊';
  }

  @override
  String get chatEventYouCreated => '你创建了群聊';

  @override
  String get chatEventYouLeft => '你退出了群聊';

  @override
  String chatEventLeft(String name) {
    return '$name 退出了群聊';
  }

  @override
  String chatEventYouMadeAdmin(String name) {
    return '你将 $name 设为管理员';
  }

  @override
  String chatEventMadeAdmin(String actor, String name) {
    return '$actor 将 $name 设为管理员';
  }

  @override
  String chatEventMadeYouAdmin(String actor) {
    return '$actor 将你设为管理员';
  }

  @override
  String get chatEventYouAreAdmin => '你已成为管理员';

  @override
  String chatEventNowAdmin(String name) {
    return '$name 已成为管理员';
  }

  @override
  String get chatEventYouDemoted => '你不再是管理员';

  @override
  String chatEventDemoted(String name) {
    return '$name 不再是管理员';
  }

  @override
  String get chatSearchDate => '按日期搜索';

  @override
  String get chatSearchRange => '日期范围';

  @override
  String get chatSearchEmpty => '没有匹配的消息';

  @override
  String get chatJumpBefore => '之前';

  @override
  String get chatJumpAfter => '之后';

  @override
  String chatJumpCount(int current, int total) {
    return '$current/$total';
  }

  @override
  String get chatGalleryLinks => '链接';

  @override
  String get chatPreviewContact => '联系人';

  @override
  String chatPreviewContactNamed(String name) {
    return '联系人：$name';
  }

  @override
  String chatDeleteMixed(int eligible, int total) {
    return '$total 条中有 $eligible 条可以为所有人删除';
  }
}

/// The translations for Chinese, as used in China (`zh_CN`).
class AppLocalizationsZhCn extends AppLocalizationsZh {
  AppLocalizationsZhCn() : super('zh_CN');

  @override
  String get appTitle => 'IUQT';

  @override
  String get splashTagline => '私密对话，简单直接。';

  @override
  String get onboardingTitle1 => '只和信任的人交谈';

  @override
  String get onboardingBody1 => 'IUQT 围绕一对一私密对话而设计，由你决定和谁联系。';

  @override
  String get onboardingTitle2 => '分享照片、视频和语音';

  @override
  String get onboardingBody2 => '发送图片、短片或语音。文件受你的账号保护，不会公开访问。';

  @override
  String get onboardingTitle3 => '语言和主题随你切换';

  @override
  String get onboardingBody3 => '可在英语和简体中文之间切换，并选择浅色、深色或跟随系统，无需离开当前页面。';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get onboardingSkip => '跳过';

  @override
  String get onboardingNext => '下一步';

  @override
  String get commonContinue => '继续';

  @override
  String get commonCancel => '取消';

  @override
  String get commonConfirm => '确认';

  @override
  String get commonRetry => '重试';

  @override
  String get commonSave => '保存';

  @override
  String get commonSend => '发送';

  @override
  String get commonSearch => '搜索';

  @override
  String get commonLoading => '正在加载';

  @override
  String get commonBack => '返回';

  @override
  String get commonClose => '关闭';

  @override
  String get commonDone => '完成';

  @override
  String get mediaSaved => '已保存到相册';

  @override
  String get mediaSaveFailed => '无法保存这个文件。';

  @override
  String get commonOk => '好';

  @override
  String get commonDelete => '删除';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonOptional => '选填';

  @override
  String get commonRefresh => '刷新';

  @override
  String get commonOffline => '当前没有网络。恢复连接后才能继续这些操作。';

  @override
  String get commonLoadMore => '加载更多';

  @override
  String get navChats => '聊天';

  @override
  String get navContacts => '联系人';

  @override
  String get navMedia => '媒体';

  @override
  String get navShopping => '购物';

  @override
  String get navProfile => '我的';

  @override
  String get navChat => '聊天';

  @override
  String get navDiscover => '发现';

  @override
  String get navVideo => '视频';

  @override
  String get navMine => '我的';

  @override
  String get videoTabTitle => '视频';

  @override
  String get videoTabBody => '视频功能即将开放。';

  @override
  String get chatSearchHint => '搜索聊天';

  @override
  String get chatTabChats => '聊天';

  @override
  String get chatTabGroups => '群聊';

  @override
  String get chatTabCalls => '通话';

  @override
  String get chatCreateGroup => '创建群聊';

  @override
  String get chatSeen => '已读';

  @override
  String get chatNow => '刚刚';

  @override
  String get chatToday => '今天';

  @override
  String get chatYesterday => '昨天';

  @override
  String get chatGroupsEmpty => '暂无群聊';

  @override
  String get callIncoming => '来电';

  @override
  String get callOutgoing => '去电';

  @override
  String get callDeclined => '已拒绝';

  @override
  String get callBusy => '对方正在通话中。';

  @override
  String get callMissed => '未接';

  @override
  String get callHistoryEmpty => '暂无通话记录';

  @override
  String get callCompleted => '已完成';

  @override
  String callCompletedWithDuration(String duration) {
    return '已完成（$duration）';
  }

  @override
  String get callCancelled => '已取消';

  @override
  String get callGroupTitle => '群组通话';

  @override
  String get authWelcomeTitle => '欢迎使用 IUQT';

  @override
  String get authWelcomeBody => '使用手机号登录。我们会发送一次性验证码，不需要密码。';

  @override
  String get authPhoneLabel => '手机号';

  @override
  String get authCountryCodeLabel => '国家区号';

  @override
  String get authPhoneHint => '3409086301';

  @override
  String get authCountryCodeHint => '+92';

  @override
  String get authRegister => '创建账号';

  @override
  String get authLogin => '登录';

  @override
  String get authOtpTitle => '输入验证码';

  @override
  String authOtpBody(String phone) {
    return '请输入发送至 $phone 的 6 位验证码。';
  }

  @override
  String get authOtpLabel => '一次性验证码';

  @override
  String get authVerify => '验证';

  @override
  String get authChangeNumber => '更换号码';

  @override
  String get authAccountCreated => '账号已创建。请输入登录验证码以开始会话。';

  @override
  String get authStartOver => '重新开始';

  @override
  String get validationPhone => '请输入 7 到 15 位数字，开头的 0 会被去掉。';

  @override
  String get validationCountryCode => '请输入国家区号，例如 +92。';

  @override
  String get validationOtp => '请输入 6 位验证码。';

  @override
  String get validationUsername => '请使用 3 到 30 位小写字母、数字或下划线。';

  @override
  String get validationDisplayName => '请输入显示名称。';

  @override
  String get validationEmail => '请输入有效的邮箱地址。';

  @override
  String get validationMessageEmpty => '发送前请先输入内容。';

  @override
  String get validationMessageTooLong => '消息最多 5000 个字符。';

  @override
  String get validationProfileImageUrl => '请填写 HTTPS 的 Cloudinary 图片地址，或留空。';

  @override
  String get validationDuration => '语音时长需要在 1 到 600 秒之间。';

  @override
  String get profileSetupTitle => '完善个人资料';

  @override
  String get profileSetupBody => '请设置用户名和显示名称，其余信息可以稍后补充。';

  @override
  String get profileUsername => '用户名';

  @override
  String get profileDisplayName => '显示名称';

  @override
  String get profileGender => '性别';

  @override
  String get profileAddress => '地址';

  @override
  String get profileImageUrl => '头像地址';

  @override
  String get profileImageUrlHelp => '仅支持 HTTPS 的 Cloudinary 地址。聊天图片使用单独的上传接口。';

  @override
  String get profileCheckUsername => '检查是否可用';

  @override
  String get profileUsernameAvailable => '这个用户名可以使用。';

  @override
  String get profileUsernameTaken => '这个用户名已被占用。';

  @override
  String get profileUsernameOwn => '这已经是你的用户名。';

  @override
  String get profileSave => '保存资料';

  @override
  String get profileGenderMale => '男';

  @override
  String get profileGenderFemale => '女';

  @override
  String get profileGenderNonBinary => '非二元';

  @override
  String get profileGenderPreferNot => '不愿透露';

  @override
  String get profileGenderOther => '其他';

  @override
  String get profileGenderNone => '未设置';

  @override
  String get profileTitle => '个人资料';

  @override
  String get profileEditTitle => '编辑资料';

  @override
  String get profilePhone => '手机号';

  @override
  String get profileEmail => '邮箱';

  @override
  String get profileEmailMissing => '尚未添加邮箱';

  @override
  String get profileEmailUnverified => '未验证';

  @override
  String get profileEmailVerified => '已验证';

  @override
  String get profileHomeCountry => '所属国家';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsAccount => '账号';

  @override
  String get settingsLogout => '退出登录';

  @override
  String get settingsLogoutTitle => '退出此设备上的登录？';

  @override
  String get settingsLogoutBody => '当前会话会被撤销，其他设备仍保持登录。';

  @override
  String get settingsEmailBind => '添加邮箱';

  @override
  String get settingsEmailVerify => '验证邮箱';

  @override
  String get settingsEmailResend => '重新发送验证码';

  @override
  String get settingsEmailCode => '邮箱验证码';

  @override
  String get settingsServer => '服务器';

  @override
  String get settingsServerCheck => '检查连接';

  @override
  String settingsServerOnline(String message) {
    return '服务器已响应：$message';
  }

  @override
  String get chatEmptyTitle => '还没有会话';

  @override
  String get chatEmptyBody => '找到朋友后即可开始私聊。';

  @override
  String get chatCannotMessage => '你们已不再是好友。历史记录仍可阅读，但不能发送新消息。';

  @override
  String get chatBlockedMine => '你已拉黑对方，好友关系已解除。解除拉黑后需要重新发送好友申请，对方同意后才能发消息。';

  @override
  String get chatBlockedTheirs => '对方已将你拉黑。在对方解除拉黑之前，你无法发消息，也无法添加好友。';

  @override
  String get chatNeedFriend => '你们还不是好友。请发送好友申请，对方同意后才能发消息。';

  @override
  String get chatRequestSentWait => '好友申请已发送。对方同意后才能发消息。';

  @override
  String get chatRequestReceivedWait => '对方请求加你为好友。同意后才能互相发消息。';

  @override
  String get contactsUnblock => '解除拉黑';

  @override
  String get chatTypeMessage => '输入消息';

  @override
  String get chatRead => '已读';

  @override
  String get chatDelivered => '已送达';

  @override
  String get chatSent => '已发送';

  @override
  String get chatAttachment => '附件';

  @override
  String get chatPickImage => '照片';

  @override
  String get chatPickVideo => '视频';

  @override
  String get chatPickDocs => '文档';

  @override
  String get chatPickAudio => '语音';

  @override
  String get chatPickCamera => '拍摄';

  @override
  String get chatHoldToRecord => '按住录音';

  @override
  String get chatReleaseToCancel => '松手取消';

  @override
  String get chatVoiceTooShort => '按住久一点再发送语音。';

  @override
  String get chatMicPermission => '请允许使用麦克风以录制语音。';

  @override
  String get chatUploading => '正在上传';

  @override
  String get chatSendFailed => '消息没有发送成功。';

  @override
  String get chatGroupTitle => '群聊';

  @override
  String get chatGroupBody => '和好友创建群聊。文字、图片、视频和语音都走同一套会话。';

  @override
  String get chatCallsTitle => '通话';

  @override
  String get chatCallsAudioBody => '语音通话暂不可用。服务器尚未提供通话接口。';

  @override
  String get chatCallsVideoBody => '视频通话暂不可用。服务器尚未提供通话接口。';

  @override
  String get chatOpenGroup => '群聊';

  @override
  String get chatOpenAudioCall => '语音通话';

  @override
  String get chatOpenVideoCall => '视频通话';

  @override
  String chatMemberCount(int count) {
    return '$count 位成员';
  }

  @override
  String get chatOnline => '在线';

  @override
  String get chatOffline => '离线';

  @override
  String chatLastSeen(String time) {
    return '上次在线 $time';
  }

  @override
  String unreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条未读消息',
    );
    return '$_temp0';
  }

  @override
  String get chatPreviewImage => '照片';

  @override
  String get chatPreviewVideo => '视频';

  @override
  String get chatPreviewAudio => '语音';

  @override
  String get chatLoadNewer => '加载更早的消息';

  @override
  String get chatCannotMessageGroup => '你可以查看记录，但已不能在这个群里发消息。';

  @override
  String get chatSending => '发送中';

  @override
  String get chatGroupCreate => '新建群聊';

  @override
  String get chatGroupName => '群名称';

  @override
  String get chatGroupDescription => '群简介';

  @override
  String get chatGroupPickFriends => '选择好友';

  @override
  String get chatSelectMembers => '选择成员';

  @override
  String get chatGroupCreateAction => '创建群聊';

  @override
  String get chatGroupNameRequired => '请输入 1 到 100 个字符的群名称。';

  @override
  String get chatGroupInfo => '群资料';

  @override
  String get chatInfoPrivate => '聊天信息';

  @override
  String get chatGroupNotice => '群公告';

  @override
  String get chatGroupNoticeHint => '这个群是做什么的';

  @override
  String get chatGroupQrHint => '分享二维码，方便加入';

  @override
  String get chatGroupMedia => '群文件';

  @override
  String get chatGroupMediaHint => '图片、视频和文件';

  @override
  String get chatPrivateMedia => '聊天媒体';

  @override
  String get chatMediaImages => '图片';

  @override
  String get chatMediaVideos => '视频';

  @override
  String get chatMediaAudios => '音频';

  @override
  String get chatMediaFiles => '文件';

  @override
  String get chatMediaEmpty => '这里还没有内容';

  @override
  String get chatSearchHistory => '搜索聊天记录';

  @override
  String get chatSearchHistoryHint => '在这个聊天里查找消息';

  @override
  String get chatStorage => '存储管理';

  @override
  String get chatStorageHint => '清除保存在这台设备上的消息';

  @override
  String get chatClearHistory => '清除记录';

  @override
  String get chatClearHistoryBody => '这些消息会从你这边消失，包括对方已经读过的。对方仍然保留。之后的新消息仍会显示。';

  @override
  String get chatReply => '回复';

  @override
  String get chatCopy => '复制';

  @override
  String get chatDeleteForMe => '仅为我删除';

  @override
  String get chatDeleteForMeBody => '这条消息只从这台手机删除，对方仍然保留。';

  @override
  String get chatUnpin => '取消置顶';

  @override
  String get chatEdit => '编辑';

  @override
  String get chatEditing => '正在编辑';

  @override
  String get chatEdited => '已编辑';

  @override
  String get chatMessageDeleted => '此消息已删除';

  @override
  String get chatReplyDeleted => '原消息已删除';

  @override
  String get chatDeleteForEveryone => '为所有人删除';

  @override
  String get chatDeleteMessageTitle => '删除消息';

  @override
  String get chatDeleteChoiceBody => '仅为我删除只从你的手机移除。为所有人删除后对方也看不到。';

  @override
  String get chatMembers => '成员';

  @override
  String chatMemberHeading(int count) {
    return '成员 ($count)';
  }

  @override
  String get chatViewMembers => '查看全部成员';

  @override
  String get chatViewFullMembers => '查看全部成员';

  @override
  String get chatShowFewerMembers => '收起';

  @override
  String get chatStickyOnTop => '置顶';

  @override
  String get chatStickyHint => '将此聊天固定在列表顶部';

  @override
  String get chatArchiveHint => '从列表隐藏，搜索后可以打开';

  @override
  String chatSelectedCount(int count) {
    return '已选择 $count';
  }

  @override
  String chatAddMembersCount(int count) {
    return '添加成员 ($count)';
  }

  @override
  String get chatScanToJoin => '扫码加入此群';

  @override
  String get chatScanToAdd => '扫码添加我';

  @override
  String chatGroupIdLabel(String id) {
    return '群 ID：$id';
  }

  @override
  String get chatSaveQr => '保存图片';

  @override
  String get chatQrSaved => '二维码已保存在这台设备上';

  @override
  String get chatGroupLeave => '退出群聊';

  @override
  String get chatGroupAdd => '添加成员';

  @override
  String get chatGroupRemove => '移出';

  @override
  String get chatGroupMakeAdmin => '设为管理员';

  @override
  String get chatGroupMakeMember => '设为成员';

  @override
  String get chatGroupRoleAdmin => '管理员';

  @override
  String get chatGroupRoleMember => '成员';

  @override
  String get callVoice => '语音通话';

  @override
  String get callVideo => '视频通话';

  @override
  String get callCalling => '正在呼叫';

  @override
  String get callRinging => '响铃中';

  @override
  String get callConnecting => '连接中';

  @override
  String get callAddAfterAnswer => '等对方接通后再添加。';

  @override
  String get callShrink => '小窗';

  @override
  String get callAccept => '接听';

  @override
  String get callDecline => '拒绝';

  @override
  String get callMinimize => '最小化';

  @override
  String get callReturn => '返回通话';

  @override
  String get callEnd => '挂断';

  @override
  String get callLeave => '离开';

  @override
  String get callMute => '静音';

  @override
  String get callSpeaker => '扬声器';

  @override
  String get callCamera => '摄像头';

  @override
  String get callFlip => '翻转';

  @override
  String get callAdd => '邀请';

  @override
  String get callAddPeople => '加入通话';

  @override
  String get callAddEmpty => '没有可以加入的人';

  @override
  String get callEnded => '通话已结束';

  @override
  String get callConnected => '已接通';

  @override
  String chatPreviewWithSender(String name, String preview) {
    return '$name：$preview';
  }

  @override
  String get contactsFriends => '好友';

  @override
  String get contactsReceived => '收到的申请';

  @override
  String get contactsSent => '发出的申请';

  @override
  String get contactsEmptyFriends => '添加的好友会显示在这里。';

  @override
  String get contactsEmptyRequests => '这个列表里没有申请。';

  @override
  String get contactsSearchTitle => '查找用户';

  @override
  String get contactsSearchUsername => '用户名';

  @override
  String get contactsSearchPhone => '手机号';

  @override
  String get contactsSearchModeUsername => '用户名';

  @override
  String get contactsSearchModePhone => '手机号';

  @override
  String get contactsAddFriend => '添加好友';

  @override
  String get contactsAccept => '接受';

  @override
  String get contactsReject => '拒绝';

  @override
  String get contactsCancelRequest => '取消申请';

  @override
  String get contactsUnfriend => '解除好友';

  @override
  String get contactsUnfriendTitle => '解除这位好友？';

  @override
  String get contactsUnfriendBody => '已有的聊天记录仍可阅读，但不能再发送新消息。';

  @override
  String get contactsMessage => '发消息';

  @override
  String get contactsStatusNone => '还不是好友';

  @override
  String get contactsStatusSent => '已发送申请';

  @override
  String get contactsStatusReceived => '待处理申请';

  @override
  String get contactsStatusFriends => '已是好友';

  @override
  String get contactsIncomingHint => '对方已经向你发送了申请。请直接接受，不必再次发送。';

  @override
  String get contactsAcceptIncoming => '接受申请';

  @override
  String contactsFriendsSince(String time) {
    return '成为好友于 $time';
  }

  @override
  String get contactsNoUser => '没有找到匹配的用户。';

  @override
  String get mediaEmptyTitle => '还没有上传内容';

  @override
  String get mediaEmptyBody => '本次使用中上传的照片、视频和语音会显示在这里。服务器没有媒体库列表接口。';

  @override
  String get mediaUpload => '上传';

  @override
  String get mediaPickImage => '上传照片';

  @override
  String get mediaPickVideo => '上传视频';

  @override
  String get mediaPickAudio => '上传音频';

  @override
  String get mediaUploadSuccess => '上传完成。';

  @override
  String get mediaCategoryImage => '照片';

  @override
  String get mediaCategoryVideo => '视频';

  @override
  String get mediaCategoryAudio => '音频';

  @override
  String get mediaOpen => '打开';

  @override
  String get mediaPlaybackTitle => '媒体';

  @override
  String mediaFileSize(String size) {
    return '$size';
  }

  @override
  String get mediaPreparing => '正在准备媒体';

  @override
  String get shoppingUnavailableTitle => '购物暂不可用';

  @override
  String get shoppingUnavailableBody =>
      'IUQT 服务器目前没有商品、购物车、结算或订单接口。这里为购物模块预留位置，以后可以单独加入，而不必改动其他模块。';

  @override
  String get errorsNetwork => '无法连接服务器。请检查网络后重试。';

  @override
  String get errorsTimeout => '请求超时，请重试。';

  @override
  String get errorsUnauthorized => '登录状态已失效，请重新登录。';

  @override
  String get errorsForbidden => '你没有权限执行此操作。';

  @override
  String get errorsNotFound => '没有找到相关内容。';

  @override
  String get errorsValidation => '部分信息无效。';

  @override
  String get errorsConflict => '当前状态不允许这个操作。';

  @override
  String get errorsTooLarge => '文件过大，上限为 5 MB。';

  @override
  String get errorsUnsupportedMedia => '不支持这个文件类型。';

  @override
  String get errorsServer => '服务器暂时无法完成请求。';

  @override
  String get errorsUnknown => '出现问题，请重试。';

  @override
  String get errorsSessionExpired => '登录已过期，请重新登录。';

  @override
  String get errorsPermission => '选择文件需要相应权限。';

  @override
  String get errorsCancelled => '请求已取消。';

  @override
  String get notFoundTitle => '找不到页面';

  @override
  String get notFoundBody => '这个页面不存在。';

  @override
  String get notFoundHome => '返回聊天';

  @override
  String get scanTitle => '扫一扫';

  @override
  String get scanHint => '将相机对准好友或群二维码';

  @override
  String get scanInvalid => '这不是 IUQT 的好友或群二维码。';

  @override
  String get scanScannerTitle => '扫一扫';

  @override
  String get scanScannerSubtitle => '扫描二维码，快速打开、聊天或添加';

  @override
  String get scanPosition => '将二维码放入框内';

  @override
  String get scanMyQr => '我的二维码';

  @override
  String get scanAlbum => '相册';

  @override
  String get scanNoQr => '这张图片里没有二维码。';

  @override
  String get authRegistered => '账号已创建，请登录。';

  @override
  String get scanUnknown => '未知';

  @override
  String get scanGroup => '群聊';

  @override
  String get scanMine => '这是你自己的二维码';

  @override
  String get scanAddFriend => '添加好友';

  @override
  String get scanRequestSent => '好友请求已发送';

  @override
  String get scanOpenFriend => '查看资料';

  @override
  String get scanJoin => '加入群聊';

  @override
  String get scanOpenGroup => '群资料';

  @override
  String get friendInfoTitle => '好友';

  @override
  String get scanMyCode => '我的二维码';

  @override
  String get scanGroupCode => '群二维码';

  @override
  String get authWelcomeWord => '欢迎';

  @override
  String get authBackWord => '回来';

  @override
  String get authCreateWord => '创建';

  @override
  String get authAccountWord => '账户';

  @override
  String get authVerificationWord => '验证';

  @override
  String get authCodeWord => '码';

  @override
  String get authLoginSubtitle => '输入已注册的手机号以登录';

  @override
  String get authRegisterSubtitle => '输入手机号开始使用';

  @override
  String get authOtpSubtitle => '输入发送到你手机号的 6 位验证码';

  @override
  String get authContinue => '继续';

  @override
  String get authPhoneNumberHint => '手机号';

  @override
  String get authSearchCountry => '搜索国家';

  @override
  String get authNoCountry => '没有找到国家';

  @override
  String get authTermsLead => '继续即表示你同意我们的';

  @override
  String get authTermsName => '服务条款';

  @override
  String get authTermsJoin => '和';

  @override
  String get authPrivacyName => '隐私政策';

  @override
  String get authTermsEnd => '。';

  @override
  String get authPhoneRequired => '请先输入你的手机号。';

  @override
  String get authPhoneInvalid => '请输入有效的手机号。';

  @override
  String get authTermsRequired => '请先接受服务条款和隐私政策后再继续。';

  @override
  String get authOtpRequired => '请输入验证码。';

  @override
  String get authOtpIncomplete => '请输入完整的 6 位验证码。';

  @override
  String get authResendIn => '重新发送验证码';

  @override
  String get authResendCode => '重新发送验证码';

  @override
  String get authWrongNumber => '号码不对？';

  @override
  String get authChangeNumberAction => '更换号码';

  @override
  String get authCodeSent => '验证码已发送。';

  @override
  String get authSwitchToRegister => '创建账户';

  @override
  String get authSwitchToLogin => '登录';

  @override
  String get authLegalSoon => '此页面即将开放。';

  @override
  String get authNoSession => '请先用手机号获取验证码。';

  @override
  String get authNoAccount => '还没有账户？';

  @override
  String get authHaveAccount => '已有账户？';

  @override
  String get chatPin => '置顶';

  @override
  String get chatArchive => '归档';

  @override
  String get chatUnarchive => '取消归档';

  @override
  String get chatDelete => '删除';

  @override
  String get chatDeleteTitle => '删除此聊天？';

  @override
  String get chatDeleteBody =>
      '这会从你的列表中移除该聊天，并清除此手机上的消息。对方仍保留聊天记录。有新消息时它会重新出现。';

  @override
  String get chatArchived => '已归档';

  @override
  String get chatArchivedEmpty => '没有已归档的聊天';

  @override
  String get chatJoinGroup => '加入群组';

  @override
  String get chatCallEveryone => '呼叫所有人';

  @override
  String get chatCallSelected => '呼叫已选';

  @override
  String callRemoteEnded(String name) {
    return '$name 结束了通话';
  }

  @override
  String callRemoteCancelled(String name) {
    return '$name 取消了通话';
  }

  @override
  String callRemoteDeclined(String name) {
    return '$name 拒绝了通话';
  }

  @override
  String get callRemoteEndedUnknown => '通话已结束';

  @override
  String get chatGroupCreateTitle => '创建群组';

  @override
  String get chatGroupUpdateTitle => '编辑群组';

  @override
  String get chatGroupCreateButton => '创建';

  @override
  String get chatGroupNameHint => '修改群名称';

  @override
  String get chatGroupNoticeRules => '设置群公告或规则';

  @override
  String get chatGroupBackground => '群背景';

  @override
  String get chatGroupBackgroundHint => '选择聊天背景';

  @override
  String get chatGroupAlias => '我在群里的昵称';

  @override
  String get chatGroupAliasHint => '只在本群显示，不会修改你的用户名';

  @override
  String get chatGroupAddMemberTitle => '添加成员';

  @override
  String get chatGroupAddMemberHint => '添加好友到此群';

  @override
  String get contactsGroupChat => '群聊';

  @override
  String get contactsGroupChatHint => '创建群组';

  @override
  String get contactsNewFriends => '新的朋友';

  @override
  String get contactsNewFriendsHint => '添加新朋友';

  @override
  String get contactsFaceToFace => '面对面建群';

  @override
  String get contactsFaceToFaceHint => '和身边的朋友加入群组';

  @override
  String get contactsSearchChats => '搜索';

  @override
  String get contactsRequestsTitle => '好友请求';

  @override
  String get friendInfoProfile => '资料';

  @override
  String get friendInfoProfileHint => '添加别名、电话、标签、备注';

  @override
  String get friendInfoMoments => '朋友圈';

  @override
  String get friendInfoSendMessage => '发消息';

  @override
  String get friendInfoVideoCall => '视频通话';

  @override
  String get friendInfoVoiceCall => '语音通话';

  @override
  String friendInfoId(String id) {
    return 'ID: $id';
  }

  @override
  String friendInfoRegion(String region) {
    return '地区: $region';
  }

  @override
  String get friendInfoRegionUnknown => '未知';

  @override
  String get contactsAddTitle => '添加联系人';

  @override
  String get contactsSearchAccount => '账号/手机号';

  @override
  String get contactsScanQr => '扫描二维码';

  @override
  String get contactsScanQrHint => '扫描好友的二维码';

  @override
  String get contactsMobile => '手机通讯录';

  @override
  String get contactsMobileHint => '从手机添加';

  @override
  String contactsMyId(String id) {
    return '我的 IUQT ID: $id';
  }

  @override
  String get contactsBlockUser => '拉黑';

  @override
  String get contactsBlockReport => '拉黑并举报';

  @override
  String get contactsActionUnavailable => '拉黑和举报暂不可用';

  @override
  String get featureNotReady => '暂未开放。';

  @override
  String get discoverCircleTitle => '我的好友圈';

  @override
  String get discoverCircleBody => '发现新朋友';

  @override
  String get discoverWorldTitle => '全球社区';

  @override
  String get discoverWorldBody => '与世界连接';

  @override
  String get discoverMediaTitle => '我的自媒体';

  @override
  String get discoverMediaBody => '查看你的内容';

  @override
  String get discoverBottleTitle => '漂流瓶';

  @override
  String get discoverBottleBody => '发现有趣内容';

  @override
  String get discoverGameTitle => '游戏';

  @override
  String get discoverGameBody => '玩有趣的游戏';

  @override
  String get discoverToolsTitle => '工具箱';

  @override
  String get discoverToolsBody => '更多实用工具';

  @override
  String get discoverShop => '商店';

  @override
  String get discoverMallTitle => 'IU 商城';

  @override
  String get discoverMallBody => '选购你喜欢的商品';

  @override
  String get mineTheme => '主题';

  @override
  String get mineThemeBody => '切换浅色和深色模式';

  @override
  String get mineDiamonds => '钻石';

  @override
  String get minePosts => '我的动态';

  @override
  String get mineCard => '卡包';

  @override
  String get mineSupport => '客服中心';

  @override
  String mineId(String id) {
    return 'IUQT ID: $id';
  }

  @override
  String mineGenderLine(String gender) {
    return '性别: $gender';
  }

  @override
  String get personalTitle => '个人信息';

  @override
  String get personalAvatar => '头像';

  @override
  String get personalName => '名字';

  @override
  String get personalArea => '地区';

  @override
  String get personalNoAddress => '暂无地址';

  @override
  String get personalPhone => '手机号';

  @override
  String get personalUserId => 'IUQT ID';

  @override
  String get personalQr => '我的二维码';

  @override
  String get personalSign => '签名';

  @override
  String get personalSignEmpty => '未设置';

  @override
  String get profilePhotoCamera => '拍照';

  @override
  String get profilePhotoGallery => '相册';

  @override
  String get photoUpdated => '头像已更新';

  @override
  String get settingsSecurity => '账号安全';

  @override
  String get settingsMyInfo => '我的信息与授权';

  @override
  String get settingsGeneral => '通用';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsFriendsPermissions => '朋友权限';

  @override
  String get settingsStorage => '存储空间';

  @override
  String get settingsMore => '更多';

  @override
  String get settingsFeatures => '功能';

  @override
  String get settingsChats => '聊天';

  @override
  String get settingsCalls => '语音与视频通话';

  @override
  String get settingsChatHistory => '聊天记录管理';

  @override
  String get settingsOtherFeatures => '其他功能';

  @override
  String get settingsHelp => '帮助与关于';

  @override
  String get settingsFeedback => '帮助与反馈';

  @override
  String get settingsAbout => '关于';

  @override
  String settingsVersion(String version) {
    return '版本 $version';
  }

  @override
  String get settingsSwitchAccount => '切换账号';

  @override
  String get settingsSearch => '搜索';

  @override
  String get sessionReplaced => '此账号已在其他设备登录。请重新登录以继续。';

  @override
  String get chatClearCache => '清除缓存';

  @override
  String get chatClearCacheBody => '这会删除此手机上下载的图片、视频和语音。消息会保留，文件可以重新下载。';

  @override
  String get chatClearCacheDone => '已清除下载的文件。';

  @override
  String get chatForward => '转发';

  @override
  String get chatForwarded => '已转发';

  @override
  String get chatForwardedMany => '转发多次';

  @override
  String get chatForwardLimit => '最多选择 20 条仍可转发的消息。';

  @override
  String get chatPin24h => '置顶 24 小时';

  @override
  String get chatPin7d => '置顶 7 天';

  @override
  String get chatPin30d => '置顶 30 天';

  @override
  String get chatMultiSelect => '多选';

  @override
  String get chatPinLimit => '最多只能置顶 3 条消息。';

  @override
  String get chatShareContact => '分享联系人';

  @override
  String get chatShareConfirm => '分享这个联系人？';

  @override
  String get chatContactCard => '联系人';

  @override
  String get chatAddFriend => '添加好友';

  @override
  String get chatMessageContact => '发消息';

  @override
  String get chatMyContact => '我的名片';

  @override
  String get chatNickname => '备注';

  @override
  String get chatNicknameHint => '只有你能看到这个名字';

  @override
  String get chatNicknameSaved => '备注已保存';

  @override
  String get chatNicknameCleared => '备注已清除';

  @override
  String get chatAliasTooLong => '备注最多 50 个字符';

  @override
  String chatEventYouAdded(String names) {
    return '你添加了 $names';
  }

  @override
  String chatEventAdded(String actor, String names) {
    return '$actor 添加了 $names';
  }

  @override
  String chatEventAddedYou(String actor) {
    return '$actor 添加了你';
  }

  @override
  String chatEventAddedYouAnd(String actor, String names) {
    return '$actor 添加了你和 $names';
  }

  @override
  String get chatEventYouJoined => '你加入了群聊';

  @override
  String chatEventJoined(String name) {
    return '$name 加入了群聊';
  }

  @override
  String chatEventYouRemoved(String names) {
    return '你将 $names 移出了群聊';
  }

  @override
  String chatEventRemoved(String actor, String names) {
    return '$actor 将 $names 移出了群聊';
  }

  @override
  String chatEventRemovedYou(String actor) {
    return '$actor 将你移出了群聊';
  }

  @override
  String chatEventRemovedYouAnd(String actor, String names) {
    return '$actor 将你和 $names 移出了群聊';
  }

  @override
  String chatEventRemovedUnknown(String names) {
    return '$names 已被移出群聊';
  }

  @override
  String get chatEventYouCreated => '你创建了群聊';

  @override
  String get chatEventYouLeft => '你退出了群聊';

  @override
  String chatEventLeft(String name) {
    return '$name 退出了群聊';
  }

  @override
  String chatEventYouMadeAdmin(String name) {
    return '你将 $name 设为管理员';
  }

  @override
  String chatEventMadeAdmin(String actor, String name) {
    return '$actor 将 $name 设为管理员';
  }

  @override
  String chatEventMadeYouAdmin(String actor) {
    return '$actor 将你设为管理员';
  }

  @override
  String get chatEventYouAreAdmin => '你已成为管理员';

  @override
  String chatEventNowAdmin(String name) {
    return '$name 已成为管理员';
  }

  @override
  String get chatEventYouDemoted => '你不再是管理员';

  @override
  String chatEventDemoted(String name) {
    return '$name 不再是管理员';
  }

  @override
  String get chatSearchDate => '按日期搜索';

  @override
  String get chatSearchRange => '日期范围';

  @override
  String get chatSearchEmpty => '没有匹配的消息';

  @override
  String get chatJumpBefore => '之前';

  @override
  String get chatJumpAfter => '之后';

  @override
  String chatJumpCount(int current, int total) {
    return '$current/$total';
  }

  @override
  String get chatGalleryLinks => '链接';

  @override
  String get chatPreviewContact => '联系人';

  @override
  String chatPreviewContactNamed(String name) {
    return '联系人：$name';
  }

  @override
  String chatDeleteMixed(int eligible, int total) {
    return '$total 条中有 $eligible 条可以为所有人删除';
  }
}
