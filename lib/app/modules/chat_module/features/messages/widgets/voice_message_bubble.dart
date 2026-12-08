import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_files.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';

class VoiceMessageBubble extends ConsumerStatefulWidget {
  const VoiceMessageBubble({required this.message, required this.mine, super.key});

  final ChatMessageItem message;
  final bool mine;

  @override
  ConsumerState<VoiceMessageBubble> createState() => _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends ConsumerState<VoiceMessageBubble> {
  static const _bars = [8, 14, 10, 18, 12, 20, 9, 16, 11, 18, 8, 14, 20, 10, 16, 12];

  final _player = AudioPlayer();
  late final List<StreamSubscription<dynamic>> _subs;
  var _loading = false;
  var _ready = false;
  var _heard = Duration.zero;
  var _atStart = false;

  @override
  void initState() {
    super.initState();
    _subs = [
      _player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          _returnToStart();
          return;
        }
        if (state.playing) _atStart = false;
        if (mounted) setState(() {});
      }),
      _player.positionStream.listen((position) {
        if (!mounted || _atStart) return;
        setState(() => _heard = position);
      }),
    ];
  }

  @override
  void dispose() {
    for (final subscription in _subs) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _returnToStart() async {
    if (_atStart) return;
    _atStart = true;
    _heard = Duration.zero;
    if (mounted) setState(() {});
    try {
      await _player.pause();
      await _player.seek(Duration.zero);
    } catch (_) {}
    _heard = Duration.zero;
    if (mounted) setState(() {});
  }

  Future<void> _toggle() async {
    if (_loading) return;
    if (_player.playing && !_atStart) {
      await _player.pause();
      return;
    }
    _atStart = false;
    if (_player.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero);
    }
    if (!_ready) {
      setState(() => _loading = true);
      try {
        final path = await _sourcePath();
        if (path == null) return;
        await _player.setFilePath(path);
        _ready = true;
      } catch (_) {
        return;
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }
    await _player.play();
  }

  Future<void> _seek(double fraction) async {
    if (!_ready) {
      await _toggle();
      return;
    }
    final duration = _player.duration;
    if (duration == null || duration == Duration.zero) return;
    final target = duration * fraction.clamp(0, 1);
    await _player.seek(target);
    if (!_player.playing) await _player.play();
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
    final known = widget.message.durationSeconds;
    final total = _player.duration ??
        (known == null ? null : Duration(seconds: known));
    final progress = _atStart || total == null || total.inMilliseconds == 0
        ? 0.0
        : (_heard.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    final shown = !_atStart && _heard > Duration.zero
        ? _heard.inSeconds
        : (known ?? total?.inSeconds ?? 0);
    final playing = _player.playing && !_atStart;
    final ink = widget.mine
        ? AppColors.ink
        : Theme.of(context).colorScheme.onSurface;
    final seconds = (known ?? total?.inSeconds ?? 1).clamp(1, 60).toDouble();
    final width = 118 + seconds * 3;
    return SizedBox(
      width: width,
      child: Row(
        children: [
          IconButton(
            onPressed: _toggle,
            icon: _loading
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
            child: Builder(
              builder: (barContext) {
                return GestureDetector(
                  onTapDown: (details) {
                    final box = barContext.findRenderObject() as RenderBox?;
                    if (box == null || box.size.width == 0) return;
                    _seek(details.localPosition.dx / box.size.width);
                  },
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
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
                  const SizedBox(height: 2),
                  Text(
                    _clock(shown),
                    style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.8)),
                  ),
                ],
                  ),
                );
              },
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
