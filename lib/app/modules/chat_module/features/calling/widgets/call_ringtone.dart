import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../viewmodels/call_controller.dart';

/// Plays the incoming or outgoing tone from the existing call phase.
/// It does not touch LiveKit, signaling, or the call controller.
class CallRingtoneHost extends ConsumerStatefulWidget {
  const CallRingtoneHost({super.key});

  @override
  ConsumerState<CallRingtoneHost> createState() => _CallRingtoneHostState();
}

class _CallRingtoneHostState extends ConsumerState<CallRingtoneHost>
    with WidgetsBindingObserver {
  final _player = AudioPlayer();
  String? _want;
  var _ticket = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_sync(ref.read(callControllerProvider)));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _want == null) return;
    if (_player.playing) return;
    unawaited(_sync(ref.read(callControllerProvider), force: true));
  }

  Future<void> _sync(CallState state, {bool force = false}) async {
    final want = switch (state.phase) {
      CallPhase.incoming => 'incoming',
      CallPhase.outgoing => 'outgoing',
      _ => null,
    };
    if (!force && want == _want) return;
    _want = want;
    final ticket = ++_ticket;
    try {
      await _player.stop();
    } catch (_) {}
    if (!mounted || ticket != _ticket || want == null) return;
    try {
      await _player.setAsset(
        want == 'incoming'
            ? 'assets/audio/ringtones/incoming.wav'
            : 'assets/audio/ringtones/outgoing.wav',
      );
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(want == 'incoming' ? 0.9 : 0.45);
      if (!mounted || ticket != _ticket) return;
      await _player.play();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(callControllerProvider, (_, next) => unawaited(_sync(next)));
    return const SizedBox.shrink();
  }
}
