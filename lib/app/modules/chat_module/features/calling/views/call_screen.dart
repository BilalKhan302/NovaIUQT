import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/modules/auth_module/features/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/models/friend_models.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/viewmodels/group_controller.dart';
import '../viewmodels/call_controller.dart';
import '../widgets/call_backdrop.dart';
import '../widgets/call_stage.dart';

class CallOverlay extends ConsumerWidget {
  const CallOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(callControllerProvider);
    if (!call.visible) return const SizedBox.shrink();
    return const Positioned.fill(child: CallScreen());
  }
}

class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key});

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(callControllerProvider);
    final controller = ref.read(callControllerProvider.notifier);
    final me = ref.watch(sessionProvider).value?.profile?.id;
    final group = state.call?.isGroup == true;
    final video = state.phase == CallPhase.active && (state.cameraOn || state.call?.isVideo == true);
    final remotes = controller.room?.remoteParticipants.length ?? 0;
    final grid = group || (video && remotes > 1);
    final status = switch (state.phase) {
      CallPhase.incoming => state.call?.isVideo == true ? l10n.callVideo : l10n.callVoice,
      CallPhase.outgoing => l10n.callRinging,
      CallPhase.active => _clock(state.connectedAt),
      CallPhase.ended => state.notice == 'busy' ? l10n.callBusy : l10n.callEnded,
      CallPhase.idle => '',
    };
    return Material(
      color: Colors.transparent,
      child: CallBackdrop(
        dark: video,
        child: SafeArea(
          child: Stack(
            children: [
              if (video || grid)
                Positioned(
                  top: 12,
                  left: 20,
                  right: 20,
                  child: Column(
                    children: [
                      Text(
                        state.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(status, style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              if (grid)
                CallRoster(
                  call: state.call,
                  room: controller.room,
                  myId: me,
                  remoteMuted: state.remoteMuted,
                )
              else if (video)
                CallPrivateVideo(
                  room: controller.room,
                  remoteMuted: state.remoteMuted,
                )
              else
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _BigAvatar(name: state.title, imageUrl: state.imageUrl),
                      const SizedBox(height: 18),
                      Text(
                        state.title,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          color: video ? Colors.white : const Color(0xFF1C2430),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(status, style: TextStyle(color: video ? Colors.white70 : const Color(0xFF5C6775))),
                    ],
                  ),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                  child: _Controls(state: state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Controls extends ConsumerWidget {
  const _Controls({required this.state});

  final CallState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(callControllerProvider.notifier);
    if (state.phase == CallPhase.incoming) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _RoundButton(
            icon: Icons.call_end,
            label: l10n.callDecline,
            color: const Color(0xFFE5484D),
            onPressed: controller.declineIncoming,
          ),
          _RoundButton(
            icon: Icons.call,
            label: l10n.callAccept,
            color: const Color(0xFF1F8A4C),
            onPressed: state.busy ? null : controller.acceptIncoming,
          ),
        ],
      );
    }
    if (state.phase == CallPhase.ended) return const SizedBox(height: 72);
    final joined = state.call?.joinedCount ?? 1;
    final group = state.call?.isGroup == true;
    final hangLabel = state.phase == CallPhase.outgoing
        ? l10n.commonCancel
        : group && joined > 2
        ? l10n.callLeave
        : l10n.callEnd;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _RoundButton(
              icon: state.micOn ? Icons.mic : Icons.mic_off,
              label: l10n.callMute,
              filled: !state.micOn,
              onPressed: () => controller.setMuted(state.micOn),
            ),
            _RoundButton(
              icon: state.speakerOn ? Icons.volume_up : Icons.hearing,
              label: l10n.callSpeaker,
              filled: state.speakerOn,
              onPressed: () => controller.setSpeaker(!state.speakerOn),
            ),
            _RoundButton(
              icon: state.cameraOn ? Icons.videocam : Icons.videocam_off,
              label: l10n.callCamera,
              filled: state.cameraOn,
              onPressed: () => controller.setCamera(!state.cameraOn),
            ),
            if (state.phase == CallPhase.active)
              _RoundButton(
                icon: Icons.person_add_alt_1,
                label: l10n.callAdd,
                onPressed: () => _invite(context, ref),
              ),
          ],
        ),
        const SizedBox(height: 22),
        _RoundButton(
          icon: Icons.call_end,
          label: hangLabel,
          color: const Color(0xFFE5484D),
          onPressed: controller.hangUp,
        ),
      ],
    );
  }

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    final call = state.call;
    if (call == null) return;
    final friends = ref.read(contactsProvider).value?.friends ?? const <FriendSummary>[];
    final existing = call.participants.map((item) => item.userId).toSet();
    var choices = friends.where((friend) => !existing.contains(friend.id)).toList();
    final conversationId = call.conversationId;
    if (conversationId != null && conversationId.isNotEmpty) {
      final group = ref.read(groupInfoProvider(conversationId)).value;
      if (group != null) {
        final allowed = group.members.map((member) => member.userId).toSet();
        choices = choices.where((friend) => allowed.contains(friend.id)).toList();
      }
    }
    if (!context.mounted || choices.isEmpty) return;
    final selected = await showModalBottomSheet<List<String>>(
      context: context,
      showDragHandle: true,
      builder: (context) => _InviteSheet(choices: choices),
    );
    if (selected == null || selected.isEmpty) return;
    await ref.read(callControllerProvider.notifier).invite(selected);
  }
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet({required this.choices});

  final List<FriendSummary> choices;

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                for (final friend in widget.choices)
                  CheckboxListTile(
                    value: _selected.contains(friend.id),
                    title: Text(friend.label),
                    onChanged: (checked) {
                      setState(() {
                        if (checked ?? false) {
                          _selected.add(friend.id);
                        } else {
                          _selected.remove(friend.id);
                        }
                      });
                    },
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: _selected.isEmpty
                  ? null
                  : () => Navigator.pop(context, _selected.toList()),
              child: Text(l10n.callAdd),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final background = color ?? (filled ? const Color(0xFF1C2430) : Colors.white);
    final foreground = color != null || filled ? Colors.white : const Color(0xFF1C2430);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: background,
          shape: const CircleBorder(),
          elevation: 2,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 62,
              height: 62,
              child: Icon(icon, color: foreground),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _BigAvatar extends StatelessWidget {
  const _BigAvatar({required this.name, required this.imageUrl});

  final String name;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return CircleAvatar(
      radius: 64,
      backgroundImage: imageUrl.startsWith('http') ? CachedNetworkImageProvider(imageUrl) : null,
      child: imageUrl.startsWith('http')
          ? null
          : Text(letter, style: const TextStyle(fontSize: 40)),
    );
  }
}

String _clock(DateTime? started) {
  if (started == null) return '';
  final elapsed = DateTime.now().difference(started);
  final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
  final hours = elapsed.inHours;
  if (hours > 0) return '$hours:$minutes:$seconds';
  return '$minutes:$seconds';
}
