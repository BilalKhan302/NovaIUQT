import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';

class VoiceRecordPanel extends StatefulWidget {
  const VoiceRecordPanel({
    required this.onSend,
    required this.onDenied,
    required this.onTooShort,
    super.key,
  });

  final void Function(String path, int seconds) onSend;
  final VoidCallback onDenied;
  final VoidCallback onTooShort;

  @override
  State<VoiceRecordPanel> createState() => _VoiceRecordPanelState();
}

class _VoiceRecordPanelState extends State<VoiceRecordPanel>
    with SingleTickerProviderStateMixin {
  final _recorder = AudioRecorder();
  late final AnimationController _ripple;

  var _holding = false;
  var _fingerDown = false;
  var _started = false;
  var _finishing = false;
  var _overCancel = false;
  var _elapsed = Duration.zero;
  var _session = 0;
  var _releaseCancel = false;
  var _releaseSeconds = 0;
  String? _filePath;
  Timer? _ticker;
  DateTime? _startedAt;

  @override
  void initState() {
    super.initState();
    _ripple = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..repeat();
    _askForMicrophone();
  }

  Future<void> _askForMicrophone() async {
    try {
      final allowed = await _recorder.hasPermission();
      if (!mounted || allowed) return;
      widget.onDenied();
    } catch (_) {
      if (mounted) widget.onDenied();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _session++;
    _fingerDown = false;
    if (_started) _recorder.cancel();
    _recorder.dispose();
    _ripple.dispose();
    super.dispose();
  }

  Future<void> _begin() async {
    if (_fingerDown || _finishing) return;
    _fingerDown = true;
    _releaseSeconds = 0;
    _releaseCancel = false;
    final session = ++_session;
    _startedAt = DateTime.now();
    setState(() {
      _holding = true;
      _overCancel = false;
      _elapsed = Duration.zero;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final started = _startedAt;
      if (!mounted || started == null || !_holding) return;
      setState(() => _elapsed = DateTime.now().difference(started));
    });

    try {
      final allowed = await _recorder.hasPermission();
      if (!mounted || session != _session) return;
      if (!allowed) {
        _clearHold();
        widget.onDenied();
        return;
      }
      final directory = await getTemporaryDirectory();
      final path =
          '${directory.path}/iuqt-voice-${DateTime.now().millisecondsSinceEpoch}.m4a';
      _filePath = path;
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      if (!mounted || session != _session) return;
      _started = true;
      if (!_fingerDown) await _stopAndSend();
    } catch (_) {
      if (!mounted || session != _session) return;
      _clearHold();
      widget.onDenied();
    }
  }

  Future<void> _end() async {
    if (!_fingerDown && !_started) return;
    _fingerDown = false;
    _releaseCancel = _overCancel;
    _releaseSeconds = _elapsed.inMilliseconds >= 1000 ? _elapsed.inSeconds : 0;
    _ticker?.cancel();
    _clearHold();
    if (_started) await _stopAndSend();
  }

  Future<void> _stopAndSend() async {
    if (_finishing) return;
    _finishing = true;
    _started = false;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}
    path ??= _filePath;
    _filePath = null;
    final cancel = _releaseCancel;
    final seconds = _releaseSeconds;
    final file = path == null ? null : File(path);
    final usable = file != null && file.existsSync() && file.lengthSync() > 0;
    if (path == null || cancel || seconds < 1 || !usable) {
      _delete(path);
      if (!cancel && seconds < 1 && mounted) widget.onTooShort();
      _finishing = false;
      return;
    }
    widget.onSend(path, seconds);
    _finishing = false;
  }

  void _clearHold() {
    _startedAt = null;
    if (!mounted) return;
    setState(() {
      _holding = false;
      _overCancel = false;
      _elapsed = Duration.zero;
    });
  }

  void _delete(String? path) {
    if (path == null) return;
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
  }

  void _track(Offset global) {
    final panel = context.findRenderObject() as RenderBox?;
    if (panel == null || !panel.hasSize) return;
    final origin = panel.localToGlobal(Offset.zero);
    final cancel = Rect.fromLTWH(
      origin.dx + panel.size.width - 72,
      origin.dy + 4,
      52,
      52,
    ).inflate(18);
    final over = cancel.contains(global);
    if (over == _overCancel) return;
    setState(() => _overCancel = over);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final clock =
        '${_elapsed.inMinutes}:${(_elapsed.inSeconds % 60).toString().padLeft(2, '0')}';
    final recording = AppColors.gradientViolet;
    final active = _overCancel ? AppColors.danger : recording;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _begin(),
      onPointerMove: (event) {
        if (_holding) _track(event.position);
      },
      onPointerUp: (_) => _end(),
      onPointerCancel: (_) => _end(),
      child: SizedBox(
        height: 210,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned(
              top: 8,
              right: 24,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                scale: !_holding ? 0.6 : (_overCancel ? 1.25 : 1),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: _holding ? 1 : 0,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _overCancel ? AppColors.danger : scheme.surfaceContainerHighest,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _overCancel ? AppColors.danger : scheme.outlineVariant,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.close,
                      size: 20,
                      color: _overCancel ? Colors.white : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 14,
              left: 16,
              right: 72,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: Text(
                  _holding
                      ? (_overCancel ? l10n.chatReleaseToCancel : clock)
                      : l10n.chatHoldToRecord,
                  key: ValueKey(_holding ? (_overCancel ? 'cancel' : clock) : 'hold'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _overCancel
                        ? AppColors.danger
                        : _holding
                        ? recording
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            Center(
              child: SizedBox(
                width: 150,
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_holding)
                      AnimatedBuilder(
                        animation: _ripple,
                        builder: (context, _) {
                          final size = 96 + (_ripple.value * 48);
                          return Container(
                            width: size,
                            height: size,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: active.withValues(alpha: 0.18 * (1 - _ripple.value)),
                            ),
                          );
                        },
                      ),
                    AnimatedScale(
                      duration: const Duration(milliseconds: 140),
                      scale: _holding ? (_overCancel ? 0.92 : 1.06) : 1,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _holding ? active : const Color(0xFFF3F0FF),
                          border: Border.all(
                            color: _holding ? Colors.transparent : scheme.outlineVariant,
                            width: 3,
                          ),
                        ),
                        child: Icon(
                          Icons.mic,
                          size: 40,
                          color: _holding ? Colors.white : recording,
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
