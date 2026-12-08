import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/routing/app_routes.dart';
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
