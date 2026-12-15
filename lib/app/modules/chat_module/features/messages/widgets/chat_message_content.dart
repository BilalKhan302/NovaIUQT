import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_files.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';
import 'package:iuqt/app/modules/chat_module/shared/models/chat_message_item.dart';
import 'contact_card.dart';
import 'video_message_bubble.dart';
import 'voice_message_bubble.dart';

class ChatMessageContent extends StatelessWidget {
  const ChatMessageContent({required this.message, required this.mine, super.key});

  final ChatMessageItem message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return switch (message.messageType) {
      'image' => ChatImageContent(message: message),
      'video' => VideoMessageBubble(message: message),
      'audio' => VoiceMessageBubble(message: message, mine: mine),
      'contact' when message.sharedContact != null =>
        ContactCard(contact: message.sharedContact!),
      'document' || 'file' => _DocumentContent(name: message.content),
      _ => ChatTextContent(text: message.content),
    };
  }
}

class _DocumentContent extends StatelessWidget {
  const _DocumentContent({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final label = name.trim().isEmpty ? 'file' : name.trim();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.description_outlined, color: Color(0xFF6D5EF6)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

class ChatTextContent extends StatelessWidget {
  const ChatTextContent({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text);
  }
}

class ChatImageContent extends ConsumerStatefulWidget {
  const ChatImageContent({required this.message, super.key});

  final ChatMessageItem message;

  @override
  ConsumerState<ChatImageContent> createState() => _ChatImageContentState();
}

class _ChatImageContentState extends ConsumerState<ChatImageContent> {
  ImageProvider? _image;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ChatImageContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message.mediaId != widget.message.mediaId ||
        oldWidget.message.localPath != widget.message.localPath) {
      _failed = false;
      _load();
    }
  }

  Future<void> _load() async {
    final localPath = widget.message.localPath;
    if (localPath != null && File(localPath).existsSync()) {
      if (!mounted) return;
      setState(() => _image = FileImage(File(localPath)));
      return;
    }
    final mediaId = widget.message.mediaId;
    if (mediaId == null || mediaId.isEmpty) return;
    try {
      final bytes = await ref
          .read(chatMediaRepositoryProvider)
          .download(mediaId, cacheImage: true);
      final file = await ChatMediaFiles.write(
        mediaId: mediaId,
        bytes: bytes,
        extension: '.img',
      );
      await ref.read(chatStoreProvider).rememberLocalFile(
        mediaId: mediaId,
        localPath: file.path,
        conversationId: widget.message.conversationId,
        messageId: widget.message.id,
        mediaType: 'image',
        remoteUrl: widget.message.url,
        fileSize: bytes.length,
      );
      if (!mounted) return;
      setState(() => _image = FileImage(file));
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final child = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 220,
        height: 160,
        child: _image != null
            ? Image(image: _image!, fit: BoxFit.cover)
            : Center(
                child: _failed
                    ? const Icon(Icons.broken_image_outlined)
                    : const CircularProgressIndicator(strokeWidth: 2),
              ),
      ),
    );
    return GestureDetector(
      onTap: () => openChatMedia(
        context,
        category: 'image',
        mediaId: message.mediaId,
        localPath: message.localPath,
      ),
      child: message.mediaId == null || message.mediaId!.isEmpty
          ? child
          : Hero(tag: 'chat-media-${message.mediaId}', child: child),
    );
  }
}
