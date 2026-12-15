import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/apis/contact_repositories.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/friend_models.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';

class ContactCard extends ConsumerWidget {
  const ContactCard({required this.contact, super.key});

  final SharedContact contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Container(
      width: 220.w,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21.r,
                backgroundImage: contact.profileImage == null
                    ? null
                    : cachedUserImage(contact.profileImage!),
                child: contact.profileImage == null
                    ? Text(contact.label.isEmpty ? '?' : contact.label[0])
                    : null,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contact.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.sp,
                      ),
                    ),
                    Text(
                      l10n.chatContactCard,
                      style: TextStyle(color: const Color(0xFF8B93A7), fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => _open(context, ref),
              child: Text(
                contact.isFriend ? l10n.chatMessageContact : l10n.chatAddFriend,
                style: const TextStyle(
                  color: AppColors.gradientViolet,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    try {
      if (!contact.isFriend) {
        final request = await ref.read(friendRepositoryProvider).send(contact.userId);
        ref.read(contactsProvider.notifier).rememberSent(
          SentFriendRequest(
            id: request.id,
            receiverId: contact.userId,
            username: contact.username,
            displayName: contact.displayName,
            profileImage: contact.profileImage,
            createdAt: request.createdAt ?? DateTime.now(),
          ),
        );
        unawaited(ref.read(contactsProvider.notifier).refreshRequests(force: true));
        if (context.mounted) context.showMessage(context.l10n.chatAddFriend, success: true);
        return;
      }
      final created = await ref
          .read(chatRepositoryProvider)
          .createConversation(contact.userId);
      if (!context.mounted) return;
      context.push(
        AppRoutes.conversationLocation(
          created.id,
          title: contact.label,
          peerId: contact.userId,
          image: contact.profileImage,
        ),
      );
    } on AppFailure catch (failure) {
      if (context.mounted) context.showMessage(failureMessage(context.l10n, failure));
    }
  }
}
