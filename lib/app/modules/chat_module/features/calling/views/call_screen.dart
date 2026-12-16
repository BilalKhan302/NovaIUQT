import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
import '../widgets/call_chrome.dart';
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
    final video = state.call?.isVideo == true || state.cameraOn;
    final videoWindow = video && state.phase == CallPhase.active;
    final width = videoWindow ? 112.0 : 168.0;
    final height = videoWindow ? 168.0 : 86.0;
    final dx = (_offset?.dx ?? size.width - width - 16).clamp(
      8.0,
      size.width - width - 8,
    );
    final dy = (_offset?.dy ?? padding.top + 72).clamp(
      padding.top + 8,
      size.height - height - padding.bottom - 24,
    );
    final caption = state.phase == CallPhase.active
        ? callClock(state.connectedAt)
        : '';
    final dark = Theme.of(context).brightness == Brightness.dark;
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
            elevation: 10,
            color: videoWindow
                ? Colors.black
                : (dark ? const Color(0xFF1A2128) : Colors.white),
            borderRadius: BorderRadius.circular(22),
            child: videoWindow
                ? CallFloatingVideo(
                    room: ref.read(callControllerProvider.notifier).room,
                    mirrorLocal: ref.read(callControllerProvider.notifier).frontCamera,
                  )
                : Container(
                    width: 168,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.gradientViolet.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        CallAvatar(
                          name: state.title,
                          imageUrl: state.imageUrl,
                          size: 36,
                          animate: state.phase == CallPhase.incoming ||
                              state.phase == CallPhase.outgoing,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                state.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: dark ? Colors.white : const Color(0xFF1C2430),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                caption.isEmpty ? context.l10n.callReturn : caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.gradientBlue,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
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
    final heading = state.call?.isVideo == true ? l10n.callVideo : l10n.callVoice;
    final status = switch (state.phase) {
      CallPhase.incoming => l10n.callIncoming,
      CallPhase.outgoing => l10n.callRinging,
      CallPhase.active => state.connectedAt == null
          ? l10n.callConnecting
          : callClock(state.connectedAt),
      CallPhase.ended => state.notice == 'busy' ? l10n.callBusy : l10n.callEnded,
      CallPhase.idle => '',
    };
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = video || dark ? Colors.white : const Color(0xFF1C2430);
    final muted = video ? Colors.white70 : (dark ? Colors.white60 : const Color(0xFF5C6775));
    final myImage = callImageUrl(ref.watch(sessionProvider).value?.profile?.profileImage);
    final ringing = state.phase == CallPhase.incoming || state.phase == CallPhase.outgoing;
    return Material(
      color: Colors.transparent,
      child: CallBackdrop(
        dark: video,
        child: SafeArea(
          child: CallSignals(
            room: controller.room,
            revision: state.mediaRevision,
            builder: (context, levels) {
              final remoteLevel = levels.entries
                  .where((entry) => entry.key != me)
                  .fold<double>(0, (best, entry) => entry.value > best ? entry.value : best);
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 320),
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, (1 - value) * 16),
                    child: child,
                  ),
                ),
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
                        video: video,
                        myImage: myImage,
                        levels: levels,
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
                            CallAvatar(
                              name: state.title,
                              imageUrl: state.imageUrl,
                              animate: ringing,
                              speaking: state.phase == CallPhase.active && remoteLevel > 0,
                              level: remoteLevel,
                            ),
                            SizedBox(height: 18.h),
                            Text(
                              state.title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 28.sp,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              status,
                              style: TextStyle(
                                color: muted,
                                fontSize: 16.sp,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            if (state.phase == CallPhase.active && remoteLevel > 0) ...[
                              SizedBox(height: 12.h),
                              CallWaveform(level: remoteLevel, color: AppColors.gradientViolet),
                            ],
                          ],
                        ),
                      ),
                    if (showChrome)
                      Positioned(
                        top: 8,
                        left: 12,
                        right: 12,
                        child: Row(
                          children: [
                            _ChromeButton(
                              icon: Icons.arrow_back_ios_new,
                              onPressed: controller.minimize,
                              light: !video,
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    heading,
                                    style: TextStyle(
                                      color: video ? Colors.white : AppColors.gradientBlue,
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (video || grid)
                                    Text(
                                      state.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: muted, fontSize: 13.sp),
                                    ),
                                ],
                              ),
                            ),
                            if (state.phase == CallPhase.active && canAdd)
                              _ChromeButton(
                                icon: Icons.person_add_alt_1,
                                onPressed: () => setState(() => _adding = true),
                                light: !video,
                              )
                            else
                              const SizedBox(width: 42),
                          ],
                        ),
                      ),
                    if (showChrome && video)
                      Positioned(
                        top: 58,
                        right: 16,
                        child: _ChromeButton(
                          icon: Icons.picture_in_picture_alt,
                          onPressed: controller.minimize,
                          light: false,
                        ),
                      ),
                    if (showChrome)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 28.h),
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
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ChromeButton extends StatelessWidget {
  const _ChromeButton({
    required this.icon,
    required this.onPressed,
    required this.light,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: light ? Colors.white : Colors.black.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      elevation: light ? 2 : 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(
            icon,
            size: 18,
            color: light ? const Color(0xFF1C2430) : Colors.white,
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
          CallActionButton(
            icon: Icons.call_end,
            label: l10n.callDecline,
            color: callDeclineColor,
            onPressed: controller.declineIncoming,
          ),
          CallActionButton(
            icon: Icons.call,
            label: l10n.callAccept,
            color: callAcceptColor,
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
    final onVideo = state.phase == CallPhase.active &&
        (state.cameraOn || state.call?.isVideo == true);
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            CallActionButton(
              icon: state.micOn ? Icons.mic : Icons.mic_off,
              label: l10n.callMute,
              filled: !state.micOn,
              onPressed: () => controller.setMuted(state.micOn),
            ),
            CallActionButton(
              icon: state.speakerOn ? Icons.volume_up : Icons.hearing,
              label: l10n.callSpeaker,
              filled: state.speakerOn,
              onPressed: () => controller.setSpeaker(!state.speakerOn),
            ),
            CallActionButton(
              icon: state.cameraOn ? Icons.videocam : Icons.videocam_off,
              label: l10n.callCamera,
              filled: state.cameraOn,
              onPressed: () => controller.setCamera(!state.cameraOn),
            ),
            if (state.cameraOn)
              CallActionButton(
                icon: Icons.cameraswitch,
                label: l10n.callFlip,
                onPressed: controller.flipCamera,
              ),
          ],
        ),
        const SizedBox(height: 22),
        CallActionButton(
          icon: Icons.call_end,
          label: hangLabel,
          color: callDeclineColor,
          onPressed: controller.hangUp,
        ),
      ],
    );
    if (!onVideo) return controls;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
        child: controls,
      ),
    );
  }

}

class _InvitePerson {
  const _InvitePerson({
    required this.id,
    required this.label,
    this.imageUrl = '',
    this.match = '',
  });

  final String id;
  final String label;
  final String imageUrl;
  final String match;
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
  final _search = TextEditingController();
  var _loading = true;
  var _sending = false;
  var _people = const <_InvitePerson>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
              _InvitePerson(
                id: member.userId,
                label: member.label,
                imageUrl: callImageUrl(member.profileImage),
                match: _matchText([
                  member.label,
                  member.username,
                  member.displayName,
                  member.nickname,
                ]),
              ),
        ];
      } else {
        final contacts = await ref.read(contactsProvider.future);
        people = [
          for (final friend in contacts.friends)
            if (!blocked.contains(friend.id))
            _InvitePerson(
              id: friend.id,
              label: friend.label,
              imageUrl: callImageUrl(friend.profileImage),
              match: _matchText([
                friend.label,
                friend.username,
                friend.displayName,
                friend.nickname,
              ]),
            ),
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
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final person in _people)
        if (query.isEmpty || person.match.contains(query)) person,
    ];
    final here = [
      for (final person in widget.call.participants)
        if (person.isJoined || person.isRinging) person,
    ];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final page = dark ? const Color(0xFF1A2128) : Colors.white;
    final ink = dark ? Colors.white : const Color(0xFF1C2430);
    final field = dark ? const Color(0xFF2A333C) : const Color(0xFFF4F6FB);
    final hint = dark ? Colors.white54 : const Color(0xFF9AA3B2);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetRadius = BorderRadius.circular(24);
    final fieldBorder = OutlineInputBorder(
      borderRadius: sheetRadius,
      borderSide: BorderSide.none,
    );
    return Material(
      color: Colors.black54,
      child: Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            height: (MediaQuery.sizeOf(context).height - inset) * 0.72,
            margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            decoration: BoxDecoration(
              color: page,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE4E7EF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.callAddPeople,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onClose,
                        icon: Icon(Icons.close, color: ink),
                      ),
                    ],
                  ),
                ),
                if (here.isNotEmpty)
                  SizedBox(
                    height: 74,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        for (final person in here)
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Column(
                              children: [
                                CallAvatar(
                                  name: person.label,
                                  imageUrl: callImageUrl(person.profileImage),
                                  size: 36,
                                ),
                                Text(
                                  person.label,
                                  style: TextStyle(fontSize: 11, color: ink),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(color: ink, fontSize: 15),
                    cursorColor: AppColors.gradientViolet,
                    decoration: InputDecoration(
                      hintText: l10n.contactsSearchTitle,
                      hintStyle: TextStyle(color: hint),
                      prefixIcon: Icon(Icons.search, color: hint),
                      filled: true,
                      fillColor: field,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: fieldBorder,
                      enabledBorder: fieldBorder,
                      focusedBorder: fieldBorder,
                      disabledBorder: fieldBorder,
                    ),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: callDeclineColor),
                    ),
                  ),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : shown.isEmpty
                      ? Center(
                          child: Text(
                            query.isEmpty ? l10n.callAddEmpty : l10n.contactsNoUser,
                            style: TextStyle(color: ink),
                          ),
                        )
                      : ListView(
                          children: [
                            for (final person in shown)
                              ListTile(
                                onTap: () => setState(() {
                                  if (!_selected.add(person.id)) {
                                    _selected.remove(person.id);
                                  }
                                }),
                                leading: CallAvatar(
                                  name: person.label,
                                  imageUrl: person.imageUrl,
                                  size: 22,
                                ),
                                title: Text(person.label, style: TextStyle(color: ink)),
                                trailing: Icon(
                                  _selected.contains(person.id)
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  color: AppColors.gradientViolet,
                                ),
                              ),
                          ],
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: _selected.isEmpty ? null : AppColors.brandGradientHorizontal,
                      color: _selected.isEmpty ? const Color(0xFFE4E7EF) : null,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: _selected.isEmpty || _sending ? null : _add,
                        child: Text(
                          _sending ? l10n.callAdd : '${l10n.callAdd} (${_selected.length})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}

String _matchText(List<String?> parts) {
  return parts
      .map((part) => part?.trim().toLowerCase() ?? '')
      .where((part) => part.isNotEmpty)
      .join(' ');
}

