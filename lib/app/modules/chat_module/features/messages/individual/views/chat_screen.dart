import 'dart:async';
import 'dart:io';

import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/utils/formatters.dart';
import 'package:iuqt/app/core/utils/validators.dart';
import 'package:iuqt/app/core/widgets/app_widgets.dart';
import 'package:iuqt/app/core/widgets/themed_dialog.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/apis/contact_repositories.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/friend_models.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_live_events.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_socket_service.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/photo_preview.dart';
import '../models/chat_feature_models.dart';
import '../viewmodels/search_jump.dart';
import '../viewmodels/thread_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/viewmodels/call_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/views/group_call_picker.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/apis/group_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';
import 'destination_picker.dart';
import 'chat_info_screen.dart';
import '../../widgets/chat_composer.dart';
import '../../widgets/chat_message_bubble.dart';
import '../../group/group_event.dart';
import '../../widgets/video_message_bubble.dart';

const _chatIcons = 'assets/iuqt_icons/chatModuleIcons/messages_chat_subscreen';

/// Reports when the open chat is covered by another route.
final chatRouteObserver = RouteObserver<ModalRoute<void>>();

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

class _ChatScreenState extends ConsumerState<ChatScreen> with RouteAware {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _composer = ChatComposerController();
  var _nearLatest = true;
  var _keyboardInset = 0.0;
  var _joining = false;
  ChatMessageItem? _reply;
  ChatMessageItem? _editing;
  ChatMessageItem? _menuMessage;
  Offset? _menuAt;
  final _selected = <String>{};
  final _fading = <String>{};
  var _pinSlot = 0;
  final _highlightKey = GlobalKey();
  String? _focused;
  ConversationListController? _inbox;
  ModalRoute<void>? _route;
  var _chatVisible = false;
  var _visibilityQueued = false;
  var _pendingVisible = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_rememberScroll);
    _inbox = ref.read(conversationListProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(threadProvider(widget.conversationId).notifier).showLatest();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is ModalRoute<void> && !identical(_route, route)) {
      if (_route != null) chatRouteObserver.unsubscribe(this);
      _route = route;
      chatRouteObserver.subscribe(this, route);
    }
    _scheduleVisibility(route?.isCurrent ?? false);
  }

  @override
  void didPush() => _scheduleVisibility(true);

  @override
  void didPopNext() => _scheduleVisibility(true);

  @override
  void didPushNext() => _scheduleVisibility(false);

  @override
  void didPop() => _scheduleVisibility(false);

  void _scheduleVisibility(bool visible) {
    _pendingVisible = visible;
    if (_visibilityQueued) return;
    _visibilityQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilityQueued = false;
      if (!mounted) return;
      _setChatVisible(_pendingVisible);
    });
  }

  void _setChatVisible(bool visible) {
    if (!mounted || _chatVisible == visible) return;
    _chatVisible = visible;
    final socket = ref.read(chatSocketControllerProvider);
    if (visible) {
      _inbox?.reading(widget.conversationId, open: true);
      socket.setOpenChat(widget.conversationId);
      ref.read(threadProvider(widget.conversationId).notifier).noteVisible();
    } else {
      _inbox?.reading(widget.conversationId, open: false);
      socket.releaseOpenChat(widget.conversationId);
    }
  }

  Future<void> _joinGroup() async {
    if (_joining) return;
    setState(() => _joining = true);
    try {
      await ref.read(groupRepositoryProvider).join(widget.conversationId);
      ref.invalidate(threadProvider(widget.conversationId));
      ref.invalidate(conversationListProvider);
      ref.invalidate(groupInfoProvider(widget.conversationId));
    } on AppFailure catch (failure) {
      if (mounted) context.showMessage(failureMessage(context.l10n, failure));
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  void dispose() {
    chatRouteObserver.unsubscribe(this);
    _inbox?.reading(widget.conversationId, open: false);
    ref.read(chatSocketControllerProvider).releaseOpenChat(widget.conversationId);
    _scroll.removeListener(_rememberScroll);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _openPerson(
    String userId, {
    String? title,
    String? username,
    String? image,
  }) {
    if (userId.isEmpty) return;
    final me = ref.read(sessionProvider).value?.profile?.id;
    if (userId == me) return;
    context.push(
      AppRoutes.friendInfoLocation(
        userId,
        title: (title == null || title.isEmpty) ? userId : title,
        username: username,
        image: image,
      ),
    );
  }

  bool _isNearLatest() {
    if (!_scroll.hasClients) return true;
    final position = _scroll.position;
    if (position.maxScrollExtent <= position.minScrollExtent + 24) return true;
    return position.pixels - position.minScrollExtent <= 96;
  }

  void _rememberScroll() {
    if (!_scroll.hasClients) return;
    final near = _isNearLatest();
    if (near != _nearLatest) setState(() => _nearLatest = near);
    if (near) {
      ref.read(threadProvider(widget.conversationId).notifier).loadNewer();
    }
    if (_nearOlder()) {
      ref.read(threadProvider(widget.conversationId).notifier).loadMore();
    }
  }

  Future<void> _startCall(String mediaMode) async {
    final controller = ref.read(callControllerProvider.notifier);
    if (widget.isGroup) {
      List<String> inviteeIds = const [];
      try {
        final group = await ref
            .read(groupRepositoryProvider)
            .get(widget.conversationId);
        if (!mounted) return;
        final picked = await showGroupCallPicker(
          context: context,
          group: group,
          myId: ref.read(sessionProvider).value?.profile?.id,
        );
        if (picked == null || !mounted) return;
        inviteeIds = picked;
      } on AppFailure catch (failure) {
        if (mounted) context.showMessage(failureMessage(context.l10n, failure));
        return;
      }
      controller.startGroup(
        conversationId: widget.conversationId,
        mediaMode: mediaMode,
        title: widget.title ?? '',
        imageUrl: widget.imageUrl,
        inviteeIds: inviteeIds,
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
    final reply = _reply;
    final editing = _editing;
    final l10n = context.l10n;
    if (text.isEmpty) {
      context.showMessage(l10n.validationMessageEmpty);
      return;
    }
    if (!Validators.isMessageContent(text)) {
      context.showMessage(l10n.validationMessageTooLong);
      return;
    }
    final thread = ref.read(threadProvider(widget.conversationId).notifier);
    if (editing != null) {
      final failure = await thread.editMessage(editing.id, text);
      if (!mounted) return;
      if (failure == null) {
        _input.clear();
        setState(() => _editing = null);
        return;
      }
      context.showMessage(failureMessage(context.l10n, failure));
      return;
    }
    final failure = await thread
        .sendText(
          text,
          replyToId: reply?.id,
          replyPreview: reply == null ? null : _quote(reply),
          replyType: reply?.messageType,
        );
    if (!mounted) return;
    if (failure == null) {
      _input.clear();
      setState(() => _reply = null);
      _revealLatest();
      return;
    }
    context.showMessage(failureMessage(context.l10n, failure));
  }

  Future<void> _pick(String type) async {
    if (type == 'contact') {
      final me = ref.read(sessionProvider).value?.profile?.id;
      final picked = await showFriendPicker(
        context,
        title: context.l10n.chatShareContact,
        excludeUserIds: {
          if (me != null && me.isNotEmpty) me,
          if (widget.peerId != null && widget.peerId!.isNotEmpty) widget.peerId!,
        },
      );
      if (picked == null || !mounted) return;
      final contact = picked;
      final failure = await ref
          .read(threadProvider(widget.conversationId).notifier)
          .sendContactCard(contact.id);
      if (failure != null && mounted) {
        context.showMessage(failureMessage(context.l10n, failure));
      }
      return;
    }
    try {
      String? path;
      String? name;
      if (type == 'audio' || type == 'document') {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: type == 'document'
              ? const [
                  'pdf',
                  'doc',
                  'docx',
                  'xls',
                  'xlsx',
                  'ppt',
                  'pptx',
                  'txt',
                  'csv',
                  'rtf',
                  'zip',
                  'rar',
                  '7z',
                ]
              : const ['mp3', 'wav', 'm4a', 'ogg', 'webm'],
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
      if (path == null || name == null || !mounted) return;
      if (type == 'video') {
        final preview = await showVideoPreview(context, path);
        if (preview == null || !mounted) return;
        path = preview;
      }
      final reply = _reply;
      _revealLatest();
      final kind = type == 'camera' ? 'image' : type;
      final failure = await ref
          .read(threadProvider(widget.conversationId).notifier)
          .sendAttachment(
            filePath: path,
            filename: name,
            type: kind,
            replyToId: reply?.id,
            replyPreview: reply == null ? null : _quote(reply),
            replyType: reply?.messageType,
          );
      if (!mounted) return;
      if (reply != null) setState(() => _reply = null);
      if (failure == null) return;
      context.showMessage(failureMessage(context.l10n, failure));
    } catch (_) {
      if (!mounted) return;
      context.showMessage(context.l10n.errorsPermission);
    }
  }

  Future<void> _sendVoice(String path, int seconds) async {
    final reply = _reply;
    final failure = await ref
        .read(threadProvider(widget.conversationId).notifier)
        .sendAttachment(
          filePath: path,
          filename: 'voice.m4a',
          type: 'audio',
          durationSeconds: seconds,
          replyToId: reply?.id,
          replyPreview: reply == null ? null : _quote(reply),
          replyType: reply?.messageType,
        );
    if (!mounted) return;
    if (reply != null) setState(() => _reply = null);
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
    final jump = ref.watch(searchJumpProvider);
    final me = ref.watch(sessionProvider).value?.profile?.id;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset != _keyboardInset) {
      final opening = inset > _keyboardInset;
      _keyboardInset = inset;
      if (opening && _nearLatest) _revealLatest();
    }
    ref.listen(searchJumpProvider, (previous, next) {
      if (next == null || next.conversationId != widget.conversationId) return;
      if (previous?.conversationId == next.conversationId &&
          previous?.index == next.index) {
        return;
      }
      unawaited(_jumpTo(next.messageId));
    });
    ref.listen(threadProvider(widget.conversationId), (previous, next) {
      if (next.asData?.value.closed == true) {
        if (context.mounted) context.pop();
        return;
      }
      final editing = _editing;
      final messages = next.asData?.value.messages;
      if (editing != null && messages != null) {
        for (final item in messages) {
          if (item.id == editing.id && item.content != editing.content) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _input.clear();
              setState(() => _editing = null);
            });
            break;
          }
        }
      }
      final highlight = next.asData?.value.highlightId;
      if (highlight != null && highlight != _focused) {
        _focused = highlight;
        _centerHighlight();
      }
      final before = previous?.asData?.value.messages;
      if (before == null || before.isEmpty || messages == null || messages.isEmpty) {
        return;
      }
      if (messages.last.id == before.last.id) return;
      final mine = messages.last.senderId == me;
      if (mine || _nearLatest) _revealLatest();
    });
    final summary = ref
        .watch(conversationListProvider)
        .value
        ?.items
        .where((item) => item.conversationId == widget.conversationId)
        .firstOrNull;
    final localPhoto = ref.watch(photoPreviewProvider)[widget.conversationId];
    final liveImage = widget.isGroup
        ? (summary?.imageUrl ?? widget.imageUrl)
        : (summary?.participant?.profileImage ?? widget.imageUrl);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final data = thread.asData?.value;
    final subtitle = _subtitle(data, summary);
    final canCall = (data?.canMessage ?? true) &&
        (widget.isGroup || (widget.peerId != null && widget.peerId!.isNotEmpty));
    final liveTitle = summary == null
        ? widget.title
        : (summary.isGroup ? summary.name : summary.participant?.label);
    final selecting = _selected.isNotEmpty;
    final threadPins = data?.pins ?? const [];
    final pins = threadPins.isNotEmpty
        ? threadPins
        : (summary?.serverPins ?? const []);
    return PopScope(
      canPop: _menuMessage == null && !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ref.read(searchJumpProvider.notifier).clear();
          ref.read(threadProvider(widget.conversationId).notifier).clearHighlight();
          return;
        }
        setState(() {
          _menuMessage = null;
          _menuAt = null;
          _selected.clear();
        });
      },
      child: Scaffold(
      backgroundColor: dark ? AppColors.darkBackground : const Color(0xFFF4F6FB),
      body: Stack(
        children: [
          Column(
        children: [
          selecting
              ? _SelectionBar(
                  count: _selected.length,
                  onClose: () => setState(_selected.clear),
                  onDelete: _deleteSelected,
                  onForward: _forwardSelected,
                )
              : _ThreadHeader(
                  title: liveTitle ?? widget.title ?? l10n.navChats,
                  subtitle: subtitle,
                  imageUrl: liveImage,
                  localPath: localPhoto,
                  onAvatar: widget.isGroup
                      ? null
                      : () => _openPerson(
                            data?.peerUserId ??
                                widget.peerId ??
                                summary?.participant?.userId ??
                                '',
                            title: liveTitle ?? summary?.participant?.label,
                            username: summary?.participant?.username,
                            image: liveImage,
                          ),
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
                    if (!state.canMessage && widget.isGroup)
                      Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 4.h),
                        child: FilledButton(
                          onPressed: _joining ? null : _joinGroup,
                          child: Text(
                            _joining ? l10n.commonLoading : l10n.chatJoinGroup,
                          ),
                        ),
                      )
                    else if (!state.canMessage)
                      _PrivateLock(
                        relation: state.peerRelation,
                        onUnblock: () => _unblockPeer(state),
                        onAdd: () => _requestPeer(state),
                        onAccept: () => _acceptPeer(state),
                      ),
                    if (pins.isNotEmpty)
                      _pinBanner(pins),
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
                                    showButton: !_historyCanScroll(),
                                    shouldLoad: _nearOlder,
                                  );
                                }
                                final spot =
                                    state.messages.length - 1 - index;
                                final message = state.messages[spot];
                                final older = spot > 0
                                    ? state.messages[spot - 1]
                                    : null;
                                final showDate = _differentDay(
                                  older?.createdAt,
                                  message.createdAt,
                                );
                                if (message.messageType == 'system') {
                                  return Column(
                                    children: [
                                      if (showDate && message.createdAt != null)
                                        ChatDateChip(time: message.createdAt!),
                                      ChatEventLine(
                                        text: groupEventLabel(
                                          context.l10n,
                                          message.content,
                                        ),
                                      ),
                                    ],
                                  );
                                }
                                final mineMessage = message.senderId == me;
                                final showName = widget.isGroup && !mineMessage;
                                final alias = _groupAlias(message.senderId);
                                return Column(
                                  children: [
                                    if (showDate && message.createdAt != null)
                                      ChatDateChip(time: message.createdAt!),
                                    Dismissible(
                                      key: ValueKey('reply-${message.id}'),
                                      direction: mineMessage
                                          ? DismissDirection.endToStart
                                          : DismissDirection.startToEnd,
                                      confirmDismiss: (_) async {
                                        setState(() => _reply = message);
                                        return false;
                                      },
                                      background: const _ReplySwipe(
                                        align: Alignment.centerLeft,
                                      ),
                                      secondaryBackground: const _ReplySwipe(
                                        align: Alignment.centerRight,
                                      ),
                                      child: GestureDetector(
                                        onTap: _selected.isEmpty
                                            ? null
                                            : () => _toggle(message.id),
                                        onLongPressStart: (details) {
                                          if (_selected.isNotEmpty) {
                                            _toggle(message.id);
                                            return;
                                          }
                                          setState(() {
                                            _menuMessage = message;
                                            _menuAt = details.globalPosition;
                                          });
                                        },
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            if (selecting)
                                              Padding(
                                                padding: EdgeInsets.only(right: 6.w, bottom: 8.h),
                                                child: Icon(
                                                  _selected.contains(message.id)
                                                      ? Icons.check_circle
                                                      : Icons.circle_outlined,
                                                  color: _selected.contains(message.id)
                                                      ? AppColors.gradientViolet
                                                      : const Color(0xFFB7C0D4),
                                                  size: 22.r,
                                                ),
                                              ),
                                            Expanded(
                                              child: AnimatedOpacity(
                                          duration: const Duration(milliseconds: 280),
                                          curve: Curves.easeOutCubic,
                                          opacity: _fading.contains(message.id) ? 0 : 1,
                                          child: AnimatedSlide(
                                          offset: _fading.contains(message.id)
                                              ? const Offset(0.08, 0)
                                              : Offset.zero,
                                          duration: const Duration(milliseconds: 280),
                                          curve: Curves.easeOutCubic,
                                          child: AnimatedScale(
                                          scale: _fading.contains(message.id) ? 0.94 : 1,
                                          duration: const Duration(milliseconds: 280),
                                          curve: Curves.easeOutCubic,
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 180),
                                            curve: Curves.easeOutCubic,
                                            decoration: BoxDecoration(
                                              color: message.id == data?.highlightId
                                                  ? AppColors.gradientViolet.withValues(alpha: 0.18)
                                                  : _selected.contains(message.id)
                                                  ? AppColors.gradientViolet.withValues(alpha: 0.12)
                                                  : Colors.transparent,
                                              borderRadius: BorderRadius.circular(16.r),
                                              border: Border.all(
                                                color: message.id == data?.highlightId
                                                    ? AppColors.gradientViolet
                                                    : Colors.transparent,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: ChatMessageBubble(
                                      key: message.id == data?.highlightId
                                          ? _highlightKey
                                          : ValueKey(message.id),
                                      message: message,
                                      mine: mineMessage,
                                      showSender: showName,
                                      showAvatar: showName,
                                      senderName: alias,
                                      onSender: mineMessage
                                          ? null
                                          : () => _openPerson(
                                                message.senderId,
                                                title: alias ?? message.sender?.label,
                                                username: message.sender?.username,
                                                image: message.sender?.profileImage,
                                              ),
                                      onReply: message.replyToId == null
                                          ? null
                                          : () => _jumpTo(message.replyToId!),
                                      onRetry: message.status == 'failed' &&
                                              mineMessage
                                          ? () {
                                              final screen = context;
                                              ref
                                                  .read(
                                                    threadProvider(
                                                      widget.conversationId,
                                                    ).notifier,
                                                  )
                                                  .retry(message)
                                                  .then((failure) {
                                                    if (failure == null ||
                                                        !screen.mounted) {
                                                      return;
                                                    }
                                                    screen.showMessage(
                                                      failureMessage(
                                                        screen.l10n,
                                                        failure,
                                                      ),
                                                    );
                                                  });
                                            }
                                          : null,
                                        ),
                                            ),
                                          ),
                                          ),
                                          ),
                                        ),
                                          ],
                                        ),
                                      ),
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
                                  backgroundColor: tonePage(context),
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
                    if (jump != null && jump.conversationId == widget.conversationId)
                      SearchJumpBar(
                        index: jump.index,
                        total: jump.messageIds.length,
                        onBefore: jump.canBefore
                            ? () => ref.read(searchJumpProvider.notifier).step(1)
                            : null,
                        onAfter: jump.canAfter
                            ? () => ref.read(searchJumpProvider.notifier).step(-1)
                            : null,
                        onClose: () {
                          ref.read(searchJumpProvider.notifier).clear();
                          ref.read(threadProvider(widget.conversationId).notifier).clearHighlight();
                        },
                      ),
                    if (state.canMessage)
                      ChatComposer(
                        controller: _input,
                        composerController: _composer,
                        replyText: _reply == null ? null : _quote(_reply!),
                        onCloseReply: () => setState(() => _reply = null),
                        editText: _editing == null ? null : l10n.chatEditing,
                        onCloseEdit: () {
                          _input.clear();
                          setState(() => _editing = null);
                        },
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
          if (_menuMessage != null) _menuLayer(me),
        ],
      ),
      ),
    );
  }

  Widget _menuLayer(String? me) {
    final message = _menuMessage;
    final at = _menuAt;
    if (message == null || at == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final menuWidth = 280.w;
    final left = (at.dx - menuWidth / 2).clamp(12.0, size.width - menuWidth - 12);
    final top = at.dy - 168.h < padding.top + 8
        ? at.dy + 16.h
        : at.dy - 168.h;
    final pinned = (ref.read(threadProvider(widget.conversationId)).value?.pins ?? const [])
        .any((pin) => pin.active && pin.messageId == message.id);
    final actions = <_MenuChoice>[
      if (!message.deleted) _MenuChoice(Icons.forward, l10n.chatForward, 'forward'),
      if (!message.deleted)
        _MenuChoice(
          pinned ? Icons.push_pin : Icons.push_pin_outlined,
          pinned ? l10n.chatUnpin : l10n.chatPin,
          'pin',
        ),
      _MenuChoice(Icons.delete_outline, l10n.chatDelete, 'delete'),
      _MenuChoice(Icons.checklist, l10n.chatMultiSelect, 'select'),
      if (!message.deleted) _MenuChoice(Icons.reply, l10n.chatReply, 'reply'),
      if (canEditMessage(message, me))
        _MenuChoice(Icons.edit_outlined, l10n.chatEdit, 'edit'),
      if (!message.deleted &&
          message.messageType == 'text' &&
          message.content.isNotEmpty)
        _MenuChoice(Icons.copy, l10n.chatCopy, 'copy'),
    ];
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _closeMenu,
            child: const SizedBox.expand(),
          ),
        ),
        Positioned(
          left: left,
          top: top.clamp(padding.top + 8, size.height - 220.h),
          width: menuWidth,
          child: _ActionGrid(
            actions: actions,
            onPick: (action) {
              _closeMenu();
              _choose(action, message);
            },
          ),
        ),
      ],
    );
  }

  void _toggle(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  var _scrollTicket = 0;

  Future<void> _jumpTo(String messageId) async {
    final thread = ref.read(threadProvider(widget.conversationId).notifier);
    final known = ref
            .read(threadProvider(widget.conversationId))
            .value
            ?.messages
            .any((item) => item.id == messageId) ??
        false;
    _focused = messageId;
    if (known) {
      thread.showHighlight(messageId);
    } else {
      final failure = await thread.openAround(messageId);
      if (!mounted) return;
      if (failure != null) {
        context.showMessage(failureMessage(context.l10n, failure));
        return;
      }
    }
    await _centerHighlight();
  }

  Future<void> _centerHighlight() async {
    final ticket = ++_scrollTicket;
    for (var step = 0; step < 3; step++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || ticket != _scrollTicket || !_scroll.hasClients) return;
      final target = _highlightKey.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(
          target,
          alignment: 0.42,
          duration: step == 0
              ? const Duration(milliseconds: 180)
              : Duration.zero,
          curve: Curves.easeOutCubic,
        );
        return;
      }
      final thread = ref.read(threadProvider(widget.conversationId)).value;
      final messages = thread?.messages ?? const <ChatMessageItem>[];
      final highlight = thread?.highlightId;
      final spot = highlight == null
          ? -1
          : messages.indexWhere((item) => item.id == highlight);
      if (spot < 0) return;
      final listIndex = messages.length - 1 - spot;
      final position = _scroll.position;
      final span = position.maxScrollExtent - position.minScrollExtent;
      final ratio = messages.length <= 1 ? 0.0 : listIndex / messages.length;
      var guess = position.minScrollExtent + span * ratio;
      if (listIndex > 0 && span < position.viewportDimension) {
        guess = position.maxScrollExtent;
      }
      final next = guess.clamp(position.minScrollExtent, position.maxScrollExtent);
      if ((next - position.pixels).abs() < 2) {
        final nudged = (position.pixels + position.viewportDimension * 0.85)
            .clamp(position.minScrollExtent, position.maxScrollExtent);
        if ((nudged - position.pixels).abs() < 2) return;
        position.jumpTo(nudged);
      } else {
        position.jumpTo(next);
      }
    }
  }

  Future<void> _pinMessage(ChatMessageItem message) async {
    final l10n = context.l10n;
    final thread = ref.read(threadProvider(widget.conversationId).notifier);
    final active = [
      for (final pin in ref.read(threadProvider(widget.conversationId)).value?.pins ?? const <PinnedMessage>[])
        if (pin.active) pin,
    ];
    if (active.any((pin) => pin.messageId == message.id)) {
      final failure = await thread.unpin(message.id);
      if (failure != null && mounted) {
        context.showMessage(failureMessage(l10n, failure));
      }
      return;
    }
    if (active.length >= 3) {
      context.showMessage(l10n.chatPinLimit);
      return;
    }
    final duration = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final sheetL10n = context.l10n;
        return Container(
          decoration: BoxDecoration(
            color: tonePage(context),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 10.h),
                Container(
                  width: 42.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE4E7EF),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 6.h),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      sheetL10n.chatPin,
                      style: TextStyle(
                        color: toneInk(context, const Color(0xFF241B4B)),
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                for (final choice in [
                  ('24h', sheetL10n.chatPin24h),
                  ('7d', sheetL10n.chatPin7d),
                  ('30d', sheetL10n.chatPin30d),
                ])
                  ListTile(
                    leading: Icon(Icons.push_pin, color: AppColors.gradientViolet, size: 22.r),
                    title: Text(
                      choice.$2,
                      style: TextStyle(
                        color: toneInk(context, const Color(0xFF241B4B)),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => Navigator.pop(context, choice.$1),
                  ),
                ListTile(
                  title: Text(
                    sheetL10n.commonCancel,
                    style: TextStyle(color: toneMuted(context, const Color(0xFF8B93A7))),
                  ),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (duration == null || duration == 'cancel' || !mounted) return;
    final failure = await thread.pinFor(message.id, duration);
    if (!mounted || failure == null) return;
    context.showMessage(
      failure.serverMessage == 'pin_limit'
          ? l10n.chatPinLimit
          : failureMessage(l10n, failure),
    );
  }

  Widget _pinBanner(List<PinnedMessage> raw) {
    final pins = [for (final pin in raw) if (pin.active) pin];
    if (pins.isEmpty) return const SizedBox.shrink();
    final shown = pins[_pinSlot % pins.length];
    return _PinnedBar(
      text: shown.preview(context.l10n.chatMessageDeleted),
      count: pins.length,
      index: _pinSlot % pins.length,
      onUnpin: () {
        final slot = _pinSlot;
        final failure = ref
            .read(threadProvider(widget.conversationId).notifier)
            .unpin(shown.messageId);
        failure.then((error) {
          if (!mounted || error == null) return;
          context.showMessage(failureMessage(context.l10n, error));
        });
        if (pins.length > 1) {
          setState(() => _pinSlot = slot % (pins.length - 1));
        }
      },
      onOpen: () {
        final next = pins.length == 1 ? 0 : (_pinSlot + 1) % pins.length;
        if (pins.length > 1) setState(() => _pinSlot = next);
        _jumpTo(pins[next].messageId);
      },
    );
  }

  Future<void> _forwardSelected() async {
    final messages = _selectedMessages();
    final ids = [
      for (final item in messages)
        if (!item.deleted && !item.isLocal) item.id,
    ];
    if (ids.isEmpty || ids.length > 20) {
      context.showMessage(context.l10n.chatForwardLimit);
      return;
    }
    final picked = await showDestinationPicker(
      context,
      title: context.l10n.chatForward,
      excludeConversationId: widget.conversationId,
      includeSelf: true,
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    final userIds = [for (final item in picked) if (!item.conversation) item.id];
    final conversationIds = [for (final item in picked) if (item.conversation) item.id];
    setState(_selected.clear);
    final pending = ref.read(threadProvider(widget.conversationId).notifier).forwardTo(
      messageIds: ids,
      userIds: userIds,
      conversationIds: conversationIds,
    );
    unawaited(pending.then((failure) {
      if (!mounted) return;
      if (failure != null) {
        context.showMessage(failureMessage(context.l10n, failure));
        return;
      }
      context.showMessage(context.l10n.chatForwarded, success: true);
    }));
  }

  Future<void> _deleteSelected() async {
    final l10n = context.l10n;
    final me = ref.read(sessionProvider).value?.profile?.id;
    final messages = _selectedMessages();
    final everyoneCount = messages.where((item) => canDeleteForEveryone(item, me)).length;
    final scope = await showThemedActions(
      context,
      title: l10n.chatDeleteMessageTitle,
      body: everyoneCount == 0
          ? l10n.chatDeleteForMeBody
          : l10n.chatDeleteMixed(everyoneCount, messages.length),
      actions: [
        ThemedAction(id: 'me', label: l10n.chatDeleteForMe),
        if (everyoneCount > 0)
          ThemedAction(id: 'everyone', label: l10n.chatDeleteForEveryone, danger: true),
        ThemedAction(id: 'cancel', label: l10n.commonCancel),
      ],
    );
    if (scope == null || scope == 'cancel' || !mounted) return;
    final fading = messages.map((item) => item.id).toSet();
    setState(() => _fading.addAll(fading));
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;
    setState(() {
      _fading.removeAll(fading);
      _selected.clear();
    });
    final pending = ref.read(threadProvider(widget.conversationId).notifier).deleteMany(
      messages,
      forEveryone: scope == 'everyone',
    );
    unawaited(pending.then((failure) {
      if (failure == null || !mounted) return;
      context.showMessage(failureMessage(context.l10n, failure));
    }));
  }

  List<ChatMessageItem> _selectedMessages() {
    final messages = ref.read(threadProvider(widget.conversationId)).value?.messages ?? const [];
    return [for (final item in messages) if (_selected.contains(item.id)) item];
  }

  void _closeMenu() {
    setState(() {
      _menuMessage = null;
      _menuAt = null;
    });
  }

  String? _peerId(ThreadState state) {
    final id = state.peerUserId ?? widget.peerId;
    if (id == null || id.isEmpty) return null;
    return id;
  }

  Future<void> _unblockPeer(ThreadState state) async {
    final id = _peerId(state);
    if (id == null) return;
    try {
      await ref.read(friendRepositoryProvider).unblock(id);
      if (!mounted) return;
      await ref.read(conversationListProvider.notifier).setPeerMessaging(id, false);
      await ref.read(threadProvider(widget.conversationId).notifier).refreshRelation();
      unawaited(ref.read(contactsProvider.notifier).refresh());
    } on AppFailure catch (failure) {
      if (mounted) context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _requestPeer(ThreadState state) async {
    final id = _peerId(state);
    if (id == null) return;
    try {
      final request = await ref.read(friendRepositoryProvider).send(id);
      if (!mounted) return;
      ref.read(contactsProvider.notifier).rememberSent(
        SentFriendRequest(
          id: request.id,
          receiverId: id,
          displayName: widget.title,
          createdAt: request.createdAt ?? DateTime.now(),
        ),
      );
      ref.read(threadProvider(widget.conversationId).notifier).applyRelation(
        'request_sent',
        canMessage: false,
        requestId: request.id,
      );
      unawaited(ref.read(contactsProvider.notifier).refreshRequests(force: true));
      context.showMessage(context.l10n.chatRequestSentWait, success: true);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.isIncomingFriendRequest) {
        ref.read(threadProvider(widget.conversationId).notifier).applyRelation(
          'request_received',
          canMessage: false,
          requestId: failure.requestId,
        );
        return;
      }
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _acceptPeer(ThreadState state) async {
    final id = _peerId(state);
    if (id == null) return;
    try {
      var requestId = state.peerRequestId;
      if (requestId == null || requestId.isEmpty) {
        final status = await ref.read(friendRepositoryProvider).status(id);
        requestId = status.requestId;
      }
      if (requestId == null || requestId.isEmpty) return;
      final failure = await ref.read(contactsProvider.notifier).accept(requestId);
      if (!mounted) return;
      if (failure != null) {
        context.showMessage(failureMessage(context.l10n, failure));
        return;
      }
      ref.read(threadProvider(widget.conversationId).notifier).applyRelation(
        'friends',
        canMessage: true,
      );
      await ref.read(conversationListProvider.notifier).setPeerMessaging(id, true);
    } on AppFailure catch (failure) {
      if (mounted) context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  String? _groupAlias(String userId) {
    if (!widget.isGroup || userId.isEmpty) return null;
    final members = ref
        .watch(groupInfoProvider(widget.conversationId))
        .value
        ?.members;
    if (members == null) return null;
    for (final member in members) {
      if (member.userId != userId) continue;
      final shown = member.label;
      if (shown.isEmpty || shown == member.userId) return null;
      return shown;
    }
    return null;
  }

  String _quote(ChatMessageItem message) {
    final l10n = context.l10n;
    final text = message.content.trim();
    return switch (message.messageType) {
      'image' => l10n.chatPreviewImage,
      'video' => l10n.chatPreviewVideo,
      'audio' => l10n.chatPreviewAudio,
      'call' => l10n.chatPreviewAudio,
      _ => text.isEmpty ? message.messageType : text,
    };
  }

  Future<void> _choose(String action, ChatMessageItem message) async {
    switch (action) {
      case 'reply':
        setState(() {
          _reply = message;
          _editing = null;
        });
      case 'copy':
        await Clipboard.setData(ClipboardData(text: message.content));
      case 'edit':
        setState(() {
          _editing = message;
          _reply = null;
          _input.text = message.content;
          _input.selection = TextSelection.collapsed(offset: _input.text.length);
        });
      case 'pin':
        await _pinMessage(message);
      case 'select':
        setState(() {
          _selected
            ..clear()
            ..add(message.id);
        });
      case 'forward':
        setState(() {
          _selected
            ..clear()
            ..add(message.id);
        });
        await _forwardSelected();
      case 'delete':
        setState(() {
          _selected
            ..clear()
            ..add(message.id);
        });
        await _deleteSelected();
    }
  }

  bool _historyCanScroll() {
    if (!_scroll.hasClients) return false;
    final position = _scroll.position;
    return position.maxScrollExtent > position.minScrollExtent + 24;
  }

  bool _nearOlder() {
    if (!_historyCanScroll()) return false;
    final position = _scroll.position;
    return position.pixels >= position.maxScrollExtent - 160;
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
    this.localPath,
    this.onAvatar,
    this.onVoice,
    this.onVideo,
    this.onMore,
  });

  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? localPath;
  final VoidCallback? onAvatar;
  final VoidCallback onBack;
  final VoidCallback? onVoice;
  final VoidCallback? onVideo;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    final fileReady = localPath != null && localPath!.isNotEmpty;
    final resolved = absoluteMediaUrl(imageUrl);
    final hasImage = fileReady || resolved != null;
    return Container(
      padding: EdgeInsets.fromLTRB(8.w, top + 8.h, 8.w, 12.h),
      decoration: const BoxDecoration(gradient: AppColors.brandGradient),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          ),
          GestureDetector(
            onTap: onAvatar,
            child: CircleAvatar(
              radius: 18.r,
              backgroundColor: Colors.white24,
              backgroundImage: fileReady
                  ? FileImage(File(localPath!))
                  : (resolved == null ? null : cachedUserImage(resolved)),
              child: hasImage
                  ? null
                  : const Icon(Icons.person, color: Colors.white, size: 18),
            ),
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
    required this.showButton,
    required this.shouldLoad,
  });

  final String conversationId;
  final bool loading;
  final bool showButton;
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

  void _load() {
    ref.read(threadProvider(widget.conversationId).notifier).loadMore();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: const Center(child: _BrandSpinner()),
      );
    }
    if (!widget.showButton) return const SizedBox(height: 1);
    return TextButton(
      onPressed: _load,
      child: Text(
        context.l10n.commonLoadMore,
        style: TextStyle(
          color: AppColors.gradientViolet,
          fontSize: 14.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ReplySwipe extends StatelessWidget {
  const _ReplySwipe({required this.align});

  final Alignment align;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: align,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 18.w),
        child: Icon(Icons.reply, color: AppColors.gradientViolet, size: 22.r),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.onClose,
    required this.onDelete,
    required this.onForward,
  });

  final int count;
  final VoidCallback onClose;
  final VoidCallback onDelete;
  final VoidCallback onForward;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.brandGradient),
      child: Padding(
        padding: EdgeInsets.fromLTRB(8.w, top + 6.h, 8.w, 10.h),
        child: Row(
          children: [
            IconButton(
              onPressed: onClose,
              icon: const Icon(Icons.close, color: Colors.white),
            ),
            Expanded(
              child: Text(
                context.l10n.chatSelectedCount(count),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              onPressed: onForward,
              icon: const Icon(Icons.forward, color: Colors.white),
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinnedBar extends StatelessWidget {
  const _PinnedBar({
    required this.text,
    required this.count,
    required this.index,
    required this.onUnpin,
    required this.onOpen,
  });

  final String text;
  final int count;
  final int index;
  final VoidCallback onUnpin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final dark = toneDark(context);
    return Material(
      color: dark ? AppColors.darkSurface : const Color(0xFFF4F1FB),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12.w, 8.h, 4.w, 8.h),
          child: Row(
            children: [
              if (count > 1) ...[
                _PinMarks(count: count, index: index),
                SizedBox(width: 8.w),
              ],
              Icon(Icons.push_pin, color: AppColors.gradientViolet, size: 16.r),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: toneInk(context, const Color(0xFF241B4B)),
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: onUnpin,
                icon: Icon(
                  Icons.close,
                  size: 18.r,
                  color: toneMuted(context, const Color(0xFF8B93A7)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinMarks extends StatelessWidget {
  const _PinMarks({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final tall = count == 2 ? 13.h : 16.h;
    final short = count == 2 ? 9.h : 7.h;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var slot = 0; slot < count; slot++) ...[
          if (slot > 0) SizedBox(height: 2.h),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: 2.4.w,
            height: slot == index ? tall : short,
            decoration: BoxDecoration(
              color: slot == index
                  ? AppColors.gradientViolet
                  : const Color(0xFFC5CAD6),
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
        ],
      ],
    );
  }
}

class _MenuChoice {
  const _MenuChoice(this.icon, this.label, this.action);

  final IconData icon;
  final String label;
  final String action;
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({required this.actions, required this.onPick});

  final List<_MenuChoice> actions;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final dark = toneDark(context);
    return Material(
      color: dark ? const Color(0xFF2A3140) : Colors.white,
      elevation: 8,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
        child: Wrap(
          alignment: WrapAlignment.spaceEvenly,
          children: [
            for (final action in actions)
              InkWell(
                onTap: () => onPick(action.action),
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox(
                  width: 68.w,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    child: Column(
                      children: [
                        Icon(action.icon, color: AppColors.gradientViolet, size: 22.r),
                        SizedBox(height: 6.h),
                        Text(
                          action.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: TextStyle(
                            color: toneInk(context, const Color(0xFF241B4B)),
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BrandSpinner extends StatelessWidget {
  const _BrandSpinner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: ShaderMask(
        shaderCallback: (bounds) =>
            AppColors.brandGradient.createShader(bounds),
        child: const CircularProgressIndicator(
          strokeWidth: 2.4,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _PrivateLock extends StatelessWidget {
  const _PrivateLock({
    required this.relation,
    required this.onUnblock,
    required this.onAdd,
    required this.onAccept,
  });

  final String relation;
  final VoidCallback onUnblock;
  final VoidCallback onAdd;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final copy = switch (relation) {
      'blocked' => l10n.chatBlockedMine,
      'blocked_by' => l10n.chatBlockedTheirs,
      'request_sent' => l10n.chatRequestSentWait,
      'request_received' => l10n.chatRequestReceivedWait,
      'none' => l10n.chatNeedFriend,
      _ => l10n.chatCannotMessage,
    };
    final action = switch (relation) {
      'blocked' => (l10n.contactsUnblock, onUnblock),
      'none' => (l10n.contactsAddFriend, onAdd),
      'request_received' => (l10n.contactsAccept, onAccept),
      _ => null,
    };
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(copy),
            if (action != null) ...[
              SizedBox(height: 8.h),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: action.$2, child: Text(action.$1)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
