import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';

class VideoMessageBubble extends StatelessWidget {
  const VideoMessageBubble({required this.message, super.key});

  final ChatMessageItem message;

  @override
  Widget build(BuildContext context) {
    final seconds = message.durationSeconds;
    return GestureDetector(
      onTap: () => openChatMedia(
        context,
        category: 'video',
        mediaId: message.mediaId,
        localPath: message.localPath,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 220,
          height: 140,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF1A1A1A)),
              const Center(
                child: Icon(Icons.play_circle_fill, color: Colors.white, size: 54),
              ),
              if (seconds != null)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Text(
                    _clock(seconds),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Plays the picked video and returns a file path when the user sends it.
Future<String?> showVideoPreview(BuildContext context, String path) async {
  final stable = await _stableVideo(path);
  if (!context.mounted) return null;
  final send = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => _VideoPreviewPage(path: stable),
    ),
  );
  return send == true ? stable : null;
}

Future<String> _stableVideo(String path) async {
  final source = File(path);
  if (!await source.exists()) return path;
  try {
    final root = await getTemporaryDirectory();
    final dest = File(
      '${root.path}/iuqt-video-${DateTime.now().microsecondsSinceEpoch}.mp4',
    );
    await source.copy(dest.path);
    return dest.path;
  } catch (_) {
    return path;
  }
}

class _VideoPreviewPage extends StatefulWidget {
  const _VideoPreviewPage({required this.path});

  final String path;

  @override
  State<_VideoPreviewPage> createState() => _VideoPreviewPageState();
}

class _VideoPreviewPageState extends State<_VideoPreviewPage> {
  VideoPlayerController? _video;
  var _failed = false;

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
    final controller = VideoPlayerController.file(File(widget.path));
    _video = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.play();
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final video = _video;
    final ready = video != null && video.value.isInitialized && !_failed;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.pop(context, false),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
            Expanded(
              child: Center(
                child: ready
                    ? AspectRatio(
                        aspectRatio: video.value.aspectRatio == 0
                            ? 16 / 9
                            : video.value.aspectRatio,
                        child: VideoPlayer(video),
                      )
                    : _failed
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.videocam_off, color: Colors.white, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            l10n.chatPreviewVideo,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(color: Colors.white),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                      child: Text(l10n.commonCancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradientHorizontal,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(
                          l10n.commonSend,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void openChatMedia(
  BuildContext context, {
  required String category,
  String? mediaId,
  String? localPath,
}) {
  final hasFile = localPath != null && File(localPath).existsSync();
  final id = (mediaId != null && mediaId.isNotEmpty) ? mediaId : 'local';
  if (!hasFile && (mediaId == null || mediaId.isEmpty)) return;
  context.push(
    AppRoutes.mediaLocation(id, category, file: hasFile ? localPath : null),
  );
}

String _clock(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}
