import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../auth_module/features/session/viewmodels/session_controller.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/routing/app_routes.dart';
import '../models/conversation_models.dart';
import '../../calling/models/call_log.dart';
import 'chat_list_style.dart';

class ConversationTile extends ConsumerWidget {
  const ConversationTile({required this.item, super.key});

  final ConversationSummary item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final preview = item.lastMessage;
    final body = switch (preview?.messageType) {
      'image' => l10n.chatPreviewImage,
      'video' => l10n.chatPreviewVideo,
      'audio' => l10n.chatPreviewAudio,
      'call' => callLogPreview(l10n, preview?.content, preview?.durationSeconds),
      _ => preview?.content ?? '',
    };
    final senderName = preview?.sender?.label;
    final previewText = item.isGroup && senderName != null && body.isNotEmpty
        ? l10n.chatPreviewWithSender(senderName, body)
        : body;
    final image = item.isGroup ? item.imageUrl : item.participant?.profileImage;
    final httpsImage = image != null && image.startsWith('https')
        ? image
        : null;
    final locale = Localizations.localeOf(context).toString();
    final me = ref.watch(sessionProvider).value?.profile?.id;
    final seen =
        preview != null &&
        me != null &&
        preview.senderId == me &&
        preview.status == 'read';
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      onTap: () => context.push(
        AppRoutes.conversationLocation(
          item.conversationId,
          title: item.title,
          peerId: item.participant?.userId,
          image: httpsImage,
          kind: item.type,
        ),
      ),
      leading: Hero(
        tag: item.isGroup
            ? 'group-${item.conversationId}'
            : 'avatar-${item.participant?.userId}',
        child: CircleAvatar(
          radius: 26.r,
          backgroundColor: const Color(0xFFE8EEF8),
          backgroundImage: httpsImage == null
              ? null
              : CachedNetworkImageProvider(httpsImage),
          child: httpsImage == null
              ? Icon(
                  item.isGroup ? Icons.groups_outlined : Icons.person,
                  color: chatInk,
                )
              : null,
        ),
      ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: chatInk,
          fontSize: 16.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        previewText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: const Color(0xFF8B93A7), fontSize: 13.sp),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (preview?.createdAt != null)
            Text(
              chatListTime(preview!.createdAt!, locale, l10n),
              style: TextStyle(color: const Color(0xFF8B93A7), fontSize: 12.sp),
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
  }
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
