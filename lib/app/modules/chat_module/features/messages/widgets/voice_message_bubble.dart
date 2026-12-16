import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_files.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';

/// One player for the whole app. Starting another voice stops the previous
/// one, and a chat rebuild does not dispose the player.
class VoiceBus extends ChangeNotifier {
  VoiceBus._() {
    _player.playerStateStream.listen((state) {
      _playing = state.playing;
      if (state.processingState == ProcessingState.completed) {
        _heard = Duration.zero;
        _playing = false;
        _atStart = true;
      } else if (state.playing) {
        _atStart = false;
      }
      notifyListeners();
    });
    _player.positionStream.listen((position) {
      if (_atStart) return;
      _heard = position;
      notifyListeners();
    });
  }

  static final instance = VoiceBus._();
  static const steps = <double>[1, 1.5, 2, 0.5];
  Future<void> Function()? pauseOthers;

  final _player = AudioPlayer();
  final _speeds = <String, double>{};
  String? activeId;
  String? loadingId;
  var _heard = Duration.zero;
  var _playing = false;
  var _atStart = true;

  bool playingOf(String id) => activeId == id && _playing && !_atStart;
  bool loadingOf(String id) => loadingId == id;
  Duration heardOf(String id) =>
      activeId == id && !_atStart ? _heard : Duration.zero;
  double speedOf(String id) => _speeds[id] ?? 1;

  String speedLabel(String id) {
    final speed = speedOf(id);
    if (speed == 0.5) return '0.5x';
    if (speed == 1.5) return '1.5x';
    if (speed == 2) return '2x';
    return '1x';
  }

  /// Changes only this message's speed. Playback position stays where it is.
  Future<void> cycleSpeed(String id) async {
    final current = speedOf(id);
    final index = steps.indexOf(current);
    final next = steps[(index < 0 ? 0 : index + 1) % steps.length];
    _speeds[id] = next;
    if (activeId == id && !_atStart) {
      final position = _player.position;
      final duration = _player.duration;
      final wasPlaying = _player.playing;
      try {
        await _player.setSpeed(next);
        final endedEarly = _player.processingState == ProcessingState.completed &&
            duration != null &&
            position + const Duration(milliseconds: 400) < duration;
        if (endedEarly) {
          _atStart = false;
          await _player.seek(position);
          if (wasPlaying) await _player.play();
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> stop() async {
    activeId = null;
    loadingId = null;
    _heard = Duration.zero;
    _playing = false;
    _atStart = true;
    try {
      await _player.stop();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> toggle(String id, Future<String?> Function() source) async {
    if (loadingId != null) return;
    final pauseOthers = this.pauseOthers;
    if (pauseOthers != null) await pauseOthers();
    if (activeId == id && _playing && !_atStart) {
      await _player.pause();
      return;
    }
    if (activeId != id || _player.processingState == ProcessingState.idle) {
      await _player.stop();
      activeId = id;
      loadingId = id;
      _heard = Duration.zero;
      _atStart = false;
      notifyListeners();
      final path = await source();
      loadingId = null;
      if (path == null || activeId != id) {
        notifyListeners();
        return;
      }
      await _player.setFilePath(path);
      await _player.setSpeed(speedOf(id));
    } else if (_player.processingState == ProcessingState.completed || _atStart) {
      await _player.seek(Duration.zero);
      _atStart = false;
    }
    await _player.setSpeed(speedOf(id));
    await _player.play();
  }

  Future<void> seek(
    String id,
    double fraction,
    Future<String?> Function() source,
  ) async {
    if (activeId != id) {
      await toggle(id, source);
      return;
    }
    final duration = _player.duration;
    if (duration == null || duration == Duration.zero) return;
    _atStart = false;
    await _player.seek(duration * fraction.clamp(0, 1));
    if (!_player.playing) await _player.play();
  }
}

class VoiceMessageBubble extends ConsumerStatefulWidget {
  const VoiceMessageBubble({required this.message, required this.mine, super.key});

  final ChatMessageItem message;
  final bool mine;

  @override
  ConsumerState<VoiceMessageBubble> createState() => _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends ConsumerState<VoiceMessageBubble> {
  static const _bars = [8, 14, 10, 18, 12, 20, 9, 16, 11, 18, 8, 14, 20, 10, 16, 12];

  @override
  void initState() {
    super.initState();
    VoiceBus.instance.addListener(_onBus);
  }

  @override
  void dispose() {
    VoiceBus.instance.removeListener(_onBus);
    super.dispose();
  }

  void _onBus() {
    if (mounted) setState(() {});
  }

  Future<String?> _sourcePath() async {
    final localPath = widget.message.localPath;
    if (localPath != null && File(localPath).existsSync()) return localPath;
    final mediaId = widget.message.mediaId;
    if (mediaId == null || mediaId.isEmpty) return null;
    final bytes = await ref.read(chatMediaRepositoryProvider).download(mediaId);
    final file = await ChatMediaFiles.write(
      mediaId: mediaId,
      bytes: bytes,
      extension: '.m4a',
    );
    await ref.read(chatStoreProvider).rememberLocalFile(
      mediaId: mediaId,
      localPath: file.path,
      conversationId: widget.message.conversationId,
      messageId: widget.message.id,
      mediaType: 'audio',
      remoteUrl: widget.message.url,
      fileSize: bytes.length,
      durationSeconds: widget.message.durationSeconds,
    );
    return file.path;
  }

  @override
  Widget build(BuildContext context) {
    final bus = VoiceBus.instance;
    final known = widget.message.durationSeconds;
    final active = bus.activeId == widget.message.id;
    final heard = bus.heardOf(widget.message.id);
    final total = known == null ? null : Duration(seconds: known);
    final progress = !active || total == null || total.inMilliseconds == 0
        ? 0.0
        : (heard.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    final shown = active && heard > Duration.zero
        ? heard.inSeconds
        : (known ?? 0);
    final playing = bus.playingOf(widget.message.id);
    final loading = bus.loadingOf(widget.message.id);
    final ink = widget.mine
        ? AppColors.ink
        : Theme.of(context).colorScheme.onSurface;
    final seconds = (known ?? 1).clamp(1, 60).toDouble();
    final width = 148 + seconds * 3;
    return SizedBox(
      width: width,
      child: Row(
        children: [
          IconButton(
            onPressed: () => bus.toggle(widget.message.id, _sourcePath),
            icon: loading
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: ink),
                  )
                : Icon(
                    playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
                    size: 34,
                    color: ink,
                  ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (barContext) {
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) {
                        final box = barContext.findRenderObject() as RenderBox?;
                        if (box == null || box.size.width == 0) return;
                        bus.seek(
                          widget.message.id,
                          details.localPosition.dx / box.size.width,
                          _sourcePath,
                        );
                      },
                      child: SizedBox(
                        height: 22,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            for (var i = 0; i < _bars.length; i++)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 1),
                                  child: Align(
                                    alignment: Alignment.center,
                                    child: Container(
                                      height: _bars[i].toDouble(),
                                      decoration: BoxDecoration(
                                        color: i / _bars.length <= progress
                                            ? ink
                                            : ink.withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      _clock(shown),
                      style: TextStyle(
                        fontSize: 11,
                        color: ink.withValues(alpha: 0.8),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => bus.cycleSpeed(widget.message.id),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 2, 4),
                        child: Text(
                          bus.speedLabel(widget.message.id),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _clock(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}
