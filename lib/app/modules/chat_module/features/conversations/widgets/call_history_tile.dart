import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../calling/models/call_models.dart';
import '../../calling/viewmodels/call_controller.dart';
import 'chat_list_style.dart';

class CallHistoryTile extends ConsumerWidget {
  const CallHistoryTile({required this.call, required this.me, super.key});

  final CallRecord call;
  final String? me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final peer = _otherParty(call, me);
    final title = call.isGroup ? l10n.callGroupTitle : (peer?.label ?? call.id);
    final outcome = _outcome(call, me);
    final tone = _tone(outcome);
    final image = callImageUrl(peer?.profileImage);
    final httpsImage = image.startsWith('https') ? image : null;
    final when = call.createdAt ?? call.answeredAt ?? call.ringingExpiresAt;
    final locale = Localizations.localeOf(context).toString();
    final outgoing = me != null && me!.isNotEmpty && call.createdBy == me;
    final initial = title.isEmpty ? '?' : title.characters.first.toUpperCase();
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      onTap: call.conversationId == null || call.conversationId!.isEmpty
          ? null
          : () => context.push(
              AppRoutes.conversationLocation(
                call.conversationId!,
                title: title,
                peerId: peer?.userId,
                image: httpsImage,
                kind: call.type,
              ),
            ),
      leading: CircleAvatar(
        radius: 24.r,
        backgroundColor: const Color(0xFFE6E8EE),
        backgroundImage: httpsImage == null
            ? null
            : cachedUserImage(httpsImage),
        child: httpsImage == null
            ? Text(
                initial,
                style: TextStyle(
                  color: toneInk(context, chatInk),
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                ),
              )
            : null,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: tone.name,
          fontSize: 16.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Row(
        children: [
          Icon(
            outgoing ? Icons.call_made_rounded : Icons.call_received_rounded,
            size: 14.r,
            color: tone.mark,
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: Text(
              _detail(when, locale, outcome, call.durationSeconds, l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: toneMuted(context, const Color(0xFF8B93A7)),
                fontSize: 12.sp,
              ),
            ),
          ),
        ],
      ),
      trailing: Material(
        color: tone.mark.withValues(alpha: 0.12),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _callAgain(ref, title, httpsImage, peer?.userId),
          child: SizedBox(
            width: 36.r,
            height: 36.r,
            child: Icon(Icons.phone_rounded, color: tone.mark, size: 18.r),
          ),
        ),
      ),
    );
  }

  void _callAgain(WidgetRef ref, String title, String? image, String? peerId) {
    final calls = ref.read(callControllerProvider.notifier);
    if (call.isGroup) {
      final id = call.conversationId;
      if (id == null || id.isEmpty) return;
      calls.startGroup(
        conversationId: id,
        mediaMode: call.mediaMode,
        title: title,
        imageUrl: image,
      );
      return;
    }
    if (peerId == null || peerId.isEmpty) return;
    calls.startPrivate(
      calleeId: peerId,
      mediaMode: call.mediaMode,
      title: title,
      imageUrl: image,
      conversationId: call.conversationId,
    );
  }
}

class _Tone {
  const _Tone(this.name, this.mark);
  final Color name;
  final Color mark;
}

enum _Outcome {
  missed,
  declined,
  busy,
  cancelled,
  completed,
  incoming,
  outgoing,
}

_Outcome _outcome(CallRecord call, String? me) {
  final reason = (call.endedReason ?? '').toLowerCase();
  if (reason == 'missed' || reason == 'timeout' || reason == 'no_answer') {
    return _Outcome.missed;
  }
  if (reason == 'declined' || reason == 'rejected') return _Outcome.declined;
  if (reason == 'busy') return _Outcome.busy;
  if (reason == 'cancelled') return _Outcome.cancelled;
  if (reason == 'completed' || (call.durationSeconds ?? 0) > 0) {
    return _Outcome.completed;
  }
  final outgoing = me != null && me.isNotEmpty && call.createdBy == me;
  return outgoing ? _Outcome.outgoing : _Outcome.incoming;
}

_Tone _tone(_Outcome outcome) {
  return switch (outcome) {
    _Outcome.missed ||
    _Outcome.declined => _Tone(AppColors.danger, AppColors.danger),
    _Outcome.busy => const _Tone(chatInk, AppColors.amber),
    _ => const _Tone(chatInk, AppColors.success),
  };
}

String _detail(
  DateTime? when,
  String locale,
  _Outcome outcome,
  int? durationSeconds,
  AppLocalizations l10n,
) {
  final stamp = when == null
      ? ''
      : DateFormat('MMM d, hh:mm a', locale).format(when.toLocal());
  final status = switch (outcome) {
    _Outcome.missed => l10n.callMissed,
    _Outcome.declined => l10n.callDeclined,
    _Outcome.busy => l10n.callBusy,
    _Outcome.cancelled => l10n.callCancelled,
    _Outcome.completed => _completed(durationSeconds, l10n),
    _Outcome.outgoing => l10n.callOutgoing,
    _Outcome.incoming => l10n.callIncoming,
  };
  if (stamp.isEmpty) return status;
  return '$stamp · $status';
}

String _completed(int? seconds, AppLocalizations l10n) {
  if (seconds == null || seconds <= 0) return l10n.callCompleted;
  final minutes = seconds ~/ 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return l10n.callCompletedWithDuration('$minutes:$rest');
}

CallParticipant? _otherParty(CallRecord call, String? me) {
  for (final person in call.participants) {
    if (person.userId != me) return person;
  }
  return call.participants.isEmpty ? null : call.participants.first;
}

bool callHistoryMatches(CallRecord call, String? me, String query) {
  if (query.isEmpty) return true;
  final peer = _otherParty(call, me);
  final haystack =
      '${peer?.label ?? ''} ${call.endedReason ?? ''} ${call.status}'
          .toLowerCase();
  return haystack.contains(query);
}
