import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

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
        children: [
          Positioned.fill(child: _stage()),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Material(
                  color: const Color(0xE61A1A1A),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => context.pop(),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.close, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_isVideo && _video != null && _video!.value.isInitialized)
            Align(alignment: Alignment.bottomCenter, child: _controls()),
        ],
      ),
    );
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

  String _clock(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
