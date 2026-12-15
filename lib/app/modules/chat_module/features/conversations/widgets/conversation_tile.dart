import 'dart:io';

import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../../core/config/app_config.dart';
import '../../../../chat_module/features/auth/session/viewmodels/session_controller.dart';
import '../../../../../core/errors/app_failure.dart';
import '../../../../../core/errors/failure_message.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/widgets/themed_dialog.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/routing/app_routes.dart';
import '../models/conversation_models.dart';
import '../viewmodels/conversation_list_controller.dart';
import '../viewmodels/photo_preview.dart';
import '../../calling/models/call_log.dart';
import '../../messages/group/group_event.dart';
import 'chat_list_style.dart';

class ChatSwipeLock {
  Object? _open;
  VoidCallback? _close;

  bool get hasOpen => _open != null;

  void claim(Object id, VoidCallback close) {
    if (identical(_open, id)) return;
    final previous = _close;
    _open = id;
    _close = close;
    previous?.call();
  }

  void release(Object id) {
    if (!identical(_open, id)) return;
    _open = null;
    _close = null;
  }

  void close() {
    final current = _close;
    _open = null;
    _close = null;
    current?.call();
  }
}

class ChatSwipeScope extends InheritedWidget {
  const ChatSwipeScope({required this.lock, required super.child, super.key});

  final ChatSwipeLock lock;

  static ChatSwipeLock? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<ChatSwipeScope>()?.lock;
  }

  @override
  bool updateShouldNotify(ChatSwipeScope oldWidget) => lock != oldWidget.lock;
}

class ConversationTile extends ConsumerWidget {
  const ConversationTile({required this.item, super.key});

  final ConversationSummary item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final preview = item.lastMessage;
    final rawBody = preview?.deleted == true
        ? l10n.chatMessageDeleted
        : switch (preview?.messageType) {
      'image' => l10n.chatPreviewImage,
      'video' => l10n.chatPreviewVideo,
      'audio' => l10n.chatPreviewAudio,
      'contact' => preview?.content?.isNotEmpty == true
          ? l10n.chatPreviewContactNamed(preview!.content!)
          : l10n.chatPreviewContact,
      'call' => callLogPreview(l10n, preview?.content, preview?.durationSeconds),
      'system' => groupEventLabel(l10n, preview?.content ?? ''),
      _ => preview?.content ?? '',
    };
    final body = preview?.edited == true && preview?.deleted != true
        ? '$rawBody · ${l10n.chatEdited}'
        : rawBody;
    final senderName = preview?.sender?.label;
    final previewText = item.isGroup && senderName != null && body.isNotEmpty
        ? l10n.chatPreviewWithSender(senderName, body)
        : body;
    final localPhoto = ref.watch(photoPreviewProvider)[item.conversationId];
    final image = chatPhotoUrl(
      item.isGroup ? item.imageUrl : item.participant?.profileImage,
    );
    final locale = Localizations.localeOf(context).toString();
    final me = ref.watch(sessionProvider).value?.profile?.id;
    final seen =
        preview != null &&
        me != null &&
        preview.senderId == me &&
        preview.status == 'read';
    final tile = ListTile(
      tileColor: Colors.white,
      splashColor: chatPurple.withValues(alpha: 0.16),
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      onTap: () {
        final swipes = ChatSwipeScope.maybeOf(context);
        if (swipes?.hasOpen == true) {
          swipes!.close();
          return;
        }
        context.push(
          AppRoutes.conversationLocation(
            item.conversationId,
            title: item.title,
            peerId: item.participant?.userId,
            image: image,
            kind: item.type,
          ),
        );
      },
      leading: Hero(
        tag: 'inbox-${item.conversationId}',
        child: item.isGroup
            ? _GroupAvatar(imageUrl: image, localPath: localPhoto)
            : CircleAvatar(
                radius: 26.r,
                backgroundColor: const Color(0xFFE8EEF8),
                backgroundImage: localPhoto != null && localPhoto.isNotEmpty
                    ? FileImage(File(localPhoto))
                    : (image == null ? null : cachedUserImage(image)),
                child: (localPhoto != null && localPhoto.isNotEmpty) ||
                        image != null
                    ? null
                    : Icon(Icons.person, color: toneInk(context, chatInk)),
              ),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: toneInk(context, chatInk),
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (item.pinned) ...[
            SizedBox(width: 4.w),
            Icon(Icons.push_pin, size: 14.r, color: chatPurple),
          ],
          if (item.archived) ...[
            SizedBox(width: 4.w),
            Icon(Icons.archive_outlined, size: 14.r, color: chatPurple),
          ],
        ],
      ),
      subtitle: Text(
        previewText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: toneMuted(context, const Color(0xFF8B93A7)), fontSize: 13.sp),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (preview?.createdAt != null)
            Text(
              chatListTime(preview!.createdAt!, locale, l10n),
              style: TextStyle(color: toneMuted(context, const Color(0xFF8B93A7)), fontSize: 12.sp),
            ),
          SizedBox(height: 6.h),
          if (item.unreadCount > 0)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
              constraints: BoxConstraints(minWidth: 20.r),
              decoration: BoxDecoration(
                color: chatPurple,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                '${item.unreadCount}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else if (seen)
            Text(
              l10n.chatSeen,
              style: TextStyle(
                color: chatPurple,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
    return _ChatSwipe(
      pinned: item.pinned,
      archived: item.archived,
      onPin: () => _run(context, ref, () {
        return ref.read(conversationListProvider.notifier).togglePin(item);
      }),
      onArchive: () => _run(context, ref, () {
        return ref.read(conversationListProvider.notifier).toggleArchive(item);
      }),
      onDelete: () => _delete(context, ref, item),
      child: tile,
    );
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on AppFailure catch (failure) {
      if (context.mounted) context.showMessage(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ConversationSummary item,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showThemedConfirm(
      context,
      title: l10n.chatDeleteTitle,
      body: l10n.chatDeleteBody,
      cancel: l10n.commonCancel,
      confirm: l10n.chatDelete,
    );
    if (!confirmed || !context.mounted) return;
    final failure = await ref.read(conversationListProvider.notifier).deleteChat(item);
    if (failure != null && context.mounted) {
      context.showMessage(failureMessage(context.l10n, failure));
    }
  }
}

class _GroupAvatar extends StatelessWidget {
  const _GroupAvatar({required this.imageUrl, this.localPath});

  final String? imageUrl;
  final String? localPath;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52.r,
      height: 52.r,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: ColoredBox(
                color: const Color(0xFFE8EEF8),
                child: localPath != null && localPath!.isNotEmpty
                    ? Image.file(
                        File(localPath!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.groups_outlined,
                          color: toneInk(context, chatInk),
                        ),
                      )
                    : imageUrl == null
                    ? Icon(Icons.groups_outlined, color: toneInk(context, chatInk))
                    : Image(
                        image: cachedUserImage(imageUrl!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Icon(Icons.groups_outlined, color: toneInk(context, chatInk)),
                      ),
              ),
            ),
          ),
          Positioned(
            top: 3.r,
            right: 3.r,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(2.r),
                child: SvgPicture.asset(
                  'assets/iuqt_icons/chatModuleIcons/chat_main_screen_message/group_icon.svg',
                  width: 14.r,
                  height: 12.r,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatSwipe extends StatefulWidget {
  const _ChatSwipe({
    required this.child,
    required this.pinned,
    required this.archived,
    required this.onPin,
    required this.onArchive,
    required this.onDelete,
  });

  final Widget child;
  final bool pinned;
  final bool archived;
  final VoidCallback onPin;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  @override
  State<_ChatSwipe> createState() => _ChatSwipeState();
}

class _ChatSwipeState extends State<_ChatSwipe> {
  double _offset = 0;
  double? _direction;
  ChatSwipeLock? _lock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lock = ChatSwipeScope.maybeOf(context);
  }

  @override
  void dispose() {
    _lock?.release(this);
    _lock = null;
    super.dispose();
  }

  void close() {
    _direction = null;
    if (!mounted || _offset == 0) return;
    setState(() => _offset = 0);
  }

  void _claim() => ChatSwipeScope.maybeOf(context)?.claim(this, close);

  void _shut(VoidCallback action) {
    _direction = null;
    ChatSwipeScope.maybeOf(context)?.release(this);
    if (_offset != 0) setState(() => _offset = 0);
    action();
  }

  void _drag(double delta) {
    final revealStart = 148.w;
    final revealEnd = 78.w;
    if (_direction == null && delta != 0) _direction = delta.sign;
    final direction = _direction ?? 0;
    _claim();
    setState(() {
      var next = _offset + delta;
      if (direction > 0) {
        next = next.clamp(0, revealStart);
      } else if (direction < 0) {
        next = next.clamp(-revealEnd, 0);
      }
      _offset = next;
    });
  }

  void _endDrag() {
    final revealStart = 148.w;
    final revealEnd = 78.w;
    _direction = null;
    setState(() {
      if (_offset > revealStart * 0.45) {
        _offset = revealStart;
      } else if (_offset < -revealEnd * 0.45) {
        _offset = -revealEnd;
      } else {
        _offset = 0;
      }
    });
    if (_offset == 0) {
      ChatSwipeScope.maybeOf(context)?.release(this);
    } else {
      _claim();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              children: [
                _SwipeAction(
                  icon: widget.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                  label: widget.pinned ? l10n.chatUnpin : l10n.chatPin,
                  color: const Color(0xFF7A0AFC),
                  onTap: () => _shut(widget.onPin),
                ),
                _SwipeAction(
                  icon: widget.archived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  label: widget.archived ? l10n.chatUnarchive : l10n.chatArchive,
                  color: const Color(0xFF2297FD),
                  onTap: () => _shut(widget.onArchive),
                ),
                const Spacer(),
                _SwipeAction(
                  icon: Icons.delete_outline,
                  label: l10n.chatDelete,
                  color: const Color(0xFFE5484D),
                  onTap: () => _shut(widget.onDelete),
                ),
              ],
            ),
          ),
          GestureDetector(
            onHorizontalDragStart: (_) {
              _direction = _offset == 0 ? null : _offset.sign;
            },
            onHorizontalDragUpdate: (details) => _drag(details.delta.dx),
            onHorizontalDragEnd: (_) => _endDrag(),
            onHorizontalDragCancel: _endDrag,
            child: Transform.translate(
              offset: Offset(_offset, 0),
              child: ColoredBox(
                color: Colors.white,
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeAction extends StatelessWidget {
  const _SwipeAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 74.w,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20.r),
              SizedBox(height: 4.h),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white, fontSize: 11.sp),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? chatPhotoUrl(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return null;
}

String chatListTime(DateTime value, String locale, AppLocalizations l10n) {
  final local = value.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) {
    if (now.difference(local).inMinutes < 1) return l10n.chatNow;
    return DateFormat.jm(locale).format(local);
  }
  if (diff == 1) return l10n.chatYesterday;
  if (diff < 7) return DateFormat.EEEE(locale).format(local);
  return DateFormat.MMMd(locale).format(local);
}
