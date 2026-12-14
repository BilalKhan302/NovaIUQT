import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/localization/generated/app_localizations.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/viewmodels/conversation_list_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/viewmodels/thread_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'call_models.dart';

final _loggedCallIds = <String>{};

class CallLogText {
  const CallLogText({required this.media, required this.reason});

  final String media;
  final String reason;

  bool get video => media == 'video';

  static CallLogText parse(String? content) {
    final parts = (content ?? '').split('|');
    if (parts.length < 2) {
      return const CallLogText(media: 'voice', reason: 'ended');
    }
    return CallLogText(
      media: parts.first == 'video' ? 'video' : 'voice',
      reason: parts[1],
    );
  }

  String encode() => '${video ? 'video' : 'voice'}|$reason';
}

String callLogReason(CallRecord call) {
  final reason = (call.endedReason ?? '').toLowerCase();
  if (reason == 'missed' || reason == 'timeout' || reason == 'no_answer') {
    return 'missed';
  }
  if (reason == 'declined' || reason == 'rejected') return 'declined';
  if (reason == 'busy') return 'busy';
  if (reason == 'cancelled') return 'cancelled';
  if (reason == 'completed' || (call.durationSeconds ?? 0) > 0) return 'completed';
  if (call.isEnded) return 'ended';
  return '';
}

String callLogPreview(AppLocalizations l10n, String? content, int? seconds) {
  final parsed = CallLogText.parse(content);
  final kind = parsed.video ? l10n.callVideo : l10n.callVoice;
  return '$kind · ${callLogDetail(l10n, parsed, seconds)}';
}

String callLogDetail(AppLocalizations l10n, CallLogText parsed, int? seconds) {
  return switch (parsed.reason) {
    'missed' => l10n.callMissed,
    'declined' => l10n.callDeclined,
    'cancelled' => l10n.callCancelled,
    'busy' => l10n.callBusy,
    'completed' => _completed(l10n, seconds),
    _ => l10n.callEnded,
  };
}

String _completed(AppLocalizations l10n, int? seconds) {
  if (seconds == null || seconds <= 0) return l10n.callCompleted;
  final minutes = seconds ~/ 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return l10n.callCompletedWithDuration('$minutes:$rest');
}

MessageSender? _caller(CallRecord call) {
  for (final person in call.participants) {
    if (person.userId != call.createdBy) continue;
    return MessageSender(
      userId: person.userId,
      username: person.username,
      displayName: person.displayName,
      profileImage: person.profileImage,
    );
  }
  final id = call.createdBy;
  if (id == null || id.isEmpty) return null;
  return MessageSender(userId: id);
}

ChatMessageItem callLogItem({
  required CallRecord call,
  required String conversationId,
  required String reason,
  int? durationSeconds,
}) {
  final text = CallLogText(media: call.isVideo ? 'video' : 'voice', reason: reason);
  final caller = _caller(call);
  return ChatMessageItem(
    id: 'call-${call.id}',
    conversationId: conversationId,
    senderId: call.createdBy ?? '',
    sender: caller,
    messageType: 'call',
    content: text.encode(),
    status: 'sent',
    createdAt: call.createdAt ?? DateTime.now(),
    durationSeconds: durationSeconds ?? call.durationSeconds,
  );
}

Future<void> publishCallLog(
  Ref ref, {
  required CallRecord call,
  required String reason,
  int? durationSeconds,
  String? conversationHint,
}) async {
  if (call.id.isEmpty || reason.isEmpty || !_loggedCallIds.add(call.id)) return;
  final conversationId = await resolveCallConversation(
    ref,
    call,
    hint: conversationHint,
  );
  if (conversationId == null || conversationId.isEmpty) {
    _loggedCallIds.remove(call.id);
    return;
  }
  final item = callLogItem(
    call: call,
    conversationId: conversationId,
    reason: reason,
    durationSeconds: durationSeconds,
  );
  final thread = threadProvider(conversationId);
  if (ref.exists(thread)) {
    await ref.read(thread.notifier).rememberCall(item);
  } else {
    await ref.read(chatStoreProvider).saveMessages([item.toHistory()]);
  }
  if (ref.exists(conversationListProvider)) {
    ref.read(conversationListProvider.notifier).applyCallPreview(item);
  }
}

Future<void> publishPastCalls(Ref ref, List<CallRecord> calls) async {
  for (final call in calls) {
    final reason = callLogReason(call);
    if (reason.isEmpty) continue;
    await publishCallLog(ref, call: call, reason: reason);
  }
}

Future<String?> resolveCallConversation(
  Ref ref,
  CallRecord call, {
  String? hint,
}) async {
  final explicit = call.conversationId;
  if (explicit != null && explicit.isNotEmpty) return explicit;
  if (hint != null && hint.isNotEmpty) return hint;
  if (call.isGroup) return null;
  final me = ref.read(sessionProvider).value?.profile?.id;
  final peers = <String>{
    if (call.createdBy != null && call.createdBy != me) call.createdBy!,
    for (final person in call.participants)
      if (person.userId.isNotEmpty && person.userId != me) person.userId,
  };
  if (peers.isEmpty) return null;
  final conversations = await ref.read(chatStoreProvider).conversations();
  for (final item in conversations) {
    if (item.isGroup) continue;
    final peer = item.participant?.userId;
    if (peer != null && peers.contains(peer)) return item.conversationId;
  }
  return null;
}
