import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_files.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';

class ChatMediaViewer extends ConsumerStatefulWidget {
  const ChatMediaViewer({
    required this.mediaId,
    required this.category,
    this.filePath,
    super.key,
  });

  final String mediaId;
  final String category;
  final String? filePath;

  @override
  ConsumerState<ChatMediaViewer> createState() => _ChatMediaViewerState();
}

class _ChatMediaViewerState extends ConsumerState<ChatMediaViewer> {
  VideoPlayerController? _video;
  String? _path;
  var _failed = false;

  bool get _isVideo => widget.category == 'video';

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final existing = widget.filePath;
    if (existing != null && File(existing).existsSync()) {
      _path = existing;
    } else if (widget.mediaId.isNotEmpty && widget.mediaId != 'local') {
      final Uint8List bytes;
      try {
        bytes = await ref
            .read(chatMediaRepositoryProvider)
            .download(widget.mediaId, cacheImage: !_isVideo);
      } catch (_) {
        if (mounted) setState(() => _failed = true);
        return;
      }
      if (bytes.isEmpty) {
        if (mounted) setState(() => _failed = true);
        return;
      }
      final saved = await ChatMediaFiles.write(
        mediaId: widget.mediaId,
        bytes: bytes,
        extension: _isVideo ? '.mp4' : '.img',
      );
      _path = saved.path;
    }
    if (_path == null) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (_isVideo) {
      final controller = VideoPlayerController.file(File(_path!));
      _video = controller;
      try {
        await controller.initialize();
        controller.addListener(() {
          if (mounted) setState(() {});
        });
        await controller.play();
      } catch (_) {
        if (mounted) setState(() => _failed = true);
        return;
      }
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: _stage()),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    _RoundIcon(icon: Icons.close, onTap: () => context.pop()),
                    const Spacer(),
                    _RoundIcon(
                      icon: Icons.download,
                      onTap: _path == null ? null : _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isVideo && _video != null && _video!.value.isInitialized)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _controls(),
            ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final path = _path;
    if (path == null) return;
    try {
      if (_isVideo) {
        await Gal.putVideo(path);
      } else {
        await Gal.putImage(path);
      }
      if (mounted) context.showMessage(context.l10n.mediaSaved);
    } catch (_) {
      if (mounted) context.showMessage(context.l10n.mediaSaveFailed);
    }
  }

  Widget _stage() {
    if (_failed) {
      return const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
      );
    }
    if (_path == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.gradientBlue),
      );
    }
    if (_isVideo) {
      final video = _video;
      if (video == null || !video.value.isInitialized) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.gradientBlue),
        );
      }
      return Center(
        child: AspectRatio(
          aspectRatio: video.value.aspectRatio == 0 ? 16 / 9 : video.value.aspectRatio,
          child: VideoPlayer(video),
        ),
      );
    }
    return InteractiveViewer(
      minScale: 1,
      maxScale: 4,
      child: Center(child: Image.file(File(_path!), fit: BoxFit.contain)),
    );
  }

  Widget _controls() {
    final video = _video!;
    final position = video.value.position;
    final total = video.value.duration;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 12, 12),
        child: Row(
          children: [
            IconButton(
              onPressed: () {
                video.value.isPlaying ? video.pause() : video.play();
              },
              icon: Icon(
                video.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
              ),
            ),
            Text(
              _clock(position),
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
            Expanded(
              child: Slider(
                value: total.inMilliseconds == 0
                    ? 0
                    : position.inMilliseconds
                          .clamp(0, total.inMilliseconds)
                          .toDouble(),
                max: total.inMilliseconds == 0
                    ? 1
                    : total.inMilliseconds.toDouble(),
                activeColor: AppColors.gradientBlue,
                onChanged: (value) {
                  video.seekTo(Duration(milliseconds: value.round()));
                },
              ),
            ),
            Text(
              _clock(total),
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xCC1A1A1A),
      elevation: 6,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

String _clock(Duration value) {
  final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
