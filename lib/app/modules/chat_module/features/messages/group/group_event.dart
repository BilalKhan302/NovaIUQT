import 'package:iuqt/app/core/localization/generated/app_localizations.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/models/group_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/ws_events.dart';

/// Last member list seen for a group, so a later socket event can name
/// someone who just left or was removed.
class GroupNames {
  static final _members = <String, List<GroupMember>>{};

  static List<GroupMember>? membersOf(String conversationId) =>
      _members[conversationId];

  static void remember(String conversationId, List<GroupMember> members) {
    if (conversationId.isEmpty) return;
    _members[conversationId] = members;
  }
}

/// Drops someone the admin removed or who left, even when the payload still
/// lists them or omits the member array.
GroupResponse groupAfterEvent(
  GroupChangedEvent event,
  List<GroupMember>? previous,
) {
  final raw = event.group;
  if (raw == null) {
    throw StateError('Group event is missing the group');
  }
  final removing =
      event.name == 'group.member_removed' || event.name == 'group.member_left';
  if (!removing) return raw;
  var drop = event.changedUserIds.where((id) => id.isNotEmpty).toSet();
  if (drop.isEmpty && previous != null && raw.members.isNotEmpty) {
    final now = raw.members.map((member) => member.userId).toSet();
    drop = {
      for (final member in previous)
        if (!now.contains(member.userId)) member.userId,
    };
  }
  if (drop.isEmpty) return raw;
  final source = raw.members.isEmpty ? previous : raw.members;
  if (source == null || source.isEmpty) return raw;
  return raw.replaceMembers(
    [
      for (final member in source)
        if (!drop.contains(member.userId)) member,
    ],
    participants: [
      for (final id in raw.participants)
        if (!drop.contains(id)) id,
    ],
  );
}

ChatMessageItem groupCreatedNotice(GroupResponse group) {
  final at = DateTime.now().toUtc();
  return ChatMessageItem(
    id: 'event-${group.id}-created',
    conversationId: group.id,
    senderId: '',
    messageType: 'system',
    status: 'sent',
    content: 'ge|created|1|0||',
    createdAt: at,
  );
}

/// One centered notice in a group chat, such as "Ada added Sam".
List<ChatMessageItem> buildGroupEvents({
  required GroupChangedEvent event,
  required List<GroupMember>? previous,
  required String? myId,
}) {
  final group = event.group;
  if (group == null) return const [];
  final names = <String, String>{};
  void take(List<GroupMember>? members) {
    if (members == null) return;
    for (final member in members) {
      final label = member.label;
      if (label.isNotEmpty && label != member.userId) {
        names[member.userId] = _plain(label);
      }
    }
  }

  take(previous);
  take(group.members);
  String labelOf(String id) => names[id] ?? id;

  if (event.name == 'group.updated') {
    if (previous == null) return const [];
    final oldRole = {for (final member in previous) member.userId: member.role};
    final lines = <ChatMessageItem>[];
    for (final member in group.members) {
      final before = oldRole[member.userId];
      if (before == null || before == member.role) continue;
      final mine = member.userId == myId;
      final actor = event.actorId;
      final actorSelf = actor != null && actor == myId;
      final kind = member.role == 'admin' ? 'admin' : 'demoted';
      lines.add(
        _line(
          group: group,
          kind: kind,
          actorSelf: actorSelf && !mine,
          targetSelf: mine,
          actor: actor == null || actor == member.userId ? '' : labelOf(actor),
          names: mine ? const [] : [labelOf(member.userId)],
          stamp: '${member.userId}-$kind',
        ),
      );
    }
    return lines;
  }

  if (event.name != 'group.member_added' &&
      event.name != 'group.member_removed' &&
      event.name != 'group.member_left') {
    return const [];
  }

  var affected = event.changedUserIds.where((id) => id.isNotEmpty).toList();
  if (affected.isEmpty && previous != null) {
    final oldIds = previous.map((member) => member.userId).toSet();
    final newIds = group.members.map((member) => member.userId).toSet();
    affected = switch (event.name) {
      'group.member_added' => newIds.difference(oldIds).toList(),
      _ => oldIds.difference(newIds).toList(),
    };
  }
  if (affected.isEmpty &&
      event.name == 'group.member_left' &&
      event.actorId != null &&
      event.actorId!.isNotEmpty) {
    affected = [event.actorId!];
  }
  if (affected.isEmpty) return const [];

  final actor = event.actorId;
  final joined = event.name == 'group.member_added' &&
      ((actor != null && affected.length == 1 && affected.first == actor) ||
          actor == null && affected.length == 1);
  final left = event.name == 'group.member_left';
  if (joined || left) {
    return [
      for (final id in affected)
        _line(
          group: group,
          kind: left ? 'left' : 'joined',
          actorSelf: id == myId,
          targetSelf: false,
          actor: '',
          names: id == myId ? const [] : [labelOf(id)],
          stamp: '${left ? 'left' : 'joined'}-$id',
        ),
    ];
  }

  final actorSelf = actor != null && actor == myId;
  final targetSelf = myId != null && affected.contains(myId);
  final others = [
    for (final id in affected)
      if (id != myId) labelOf(id),
  ];
  final kind = event.name == 'group.member_removed' ? 'removed' : 'added';
  return [
    _line(
      group: group,
      kind: kind,
      actorSelf: actorSelf,
      targetSelf: targetSelf,
      actor: actor == null || actorSelf ? '' : labelOf(actor),
      names: others,
      stamp: '$kind-${affected.join(',')}',
    ),
  ];
}

String groupEventLabel(AppLocalizations l10n, String raw) {
  final parts = raw.split('|');
  if (parts.length < 6 || parts.first != 'ge') return raw;
  final kind = parts[1];
  final actorSelf = parts[2] == '1';
  final targetSelf = parts[3] == '1';
  final actor = parts[4];
  final names = parts[5].isEmpty ? '' : parts[5].split('\u001f').join(', ');
  return switch (kind) {
    'added' when actorSelf => l10n.chatEventYouAdded(names),
    'added' when targetSelf && names.isEmpty => l10n.chatEventAddedYou(actor),
    'added' when targetSelf => l10n.chatEventAddedYouAnd(actor, names),
    'added' when actor.isEmpty => l10n.chatEventJoined(names),
    'added' => l10n.chatEventAdded(actor, names),
    'joined' when actorSelf => l10n.chatEventYouJoined,
    'joined' => l10n.chatEventJoined(names),
    'removed' when actorSelf => l10n.chatEventYouRemoved(names),
    'removed' when targetSelf && names.isEmpty => l10n.chatEventRemovedYou(actor),
    'removed' when targetSelf => l10n.chatEventRemovedYouAnd(actor, names),
    'removed' when actor.isEmpty => l10n.chatEventRemovedUnknown(names),
    'removed' => l10n.chatEventRemoved(actor, names),
    'created' => l10n.chatEventYouCreated,
    'left' when actorSelf => l10n.chatEventYouLeft,
    'left' => l10n.chatEventLeft(names),
    'admin' when targetSelf =>
      actor.isEmpty ? l10n.chatEventYouAreAdmin : l10n.chatEventMadeYouAdmin(actor),
    'admin' when actorSelf => l10n.chatEventYouMadeAdmin(names),
    'admin' when actor.isEmpty => l10n.chatEventNowAdmin(names),
    'admin' => l10n.chatEventMadeAdmin(actor, names),
    'demoted' when targetSelf => l10n.chatEventYouDemoted,
    'demoted' => l10n.chatEventDemoted(names),
    _ => raw,
  };
}

ChatMessageItem _line({
  required GroupResponse group,
  required String kind,
  required bool actorSelf,
  required bool targetSelf,
  required String actor,
  required List<String> names,
  required String stamp,
}) {
  final at = group.updatedAt ?? DateTime.now().toUtc();
  final encoded =
      'ge|$kind|${actorSelf ? 1 : 0}|${targetSelf ? 1 : 0}|${_plain(actor)}|${names.map(_plain).join('\u001f')}';
  return ChatMessageItem(
    id: 'event-${group.id}-$stamp-${at.toUtc().millisecondsSinceEpoch}',
    conversationId: group.id,
    senderId: '',
    messageType: 'system',
    status: 'sent',
    content: encoded,
    createdAt: at,
  );
}

String _plain(String value) =>
    value.replaceAll('|', ' ').replaceAll('\u001f', ' ').trim();
