import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/utils/formatters.dart';
import 'package:iuqt/app/core/utils/validators.dart';
import 'package:iuqt/app/core/widgets/app_widgets.dart';
import 'package:iuqt/app/modules/auth_module/features/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import '../viewmodels/thread_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/viewmodels/call_controller.dart';
import '../../views/chat_info_screen.dart';
import '../../widgets/chat_composer.dart';
import '../../widgets/chat_message_bubble.dart';

const _chatIcons = 'assets/iuqt_icons/chatModuleIcons/messages_chat_subscreen';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    required this.conversationId,
    this.title,
    this.peerId,
    this.imageUrl,
    this.kind,
    super.key,
  });

  final String conversationId;
  final String? title;
  final String? peerId;
  final String? imageUrl;
  final String? kind;

  bool get isGroup => kind == 'group';

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _composer = ChatComposerController();
  var _nearLatest = true;
  var _keyboardInset = 0.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_rememberScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_rememberScroll);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _rememberScroll() {
    if (!_scroll.hasClients) return;
    _nearLatest = _scroll.position.pixels <= 80;
  }

  void _startCall(String mediaMode) {
    final controller = ref.read(callControllerProvider.notifier);
    if (widget.isGroup) {
      controller.startGroup(
        conversationId: widget.conversationId,
        mediaMode: mediaMode,
        title: widget.title ?? '',
        imageUrl: widget.imageUrl,
      );
      return;
    }
    final peerId = widget.peerId;
    if (peerId == null || peerId.isEmpty) return;
    controller.startPrivate(
      calleeId: peerId,
      mediaMode: mediaMode,
      title: widget.title ?? '',
      imageUrl: widget.imageUrl,
      conversationId: widget.conversationId,
    );
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    final l10n = context.l10n;
    if (text.isEmpty) {
      context.showMessage(l10n.validationMessageEmpty);
      return;
    }
    if (!Validators.isMessageContent(text)) {
      context.showMessage(l10n.validationMessageTooLong);
      return;
    }
    final failure = await ref
        .read(threadProvider(widget.conversationId).notifier)
        .sendText(text);
    if (!mounted) return;
    if (failure == null) {
      _input.clear();
      _revealLatest();
      return;
    }
    context.showMessage(failureMessage(context.l10n, failure));
  }

  Future<void> _pick(String type) async {
    try {
      String? path;
      String? name;
      if (type == 'audio') {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['mp3', 'wav', 'm4a', 'ogg', 'webm'],
        );
        final file = files.isEmpty ? null : files.first;
        path = file?.path;
        name = file?.name;
      } else {
        final picker = ImagePicker();
        final file = switch (type) {
          'camera' => await picker.pickImage(
            source: ImageSource.camera,
            imageQuality: 85,
          ),
          'video' => await picker.pickVideo(source: ImageSource.gallery),
          _ => await picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
          ),
        };
        path = file?.path;
        name = file?.name;
      }
      if (path == null || name == null) return;
      _revealLatest();
      final kind = type == 'camera' ? 'image' : type;
      final failure = await ref
          .read(threadProvider(widget.conversationId).notifier)
          .sendAttachment(filePath: path, filename: name, type: kind);
      if (!mounted || failure == null) return;
      context.showMessage(failureMessage(context.l10n, failure));
    } catch (_) {
      if (!mounted) return;
      context.showMessage(context.l10n.errorsPermission);
    }
  }

  Future<void> _sendVoice(String path, int seconds) async {
    final failure = await ref
        .read(threadProvider(widget.conversationId).notifier)
        .sendAttachment(
          filePath: path,
          filename: 'voice.m4a',
          type: 'audio',
          durationSeconds: seconds,
        );
    if (!mounted) return;
    if (failure != null) {
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  void _revealLatest() {
    _nearLatest = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = _scroll.position.minScrollExtent;
      if ((_scroll.position.pixels - target).abs() < 2) return;
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final thread = ref.watch(threadProvider(widget.conversationId));
    final me = ref.watch(sessionProvider).value?.profile?.id;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset != _keyboardInset) {
      final opening = inset > _keyboardInset;
      _keyboardInset = inset;
      if (opening && _nearLatest) _revealLatest();
    }
    ref.listen(threadProvider(widget.conversationId), (previous, next) {
      final before = previous?.asData?.value.messages.length ?? 0;
      final messages = next.asData?.value.messages;
      if (messages == null || messages.length <= before) return;
      final mine = messages.last.senderId == me;
      if (mine || _nearLatest) _revealLatest();
    });
    final summary = ref
        .watch(conversationListProvider)
        .value
        ?.items
        .where((item) => item.conversationId == widget.conversationId)
        .firstOrNull;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final data = thread.asData?.value;
    final subtitle = _subtitle(data, summary);
    final canCall =
        widget.isGroup || (widget.peerId != null && widget.peerId!.isNotEmpty);
    return Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : const Color(0xFFF4F6FB),
      body: Column(
        children: [
          _ThreadHeader(
            title: widget.title ?? l10n.navChats,
            subtitle: subtitle,
            imageUrl: widget.imageUrl,
            onBack: () => context.pop(),
            onVoice: canCall ? () => _startCall('voice') : null,
            onVideo: canCall ? () => _startCall('video') : null,
            onMore: _openInfo,
          ),
          Expanded(
            child: thread.when(
              loading: () => const LoadingBlock(),
              error: (error, _) => ErrorBlock(
                message: error is AppFailure
                    ? failureMessage(l10n, error)
                    : l10n.errorsUnknown,
                retryLabel: l10n.commonRetry,
                onRetry: () =>
                    ref.invalidate(threadProvider(widget.conversationId)),
              ),
              data: (state) {
                return Column(
                  children: [
                    if (!state.canMessage)
                      Material(
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: Padding(
                          padding: EdgeInsets.all(12.w),
                          child: Text(
                            widget.isGroup
                                ? l10n.chatCannotMessageGroup
                                : l10n.chatCannotMessage,
                          ),
                        ),
                      ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _composer.dismiss,
                        child: Stack(
                          children: [
                            ListView.builder(
                              controller: _scroll,
                              reverse: true,
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 8.h),
                              itemCount:
                                  state.messages.length + (state.hasMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (state.hasMore &&
                                    index == state.messages.length) {
                                  return _OlderLoader(
                                    conversationId: widget.conversationId,
                                    loading: state.loadingMore,
                                    shouldLoad: _nearOlder,
                                  );
                                }
                                final spot =
                                    state.messages.length - 1 - index;
                                final message = state.messages[spot];
                                final older = spot > 0
                                    ? state.messages[spot - 1]
                                    : null;
                                final newer = spot + 1 < state.messages.length
                                    ? state.messages[spot + 1]
                                    : null;
                                final showDate = _differentDay(
                                  older?.createdAt,
                                  message.createdAt,
                                );
                                final showName = widget.isGroup &&
                                    (older == null ||
                                        older.senderId != message.senderId);
                                final showAvatar = widget.isGroup &&
                                    (newer == null ||
                                        newer.senderId != message.senderId);
                                return Column(
                                  children: [
                                    if (showDate && message.createdAt != null)
                                      ChatDateChip(time: message.createdAt!),
                                    ChatMessageBubble(
                                      key: ValueKey(message.id),
                                      message: message,
                                      mine: message.senderId == me,
                                      showSender: showName,
                                      showAvatar: showAvatar,
                                    ),
                                  ],
                                );
                              },
                            ),
                            if (!_nearLatest)
                              Positioned(
                                right: 12.w,
                                bottom: 12.h,
                                child: FloatingActionButton.small(
                                  heroTag: 'chat-latest',
                                  backgroundColor: Colors.white,
                                  onPressed: _revealLatest,
                                  child: const Icon(
                                    Icons.keyboard_arrow_down,
                                    color: AppColors.gradientViolet,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (state.canMessage)
                      ChatComposer(
                        controller: _input,
                        composerController: _composer,
                        onSend: _send,
                        onPick: _pick,
                        onVoice: _sendVoice,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  bool _nearOlder() {
    if (!_scroll.hasClients) return true;
    final position = _scroll.position;
    return position.pixels >= position.maxScrollExtent - 120;
  }

  String? _subtitle(ThreadState? state, ConversationSummary? summary) {
    if (widget.isGroup) {
      final members = summary?.membersCount;
      if (members == null || members <= 0) return null;
      return context.l10n.chatMemberCount(members);
    }
    final online = state?.peerOnline ?? summary?.participant?.online;
    final seen = state?.lastSeenAt ?? summary?.participant?.lastSeenAt;
    if (online == true) return context.l10n.chatOnline;
    if (seen != null) {
      return context.l10n.chatLastSeen(
        formatLastSeen(
          seen,
          Localizations.localeOf(context).toString(),
          today: context.l10n.chatToday,
          yesterday: context.l10n.chatYesterday,
        ),
      );
    }
    if (online == false) return context.l10n.chatOffline;
    return null;
  }

  bool _differentDay(DateTime? older, DateTime? current) {
    if (current == null) return false;
    if (older == null) return true;
    final a = older.toLocal();
    final b = current.toLocal();
    return a.year != b.year || a.month != b.month || a.day != b.day;
  }

  void _openInfo() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatInfoScreen(
          conversationId: widget.conversationId,
          isGroup: widget.isGroup,
          title: widget.title ?? '',
          peerId: widget.peerId,
          imageUrl: widget.imageUrl,
        ),
      ),
    );
  }
}

class _ThreadHeader extends StatelessWidget {
  const _ThreadHeader({
    required this.title,
    required this.onBack,
    this.subtitle,
    this.imageUrl,
    this.onVoice,
    this.onVideo,
    this.onMore,
  });

  final String title;
  final String? subtitle;
  final String? imageUrl;
  final VoidCallback onBack;
  final VoidCallback? onVoice;
  final VoidCallback? onVideo;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    final hasImage = imageUrl != null && imageUrl!.startsWith('https');
    return Container(
      padding: EdgeInsets.fromLTRB(8.w, top + 8.h, 8.w, 12.h),
      decoration: const BoxDecoration(gradient: AppColors.brandGradient),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          ),
          CircleAvatar(
            radius: 18.r,
            backgroundColor: Colors.white24,
            backgroundImage: hasImage ? CachedNetworkImageProvider(imageUrl!) : null,
            child: hasImage
                ? null
                : const Icon(Icons.person, color: Colors.white, size: 18),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12.sp,
                    ),
                  ),
              ],
            ),
          ),
          if (onVideo != null)
            IconButton(
              onPressed: onVideo,
              visualDensity: VisualDensity.compact,
              icon: SvgPicture.asset(
                '$_chatIcons/video_call_icon.svg',
                width: 16.r,
                height: 16.r,
                colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
              ),
            ),
          if (onVoice != null)
            IconButton(
              onPressed: onVoice,
              visualDensity: VisualDensity.compact,
              icon: SvgPicture.asset(
                '$_chatIcons/call_icon.svg',
                width: 16.r,
                height: 16.r,
                colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
              ),
            ),
          if (onMore != null)
            IconButton(
              onPressed: onMore,
              icon: const Icon(Icons.more_vert, color: Colors.white),
            ),
        ],
      ),
    );
  }
}

class _OlderLoader extends ConsumerStatefulWidget {
  const _OlderLoader({
    required this.conversationId,
    required this.loading,
    required this.shouldLoad,
  });

  final String conversationId;
  final bool loading;
  final bool Function() shouldLoad;

  @override
  ConsumerState<_OlderLoader> createState() => _OlderLoaderState();
}

class _OlderLoaderState extends ConsumerState<_OlderLoader> {
  @override
  void initState() {
    super.initState();
    _queue();
  }

  @override
  void didUpdateWidget(_OlderLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loading && !widget.loading) _queue();
  }

  void _queue() {
    if (widget.loading) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.loading || !widget.shouldLoad()) return;
      ref.read(threadProvider(widget.conversationId).notifier).loadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
