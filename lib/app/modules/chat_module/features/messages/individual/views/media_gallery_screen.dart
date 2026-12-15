import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/chat_feature_models.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_files.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';

const _galleryTypes = ['image', 'video', 'audio', 'document', 'links'];

class MediaGalleryScreen extends ConsumerStatefulWidget {
  const MediaGalleryScreen({
    required this.conversationId,
    required this.isGroup,
    super.key,
  });

  final String conversationId;
  final bool isGroup;

  @override
  ConsumerState<MediaGalleryScreen> createState() => _MediaGalleryScreenState();
}

class _MediaGalleryScreenState extends ConsumerState<MediaGalleryScreen> {
  var _type = 'image';
  var _items = const <GalleryItem>[];
  String? _cursor;
  var _hasMore = true;
  var _loading = true;
  var _loadingMore = false;
  final _busy = <String>{};

  @override
  void initState() {
    super.initState();
    _open(_type);
  }

  Future<void> _open(String type) async {
    setState(() {
      _type = type;
      _loading = true;
      _items = const [];
      _cursor = null;
      _hasMore = true;
    });
    final local = await _local(type);
    if (!mounted || _type != type) return;
    setState(() {
      _items = local;
      _loading = false;
    });
    await _page(type, reset: true);
  }

  Future<List<GalleryItem>> _local(String type) async {
    final messages = await ref
        .read(chatStoreProvider)
        .conversationMessages(widget.conversationId);
    if (type == 'links') {
      final links = <GalleryItem>[];
      for (final message in messages) {
        if (message.messageType != 'text' || message.deleted) continue;
        for (final url in _urls(message.content ?? '')) {
          links.add(
            GalleryItem(
              messageId: message.messageId,
              messageType: 'links',
              senderId: message.senderId,
              sender: message.sender,
              createdAt: message.createdAt,
              linkUrl: url,
              contentPreview: message.content,
            ),
          );
        }
      }
      links.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return links;
    }
    final mediaType = type == 'document' ? 'document' : type;
    final rows = <GalleryItem>[
      for (final message in messages)
        if (message.messageType == mediaType &&
            !message.deleted &&
            message.mediaId != null)
          GalleryItem(
            messageId: message.messageId,
            messageType: message.messageType,
            mediaId: message.mediaId,
            url: message.url,
            durationSeconds: message.durationSeconds,
            senderId: message.senderId,
            sender: message.sender,
            createdAt: message.createdAt,
            localPath: message.localPath,
          ),
    ];
    rows.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    return rows;
  }

  Future<void> _page(String type, {required bool reset}) async {
    if (_loadingMore || (!reset && !_hasMore)) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(chatRepositoryProvider).media(
        conversationId: widget.conversationId,
        type: type,
        limit: 20,
        cursor: reset ? null : _cursor,
        includeCounts: reset,
      );
      if (!mounted || _type != type) return;
      final merged = _merge(reset ? const [] : _items, page.items);
      final withLocal = <GalleryItem>[];
      for (final item in merged) {
        final mediaId = item.mediaId;
        if (mediaId == null || item.localPath != null) {
          withLocal.add(item);
          continue;
        }
        final path = await ref.read(chatStoreProvider).localPathFor(mediaId);
        withLocal.add(path == null ? item : item.copyWith(localPath: path));
      }
      setState(() {
        _items = withLocal;
        _cursor = page.nextCursor;
        _hasMore = page.hasMore;
        _loadingMore = false;
        _loading = false;
      });
    } on AppFailure {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  List<GalleryItem> _merge(List<GalleryItem> current, List<GalleryItem> incoming) {
    final seen = {for (final item in current) item.key};
    return [
      ...current,
      for (final item in incoming)
        if (seen.add(item.key)) item,
    ];
  }

  Future<void> _download(GalleryItem item) async {
    final mediaId = item.mediaId;
    if (mediaId == null || _busy.contains(item.key)) return;
    setState(() => _busy.add(item.key));
    try {
      final bytes = await ref.read(chatMediaRepositoryProvider).download(mediaId);
      final ext = _extension(item);
      final file = await ChatMediaFiles.write(
        mediaId: mediaId,
        bytes: bytes,
        extension: ext,
      );
      await ref.read(chatStoreProvider).rememberLocalFile(
        mediaId: mediaId,
        localPath: file.path,
        conversationId: widget.conversationId,
        messageId: item.messageId,
        mediaType: item.messageType,
        remoteUrl: item.url,
        fileSize: item.fileSize ?? bytes.length,
        durationSeconds: item.durationSeconds,
      );
      if (!mounted) return;
      setState(() {
        _items = [
          for (final row in _items)
            if (row.key == item.key) row.copyWith(localPath: file.path) else row,
        ];
      });
    } on AppFailure catch (_) {
      if (mounted) context.showMessage(context.l10n.errorsUnknown);
    } finally {
      if (mounted) setState(() => _busy.remove(item.key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labels = {
      'image': l10n.chatMediaImages,
      'video': l10n.chatMediaVideos,
      'audio': l10n.chatMediaAudios,
      'document': l10n.chatMediaFiles,
      'links': l10n.chatGalleryLinks,
    };
    return Scaffold(
      backgroundColor: tonePage(context),
      appBar: AppBar(
        title: Text(widget.isGroup ? l10n.chatGroupMedia : l10n.chatPrivateMedia),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              children: [
                for (final type in _galleryTypes)
                  Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: ChoiceChip(
                      label: Text(labels[type] ?? type),
                      selected: _type == type,
                      selectedColor: AppColors.gradientViolet.withValues(alpha: 0.16),
                      onSelected: (_) => _open(type),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading && _items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                ? Center(child: Text(l10n.chatMediaEmpty))
                : NotificationListener<ScrollNotification>(
                    onNotification: (notice) {
                      if (notice.metrics.pixels >= notice.metrics.maxScrollExtent - 180) {
                        _page(_type, reset: false);
                      }
                      return false;
                    },
                    child: _type == 'image' || _type == 'video'
                        ? GridView.builder(
                            padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 24.h),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 8.w,
                              crossAxisSpacing: 8.w,
                            ),
                            itemCount: _items.length + (_loadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= _items.length) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              return _tile(context, _items[index]);
                            },
                          )
                        : ListView.builder(
                            padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 24.h),
                            itemCount: _items.length + (_loadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= _items.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              return _tile(context, _items[index]);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, GalleryItem item) {
    final local = item.localPath != null && File(item.localPath!).existsSync();
    final busy = _busy.contains(item.key);
    if (item.messageType == 'links') {
      return ListTile(
        leading: const Icon(Icons.link, color: AppColors.gradientViolet),
        title: Text(item.linkUrl ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(item.contentPreview ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
        onTap: () {
          final url = item.linkUrl;
          if (url == null) return;
          Clipboard.setData(ClipboardData(text: url));
          context.showMessage(context.l10n.chatCopy, success: true);
        },
      );
    }
    if (item.messageType == 'image' || item.messageType == 'video') {
      return GestureDetector(
        onTap: () {
          if (local) {
            _openLocal(item);
          } else {
            _download(item);
          }
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFE8EAF2),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Center(
            child: busy
                ? const CircularProgressIndicator()
                : Icon(
                    local
                        ? (item.messageType == 'video' ? Icons.play_arrow : Icons.image)
                        : Icons.download,
                    color: AppColors.gradientViolet,
                  ),
          ),
        ),
      );
    }
    return ListTile(
      leading: Icon(
        item.messageType == 'audio' ? Icons.mic_none : Icons.insert_drive_file_outlined,
        color: AppColors.gradientViolet,
      ),
      title: Text(item.filename ?? item.messageType),
      trailing: busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : IconButton(
              onPressed: () => local ? _openLocal(item) : _download(item),
              icon: Icon(local ? Icons.open_in_new : Icons.download),
            ),
    );
  }

  void _openLocal(GalleryItem item) {
    final mediaId = item.mediaId;
    if (mediaId == null) return;
    context.push(
      AppRoutes.mediaLocation(
        mediaId,
        item.messageType,
        file: item.localPath,
      ),
    );
  }
}

String _extension(GalleryItem item) {
  final name = item.filename ?? '';
  final dot = name.lastIndexOf('.');
  if (dot >= 0) return name.substring(dot);
  return switch (item.messageType) {
    'image' => '.jpg',
    'video' => '.mp4',
    'audio' => '.m4a',
    _ => '.pdf',
  };
}

List<String> _urls(String text) {
  final matches = RegExp(r'https?://[^\s]+').allMatches(text);
  final seen = <String>{};
  return [
    for (final match in matches)
      if (seen.add(match.group(0)!)) match.group(0)!,
  ];
}
