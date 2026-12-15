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

import 'package:iuqt/app/core/localization/generated/app_localizations.dart';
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
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_live_events.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/photo_preview.dart';
import '../viewmodels/thread_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/viewmodels/call_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/views/group_call_picker.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/apis/group_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';
import 'destination_picker.dart';
import 'chat_info_screen.dart';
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
  var _joining = false;
  ChatMessageItem? _reply;
  ChatMessageItem? _editing;
  ChatMessageItem? _menuMessage;
  Offset? _menuAt;
  final _selected = <String>{};
  final _fading = <String>{};
  final _highlightKey = GlobalKey();
  String? _focused;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_rememberScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(threadProvider(widget.conversationId).notifier).showLatest();
      ref
          .read(conversationListProvider.notifier)
          .setUnread(widget.conversationId, 0);
    });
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
    _scroll.removeListener(_rememberScroll);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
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
      final picked = await showDestinationPicker(
        context,
        title: context.l10n.chatShareContact,
        includeSelf: true,
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      final contact = picked.first;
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
    final me = ref.watch(sessionProvider).value?.profile?.id;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset != _keyboardInset) {
      final opening = inset > _keyboardInset;
      _keyboardInset = inset;
      if (opening && _nearLatest) _revealLatest();
    }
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
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _highlightKey.currentContext;
          if (target == null) return;
          Scrollable.ensureVisible(
            target,
            alignment: 0.5,
            duration: const Duration(milliseconds: 280),
          );
        });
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
    final pins = data?.pins ?? const [];
    return PopScope(
      canPop: _menuMessage == null && !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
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
                  onPin: _selected.length == 1 ? _pinSelected : null,
                  onCopy: _selected.length == 1 ? _copySelected : null,
                  onEdit: _oneSelectedEditable(me) ? _editSelected : null,
                )
              : _ThreadHeader(
                  title: liveTitle ?? widget.title ?? l10n.navChats,
                  subtitle: subtitle,
                  imageUrl: liveImage,
                  localPath: localPhoto,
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
                      Material(
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: Padding(
                          padding: EdgeInsets.all(12.w),
                          child: Text(_closedChatCopy(l10n, state.peerRelation)),
                        ),
                      ),
                    if (pins.isNotEmpty)
                      _PinnedBar(
                        text: pins.first.preview(l10n.chatMessageDeleted),
                        onUnpin: () {
                          ref
                              .read(threadProvider(widget.conversationId).notifier)
                              .unpin(pins.first.messageId);
                        },
                        onOpen: () => _jumpTo(pins.first.messageId),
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
                                final mineMessage = message.senderId == me;
                                final showName = widget.isGroup && !mineMessage;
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
                                          setState(() => _selected.add(message.id));
                                        },
                                        child: AnimatedOpacity(
                                          duration: const Duration(milliseconds: 180),
                                          opacity: _fading.contains(message.id) ? 0 : 1,
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 180),
                                            color: _selected.contains(message.id)
                                                ? AppColors.gradientViolet.withValues(alpha: 0.12)
                                                : Colors.transparent,
                                            child: ChatMessageBubble(
                                      key: message.id == data?.highlightId
                                          ? _highlightKey
                                          : ValueKey(message.id),
                                      message: message,
                                      mine: mineMessage,
                                      showSender: showName,
                                      showAvatar: showName,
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
    final menuWidth = 300.w;
    final left = (at.dx - menuWidth / 2).clamp(12.0, size.width - menuWidth - 12);
    final top = at.dy - 108.h < padding.top + 8
        ? at.dy + 16.h
        : at.dy - 108.h;
    final pinned = ref
            .read(conversationListProvider)
            .value
            ?.items
            .where((item) => item.conversationId == widget.conversationId)
            .firstOrNull
            ?.localPinnedMessageId ==
        message.id;
    final actions = <_MenuChoice>[
      if (!message.deleted &&
          message.messageType == 'text' &&
          message.content.isNotEmpty)
        _MenuChoice(Icons.copy, l10n.chatCopy, 'copy'),
      if (!message.deleted) _MenuChoice(Icons.reply, l10n.chatReply, 'reply'),
      if (canEditMessage(message, me))
        _MenuChoice(Icons.edit_outlined, l10n.chatEdit, 'edit'),
      if (!message.deleted)
        _MenuChoice(
          pinned ? Icons.push_pin : Icons.push_pin_outlined,
          pinned ? l10n.chatUnpin : l10n.chatPin,
          'pin',
        ),
      _MenuChoice(Icons.delete_outline, l10n.chatDelete, 'delete'),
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
          top: top.clamp(padding.top + 8, size.height - 140.h),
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

  Future<void> _jumpTo(String messageId) async {
    final failure = await ref
        .read(threadProvider(widget.conversationId).notifier)
        .openAround(messageId);
    if (failure != null && mounted) {
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  void _copySelected() {
    final messages = _selectedMessages();
    if (messages.length != 1 || messages.first.content.isEmpty) return;
    Clipboard.setData(ClipboardData(text: messages.first.content));
    setState(_selected.clear);
  }

  bool _oneSelectedEditable(String? me) {
    final messages = _selectedMessages();
    return messages.length == 1 && canEditMessage(messages.first, me);
  }

  void _editSelected() {
    final messages = _selectedMessages();
    if (messages.length != 1) return;
    final me = ref.read(sessionProvider).value?.profile?.id;
    if (!canEditMessage(messages.first, me)) return;
    setState(() {
      _editing = messages.first;
      _reply = null;
      _input.text = messages.first.content;
      _input.selection = TextSelection.collapsed(offset: _input.text.length);
      _selected.clear();
    });
  }

  Future<void> _pinSelected() async {
    final id = _selected.length == 1 ? _selected.first : null;
    if (id == null) return;
    final duration = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: tonePage(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (context) {
        final l10n = context.l10n;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(l10n.chatPin24h),
                onTap: () => Navigator.pop(context, '24h'),
              ),
              ListTile(
                title: Text(l10n.chatPin7d),
                onTap: () => Navigator.pop(context, '7d'),
              ),
              ListTile(
                title: Text(l10n.chatPin30d),
                onTap: () => Navigator.pop(context, '30d'),
              ),
            ],
          ),
        );
      },
    );
    if (duration == null || !mounted) return;
    final failure = await ref
        .read(threadProvider(widget.conversationId).notifier)
        .pinFor(id, duration);
    if (!mounted) return;
    if (failure != null) {
      context.showMessage(failureMessage(context.l10n, failure));
      return;
    }
    setState(_selected.clear);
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
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    final failure = await ref.read(threadProvider(widget.conversationId).notifier).forwardTo(
      messageIds: ids,
      userIds: [for (final item in picked) if (!item.conversation) item.id],
      conversationIds: [for (final item in picked) if (item.conversation) item.id],
    );
    if (!mounted) return;
    if (failure != null) {
      context.showMessage(failureMessage(context.l10n, failure));
      return;
    }
    setState(_selected.clear);
    context.showMessage(context.l10n.chatForwarded, success: true);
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
    if (scope == 'me') setState(() => _fading.addAll(fading));
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final failure = await ref.read(threadProvider(widget.conversationId).notifier).deleteMany(
      messages,
      forEveryone: scope == 'everyone',
    );
    if (!mounted) return;
    setState(() {
      _fading.removeAll(fading);
      if (failure == null) _selected.clear();
    });
    if (failure != null) context.showMessage(failureMessage(context.l10n, failure));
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

  String _closedChatCopy(AppLocalizations l10n, String relation) {
    return switch (relation) {
      'blocked' => l10n.chatBlockedMine,
      'blocked_by' => l10n.chatBlockedTheirs,
      _ => l10n.chatCannotMessage,
    };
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
    final l10n = context.l10n;
    final thread = ref.read(threadProvider(widget.conversationId).notifier);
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
        final pinned = ref
                .read(conversationListProvider)
                .value
                ?.items
                .where((item) => item.conversationId == widget.conversationId)
                .firstOrNull
                ?.localPinnedMessageId ==
            message.id;
        if (pinned) {
          await thread.unpin(message.id);
        } else {
          setState(() => _selected.add(message.id));
          await _pinSelected();
        }
      case 'delete':
        final mine = ref.read(sessionProvider).value?.profile?.id;
        final everyone = canDeleteForEveryone(message, mine);
        final scope = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.chatDeleteMessageTitle),
            content: Text(
              everyone ? l10n.chatDeleteChoiceBody : l10n.chatDeleteForMeBody,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, 'me'),
                child: Text(l10n.chatDeleteForMe),
              ),
              if (everyone)
                TextButton(
                  onPressed: () => Navigator.pop(context, 'everyone'),
                  child: Text(l10n.chatDeleteForEveryone),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.commonCancel),
              ),
            ],
          ),
        );
        if (!mounted || scope == null) return;
        final failure = scope == 'everyone'
            ? await thread.deleteForEveryone(message.id)
            : await thread.deleteForMe(message.id);
        if (failure != null && mounted) {
          context.showMessage(failureMessage(context.l10n, failure));
        }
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
    this.onVoice,
    this.onVideo,
    this.onMore,
  });

  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? localPath;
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
          CircleAvatar(
            radius: 18.r,
            backgroundColor: Colors.white24,
            backgroundImage: fileReady
                ? FileImage(File(localPath!))
                : (resolved == null ? null : cachedUserImage(resolved)),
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
    this.onPin,
    this.onCopy,
    this.onEdit,
  });

  final int count;
  final VoidCallback onClose;
  final VoidCallback onDelete;
  final VoidCallback onForward;
  final VoidCallback? onPin;
  final VoidCallback? onCopy;
  final VoidCallback? onEdit;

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
            if (onCopy != null)
              IconButton(
                onPressed: onCopy,
                icon: const Icon(Icons.copy, color: Colors.white),
              ),
            if (onEdit != null)
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
              ),
            if (onPin != null)
              IconButton(
                onPressed: onPin,
                icon: const Icon(Icons.push_pin_outlined, color: Colors.white),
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
  const _PinnedBar({required this.text, required this.onUnpin, this.onOpen});

  final String text;
  final VoidCallback onUnpin;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final dark = toneDark(context);
    return Material(
      color: dark ? AppColors.darkSurface : const Color(0xFFF4F1FB),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14.w, 8.h, 6.w, 8.h),
        child: Row(
          children: [
            Icon(Icons.push_pin, color: AppColors.gradientViolet, size: 16.r),
            SizedBox(width: 8.w),
            Expanded(
              child: GestureDetector(
                onTap: onOpen,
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
