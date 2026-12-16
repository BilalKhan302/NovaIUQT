import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/features/calling/models/call_log.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'chat_message_content.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    required this.message,
    required this.mine,
    required this.showSender,
    this.showAvatar = true,
    this.senderName,
    this.onSender,
    this.onReply,
    this.onRetry,
    super.key,
  });

  final ChatMessageItem message;
  final bool mine;
  final bool showSender;
  final bool showAvatar;
  final String? senderName;
  final VoidCallback? onSender;
  final VoidCallback? onReply;
  final VoidCallback? onRetry;

  String? get _senderLabel {
    final override = senderName?.trim();
    if (override != null && override.isNotEmpty) return override;
    final label = message.sender?.label;
    if (label == null || label.isEmpty) return null;
    return label;
  }

  @override
  Widget build(BuildContext context) {
    if (message.messageType == 'call') {
      return _place(
        _CallLogBubble(
          message: message,
          mine: mine,
          showSender: showSender,
          senderName: _senderLabel,
        ),
      );
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final media =
        message.messageType == 'image' || message.messageType == 'video';
    final mineColor = const Color(0xFFD6E4FF);
    final bubble = Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      padding: media
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.74),
      decoration: media
          ? null
          : BoxDecoration(
              color: mine
                  ? mineColor
                  : dark
                  ? AppColors.theirsBubbleDark
                  : Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: dark && !mine ? Colors.white : AppColors.ink,
          height: 1.35,
          fontSize: 15.sp,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (message.forwarded)
              Padding(
                padding: EdgeInsets.only(bottom: 4.h, left: media ? 8.w : 0),
                child: Text(
                  message.forwardedManyTimes
                      ? context.l10n.chatForwardedMany
                      : context.l10n.chatForwarded,
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    fontSize: 12.sp,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ),
            if (showSender && !mine && _senderLabel != null)
              Padding(
                padding: EdgeInsets.only(bottom: 2.h, left: media ? 4.w : 0),
                child: Text(
                  _senderLabel!,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: AppColors.gradientViolet,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (message.deleted)
              Text(
                context.l10n.chatMessageDeleted,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontStyle: FontStyle.italic,
                  color: dark && !mine ? Colors.white70 : AppColors.inkMuted,
                ),
              )
            else ...[
            if (message.replyToId != null)
              GestureDetector(
                onTap: onReply,
                child: Container(
                width: double.infinity,
                margin: EdgeInsets.only(
                  bottom: 6.h,
                  left: media ? 8.w : 0,
                  right: media ? 8.w : 0,
                  top: media ? 8.h : 0,
                ),
                padding: EdgeInsets.fromLTRB(8.w, 4.h, 8.w, 4.h),
                decoration: BoxDecoration(
                  color: AppColors.gradientViolet.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                  border: const Border(
                    left: BorderSide(color: AppColors.gradientViolet, width: 3),
                  ),
                ),
                child: Text(
                  message.replyDeleted
                      ? context.l10n.chatReplyDeleted
                      : switch (message.replyType) {
                          'image' => context.l10n.chatPreviewImage,
                          'video' => context.l10n.chatPreviewVideo,
                          'audio' => context.l10n.chatPreviewAudio,
                          _ => message.replyPreview ?? '',
                        },
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColors.gradientViolet,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ),
            if (media)
              Stack(
                children: [
                  ChatMessageContent(message: message, mine: mine),
                  Positioned(
                    right: 6.w,
                    bottom: 6.h,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                        child: ChatMessageMeta(
                          message: message,
                          mine: mine,
                          onMedia: true,
                          onRetry: onRetry,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              ChatMessageContent(message: message, mine: mine),
            if (message.status == 'uploading')
              Padding(
                padding: EdgeInsets.only(top: 6.h),
                child: LinearProgressIndicator(
                  value: ((message.uploadProgress ?? 0).clamp(0, 100)) / 100,
                  color: AppColors.gradientBlue,
                  backgroundColor: Colors.black12,
                ),
              ),
            if (!media) ...[
              SizedBox(height: 4.h),
              ChatMessageMeta(
                message: message,
                mine: mine,
                onRetry: onRetry,
              ),
            ],
            ],
          ],
        ),
      ),
    );
    return _place(bubble);
  }

  Widget _place(Widget bubble) {
    if (!showSender || mine || !showAvatar) {
      return Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: bubble,
      );
    }
    final image = absoluteMediaUrl(message.sender?.profileImage);
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: onSender,
            child: CircleAvatar(
              radius: 14.r,
              backgroundColor: const Color(0xFFE8EEF8),
              backgroundImage: image == null ? null : cachedUserImage(image),
              child: image == null
                  ? Icon(
                      Icons.person,
                      size: 16.r,
                      color: AppColors.gradientViolet,
                    )
                  : null,
            ),
          ),
          SizedBox(width: 8.w),
          Flexible(child: bubble),
        ],
      ),
    );
  }
}

class ChatMessageMeta extends StatelessWidget {
  const ChatMessageMeta({
    required this.message,
    required this.mine,
    this.onMedia = false,
    this.onRetry,
    super.key,
  });

  final ChatMessageItem message;
  final bool mine;
  final bool onMedia;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final time = message.createdAt == null
        ? ''
        : DateFormat.jm(Localizations.localeOf(context).toString())
              .format(message.createdAt!.toLocal());
    final color = onMedia ? Colors.white : AppColors.inkMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.edited) ...[
          Text(
            context.l10n.chatEdited,
            style: TextStyle(fontSize: 11.sp, color: color, fontStyle: FontStyle.italic),
          ),
          SizedBox(width: 4.w),
        ],
        Text(time, style: TextStyle(fontSize: 11.sp, color: color)),
        if (mine) ...[
          SizedBox(width: 4.w),
          GestureDetector(
            onTap: message.status == 'failed' ? onRetry : null,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.only(left: 2.w),
              child: Icon(
                message.status == 'failed'
                    ? Icons.refresh
                    : _statusIcon(message.status),
                size: message.status == 'failed' ? 16.r : 14.r,
                color: _statusColor(message.status, onMedia),
              ),
            ),
          ),
        ],
      ],
    );
  }

  IconData _statusIcon(String status) {
    return switch (status) {
      'read' || 'delivered' => Icons.done_all,
      'failed' => Icons.error_outline,
      'sending' || 'uploading' => Icons.schedule,
      _ => Icons.done,
    };
  }

  Color _statusColor(String status, bool onMedia) {
    return switch (status) {
      'read' => onMedia ? const Color(0xFFB8F3FF) : AppColors.gradientBlue,
      'failed' => AppColors.danger,
      _ => onMedia ? Colors.white : AppColors.inkMuted,
    };
  }
}

class ChatEventLine extends StatelessWidget {
  const ChatEventLine({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 28.w),
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: dark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFE7E4F7),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.sp,
              height: 1.3,
              color: dark ? Colors.white.withValues(alpha: 0.86) : const Color(0xFF5C5678),
            ),
          ),
        ),
      ),
    );
  }
}

class ChatDateChip extends StatelessWidget {
  const ChatDateChip({required this.time, super.key});

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final local = time.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final clock = DateFormat.jm(locale).format(local);
    final label = day == today
        ? clock
        : day == today.subtract(const Duration(days: 1))
        ? '${DateFormat.E(locale).format(local)} $clock'
        : '${DateFormat.MMMd(locale).format(local)} $clock';
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 12.sp, color: AppColors.inkMuted),
          ),
        ),
      ),
    );
  }
}

class _CallLogBubble extends StatelessWidget {
  const _CallLogBubble({
    required this.message,
    required this.mine,
    required this.showSender,
    this.senderName,
  });

  final ChatMessageItem message;
  final bool mine;
  final bool showSender;
  final String? senderName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final parsed = CallLogText.parse(message.content);
    final missed = parsed.reason == 'missed' || parsed.reason == 'declined';
    final color = missed ? AppColors.danger : AppColors.gradientViolet;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final time = message.createdAt == null
        ? ''
        : DateFormat.jm(Localizations.localeOf(context).toString())
              .format(message.createdAt!.toLocal());
    final card = Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.74),
      decoration: BoxDecoration(
        color: mine
            ? const Color(0xFFD6E4FF)
            : dark
            ? AppColors.theirsBubbleDark
            : Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showSender && !mine && senderName != null)
            Padding(
              padding: EdgeInsets.only(bottom: 4.h),
              child: Text(
                senderName!,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.gradientViolet,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36.r,
                height: 36.r,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  parsed.video ? Icons.videocam_rounded : Icons.call_rounded,
                  color: color,
                  size: 18.r,
                ),
              ),
              SizedBox(width: 10.w),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      parsed.video ? l10n.callVideo : l10n.callVoice,
                      style: TextStyle(
                        color: dark && !mine ? Colors.white : AppColors.ink,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${callLogDetail(l10n, parsed, message.durationSeconds)}'
                      '${time.isEmpty ? '' : ' · $time'}',
                      style: TextStyle(color: color, fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return card;
  }
}
