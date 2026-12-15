import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/models/conversation_models.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';

class ShareTarget {
  const ShareTarget.user(this.id, this.label) : conversation = false;
  const ShareTarget.chat(this.id, this.label) : conversation = true;

  final String id;
  final String label;
  final bool conversation;
}

Future<List<ShareTarget>?> showDestinationPicker(
  BuildContext context, {
  required String title,
  String? excludeConversationId,
  bool includeSelf = false,
}) {
  return showModalBottomSheet<List<ShareTarget>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _PickerSheet(
      title: title,
      excludeConversationId: excludeConversationId,
      includeSelf: includeSelf,
    ),
  );
}

class _PickerSheet extends ConsumerStatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.includeSelf,
    this.excludeConversationId,
  });

  final String title;
  final String? excludeConversationId;
  final bool includeSelf;

  @override
  ConsumerState<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends ConsumerState<_PickerSheet> {
  final _chosen = <String, ShareTarget>{};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final me = ref.watch(sessionProvider).value?.profile;
    final friends = ref.watch(contactsProvider).value?.friends ?? const [];
    final chats = ref.watch(conversationListProvider).value?.items ?? const <ConversationSummary>[];
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        height: 520.h,
        decoration: BoxDecoration(
          color: tonePage(context),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
        ),
        child: Column(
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
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        color: toneInk(context, const Color(0xFF241B4B)),
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${_chosen.length}/5',
                    style: TextStyle(color: AppColors.gradientViolet, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  if (widget.includeSelf && me != null)
                    _line(
                      context,
                      id: 'user:${me.id}',
                      label: l10n.chatMyContact,
                      target: ShareTarget.user(me.id, me.label),
                    ),
                  for (final friend in friends)
                    _line(
                      context,
                      id: 'user:${friend.id}',
                      label: friend.label,
                      target: ShareTarget.user(friend.id, friend.label),
                    ),
                  for (final chat in chats)
                    if (chat.conversationId != widget.excludeConversationId)
                      _line(
                        context,
                        id: 'chat:${chat.conversationId}',
                        label: chat.title,
                        target: ShareTarget.chat(chat.conversationId, chat.title),
                      ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
              child: SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppColors.brandGradientHorizontal,
                    borderRadius: BorderRadius.circular(22.r),
                  ),
                  child: TextButton(
                    onPressed: _chosen.isEmpty
                        ? null
                        : () => Navigator.pop(context, _chosen.values.toList()),
                    child: Text(
                      l10n.commonSend,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(
    BuildContext context, {
    required String id,
    required String label,
    required ShareTarget target,
  }) {
    final selected = _chosen.containsKey(id);
    return CheckboxListTile(
      value: selected,
      activeColor: AppColors.gradientViolet,
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      onChanged: (value) {
        setState(() {
          if (value == true) {
            if (_chosen.length >= 5) return;
            _chosen[id] = target;
          } else {
            _chosen.remove(id);
          }
        });
      },
    );
  }
}
