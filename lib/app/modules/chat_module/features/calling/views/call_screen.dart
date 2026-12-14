import 'dart:async';

import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/errors/failure_message.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_router.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/features/auth/session/viewmodels/session_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/contacts/viewmodels/contacts_controller.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/group/apis/group_repository.dart';
import '../models/call_models.dart';
import '../viewmodels/call_controller.dart';
import '../widgets/call_backdrop.dart';
import '../widgets/call_stage.dart';
import 'call_kill_bridge.dart';

class CallOverlay extends ConsumerWidget {
  const CallOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(callControllerProvider, (previous, next) {
      unawaited(CallKillBridge.sync(ref, next));
      final opening = next.visible && (previous == null || !previous.visible);
      if (opening) {
        FocusManager.instance.primaryFocus?.unfocus();
        Navigator.maybeOf(context, rootNavigator: true)?.popUntil(
          (route) => route is! PopupRoute,
        );
      }
      final minimized = next.minimized && (previous == null || !previous.minimized);
      if (minimized) {
        Navigator.maybeOf(context, rootNavigator: true)?.popUntil(
          (route) => route is! PopupRoute,
        );
      }
      final notice = next.remoteNotice;
      if (notice == null || notice == previous?.remoteNotice) return;
      final l10n = context.l10n;
      final named = notice.name.trim();
      final message = named.isEmpty
          ? l10n.callRemoteEndedUnknown
          : switch (notice.kind) {
              'cancelled' => l10n.callRemoteCancelled(named),
              'declined' => l10n.callRemoteDeclined(named),
              _ => l10n.callRemoteEnded(named),
            };
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(message)),
      );
      ref.read(callControllerProvider.notifier).clearRemoteNotice();
    });
    final call = ref.watch(callControllerProvider);
    if (!call.visible) return const SizedBox.shrink();
    if (call.minimized) return const _CallReturnButton();
    return const Positioned.fill(
      child: _KeepCallOnBack(child: CallScreen()),
    );
  }
}

class _KeepCallOnBack extends ConsumerStatefulWidget {
  const _KeepCallOnBack({required this.child});

  final Widget child;

  @override
  ConsumerState<_KeepCallOnBack> createState() => _KeepCallOnBackState();
}

class _KeepCallOnBackState extends ConsumerState<_KeepCallOnBack> {
  BackButtonDispatcher? _dispatcher;
  Listenable? _routes;
  late final Future<bool> Function() _onBack = _handleBack;

  Future<bool> _handleBack() async {
    final navigator = Navigator.maybeOf(context, rootNavigator: true);
    Route<dynamic>? top;
    navigator?.popUntil((route) {
      top = route;
      return true;
    });
    if (top is PopupRoute) {
      navigator?.pop();
      return true;
    }
    ref.read(callControllerProvider.notifier).minimize();
    return true;
  }

  void _claim() => _dispatcher?.takePriority();

  @override
  void initState() {
    super.initState();
    final router = ref.read(routerProvider);
    _routes = router.routerDelegate;
    _routes?.addListener(_claim);
    _dispatcher = router.backButtonDispatcher.createChildBackButtonDispatcher()
      ..addCallback(_onBack)
      ..takePriority();
  }

  @override
  void dispose() {
    _routes?.removeListener(_claim);
    _dispatcher?.removeCallback(_onBack);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _CallReturnButton extends ConsumerStatefulWidget {
  const _CallReturnButton();

  @override
  ConsumerState<_CallReturnButton> createState() => _CallReturnButtonState();
}

class _CallReturnButtonState extends ConsumerState<_CallReturnButton> {
  Timer? _ticker;
  Offset? _offset;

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
    final state = ref.watch(callControllerProvider);
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    const button = 64.0;
    final video = state.call?.isVideo == true || state.cameraOn;
    final videoWindow = video && state.phase == CallPhase.active;
    final width = videoWindow ? 112.0 : button;
    final height = videoWindow ? 168.0 : button;
    final dx = (_offset?.dx ?? size.width - width - 16).clamp(
      8.0,
      size.width - width - 8,
    );
    final dy = (_offset?.dy ?? padding.top + 72).clamp(
      padding.top + 8,
      size.height - height - padding.bottom - 24,
    );
    final icon = switch (state.phase) {
      CallPhase.incoming => Icons.ring_volume,
      CallPhase.outgoing => Icons.call_made,
      _ => video ? Icons.videocam : Icons.call,
    };
    final caption = state.phase == CallPhase.active
        ? _clock(state.connectedAt)
        : '';
    return Positioned(
      left: dx,
      top: dy,
      child: GestureDetector(
        onTap: () => ref.read(callControllerProvider.notifier).showCall(),
        onPanUpdate: (details) {
          setState(() {
            _offset = Offset(dx + details.delta.dx, dy + details.delta.dy);
          });
        },
        child: Semantics(
          button: true,
          label: context.l10n.callReturn,
          child: Material(
            elevation: 8,
            color: videoWindow ? Colors.black : AppColors.gradientViolet,
            borderRadius: BorderRadius.circular(18),
            child: videoWindow
                ? CallFloatingVideo(
                    room: ref.read(callControllerProvider.notifier).room,
                    mirrorLocal: ref.read(callControllerProvider.notifier).frontCamera,
                  )
                : SizedBox(
              width: button,
              height: button,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 26),
                  if (caption.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key});

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  Timer? _ticker;
  var _adding = false;
  var _chrome = true;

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
    final people = state.call?.participants.length ?? 0;
    final grid = group || people > 2 || (video && remotes > 1);
    final showChrome = !video || _chrome;
    final canAdd = state.call?.isActive == true || (state.call?.joinedCount ?? 0) >= 2;
    final status = switch (state.phase) {
      CallPhase.incoming => state.call?.isVideo == true ? l10n.callVideo : l10n.callVoice,
      CallPhase.outgoing => l10n.callRinging,
      CallPhase.active => state.connectedAt == null
          ? l10n.callConnecting
          : _clock(state.connectedAt),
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
              if (grid)
                CallRoster(
                  call: state.call,
                  room: controller.room,
                  myId: me,
                  remoteMuted: state.remoteMuted,
                  mirrorLocal: controller.frontCamera,
                  chrome: showChrome,
                  onTileTap: video
                      ? () => setState(() => _chrome = !_chrome)
                      : null,
                )
              else if (video)
                CallPrivateVideo(
                  room: controller.room,
                  remoteMuted: state.remoteMuted,
                  mirrorLocal: controller.frontCamera,
                  onStageTap: () => setState(() => _chrome = !_chrome),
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
              if (showChrome)
                Positioned(
                top: 4,
                left: 4,
                child: IconButton(
                  onPressed: controller.minimize,
                  icon: Icon(
                    Icons.arrow_back_ios_new,
                    color: video ? Colors.white : const Color(0xFF1C2430),
                  ),
                ),
              ),
              if (showChrome && video)
                Positioned(
                  top: 4,
                  right: state.phase == CallPhase.active && canAdd ? 52 : 4,
                  child: IconButton(
                    onPressed: controller.minimize,
                    icon: Icon(
                      Icons.picture_in_picture_alt,
                      color: video ? Colors.white : const Color(0xFF1C2430),
                    ),
                  ),
                ),
              if (showChrome && state.phase == CallPhase.active && canAdd)
                Positioned(
                  top: 4,
                  right: 4,
                  child: IconButton(
                    onPressed: () => setState(() => _adding = true),
                    icon: Icon(
                      Icons.person_add_alt_1,
                      color: video ? Colors.white : const Color(0xFF1C2430),
                    ),
                  ),
                ),
              if (showChrome && (video || grid))
                Positioned(
                  top: 12,
                  left: 56,
                  right: 56,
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
              if (showChrome)
                Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                  child: _Controls(state: state),
                ),
              ),
              if (_adding && state.call != null)
                _AddPeoplePanel(
                  call: state.call!,
                  onClose: () => setState(() => _adding = false),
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
            if (state.cameraOn)
              _RoundButton(
                icon: Icons.cameraswitch,
                label: l10n.callFlip,
                onPressed: controller.flipCamera,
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

}

class _InvitePerson {
  const _InvitePerson({required this.id, required this.label});

  final String id;
  final String label;
}

class _AddPeoplePanel extends ConsumerStatefulWidget {
  const _AddPeoplePanel({required this.call, required this.onClose});

  final CallRecord call;
  final VoidCallback onClose;

  @override
  ConsumerState<_AddPeoplePanel> createState() => _AddPeoplePanelState();
}

class _AddPeoplePanelState extends ConsumerState<_AddPeoplePanel> {
  final _selected = <String>{};
  var _loading = true;
  var _sending = false;
  var _people = const <_InvitePerson>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final call = widget.call;
      final blocked = <String>{
        for (final person in call.participants)
          if (person.isJoined || person.isRinging) person.userId,
      };
      final me = ref.read(sessionProvider).value?.profile?.id;
      if (me != null) blocked.add(me);
      final List<_InvitePerson> people;
      final conversationId = call.conversationId;
      if (call.isGroup && conversationId != null && conversationId.isNotEmpty) {
        final group = await ref.read(groupRepositoryProvider).get(conversationId);
        people = [
          for (final member in group.members)
            if (member.userId.isNotEmpty && !blocked.contains(member.userId))
              _InvitePerson(id: member.userId, label: member.label),
        ];
      } else {
        final contacts = await ref.read(contactsProvider.future);
        people = [
          for (final friend in contacts.friends)
            if (!blocked.contains(friend.id))
              _InvitePerson(id: friend.id, label: friend.label),
        ];
      }
      if (!mounted) return;
      setState(() {
        _people = people;
        _loading = false;
      });
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _error = failureMessage(context.l10n, failure);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    if (_selected.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(callControllerProvider.notifier).invite(_selected.toList());
      if (mounted) widget.onClose();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = failure.serverMessage == 'call_not_active'
            ? context.l10n.callAddAfterAnswer
            : failureMessage(context.l10n, failure);
      });
    } catch (_) {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: Colors.black54,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: widget.onClose,
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                      child: Text(
                        l10n.callAddPeople,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1C2430),
                        ),
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Color(0xFFE5484D)),
                        ),
                      ),
                    Expanded(
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : _people.isEmpty
                          ? Center(child: Text(l10n.callAddEmpty))
                          : ListView(
                              children: [
                                for (final person in _people)
                                  ListTile(
                                    onTap: () => setState(() {
                                      if (!_selected.add(person.id)) {
                                        _selected.remove(person.id);
                                      }
                                    }),
                                    leading: Icon(
                                      _selected.contains(person.id)
                                          ? Icons.check_circle
                                          : Icons.circle_outlined,
                                      color: const Color(0xFF682BFC),
                                    ),
                                    title: Text(person.label),
                                  ),
                              ],
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: FilledButton(
                        onPressed: _selected.isEmpty || _sending ? null : _add,
                        child: Text(
                          _sending ? l10n.callAdd : '${l10n.callAdd} (${_selected.length})',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
      backgroundImage: imageUrl.startsWith('http') ? cachedUserImage(imageUrl) : null,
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
