import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import 'package:iuqt/app/core/errors/app_failure.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/utils/formatters.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/dismiss_keyboard.dart';
import 'package:iuqt/app/modules/chat_module/features/conversations/apis/chat_repository.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/chat_feature_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/widgets/voice_message_bubble.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_files.dart';
import 'package:iuqt/app/modules/chat_module/shared/media/chat_media_repository.dart';
import 'package:iuqt/app/modules/chat_module/shared/services/chat_store.dart';

const _headerBg =
    'assets/iuqt_icons/chatModuleIcons/bg_gradient_screens/chat_module_main_screens_bg.png';

class ChatThreadMediaScreen extends ConsumerStatefulWidget {
  const ChatThreadMediaScreen({
    required this.conversationId,
    required this.isGroup,
    super.key,
  });

  final String conversationId;
  final bool isGroup;

  @override
  ConsumerState<ChatThreadMediaScreen> createState() =>
      _ChatThreadMediaScreenState();
}

class _ChatThreadMediaScreenState extends ConsumerState<ChatThreadMediaScreen> {
  final _player = AudioPlayer();
  late final List<StreamSubscription<dynamic>> _audioSubs;
  var _tab = _MediaKind.image;
  var _items = const <HistoryMessage>[];
  var _loading = true;
  String? _playingId;
  var _audioLoading = false;
  var _heard = Duration.zero;
  final _files = <String, String>{};
  final _busy = <String>{};
  final _cursors = <_MediaKind, String?>{};
  final _hasMore = <_MediaKind, bool>{};
  final _opened = <_MediaKind>{};
  var _paging = false;

  @override
  void initState() {
    super.initState();
    _audioSubs = [
      _player.positionStream.listen((position) {
        if (!mounted) return;
        setState(() => _heard = position);
      }),
      _player.playerStateStream.listen((state) async {
        if (state.processingState == ProcessingState.completed) {
          await _player.pause();
          await _player.seek(Duration.zero);
          _heard = Duration.zero;
        }
        if (mounted) setState(() {});
      }),
    ];
    VoiceBus.instance.pauseOthers = () => _player.pause();
    _load();
  }

  @override
  void dispose() {
    if (VoiceBus.instance.pauseOthers != null) {
      VoiceBus.instance.pauseOthers = null;
    }
    for (final subscription in _audioSubs) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final messages = await ref
        .read(chatStoreProvider)
        .conversationMessages(widget.conversationId);
    if (!mounted) return;
    final links = <HistoryMessage>[];
    for (final message in messages) {
      if (message.deleted || message.messageType != 'text') continue;
      for (final url in _urls(message.content ?? '')) {
        links.add(
          HistoryMessage(
            messageId: '${message.messageId}#$url',
            conversationId: message.conversationId,
            senderId: message.senderId,
            messageType: 'links',
            status: message.status,
            content: url,
            createdAt: message.createdAt,
            sender: message.sender,
          ),
        );
      }
    }
    setState(() {
      _items = [...messages, ...links];
      _loading = false;
    });
    await _fetch(_tab, reset: true);
  }

  String? _fileOf(HistoryMessage message) {
    final path = _files[message.messageId] ?? message.localPath;
    if (path == null || path.isEmpty || !File(path).existsSync()) return null;
    return path;
  }

  Future<void> _fetch(_MediaKind kind, {required bool reset}) async {
    if (_paging || (!reset && _hasMore[kind] == false)) return;
    _paging = true;
    final type = switch (kind) {
      _MediaKind.image => 'image',
      _MediaKind.video => 'video',
      _MediaKind.audio => 'audio',
      _MediaKind.file => 'document',
      _MediaKind.link => 'links',
    };
    try {
      final page = await ref.read(chatRepositoryProvider).media(
        conversationId: widget.conversationId,
        type: type,
        limit: 20,
        cursor: reset ? null : _cursors[kind],
      );
      if (!mounted) return;
      final store = ref.read(chatStoreProvider);
      final incoming = <HistoryMessage>[];
      for (final item in page.items) {
        incoming.add(await _fromGallery(item, store));
      }
      setState(() {
        _items = _merge(_items, incoming);
        _cursors[kind] = page.nextCursor;
        _hasMore[kind] = page.hasMore;
        _opened.add(kind);
      });
    } on AppFailure {
      if (mounted) {
        setState(() {
          _hasMore[kind] = false;
          _opened.add(kind);
        });
      }
    } finally {
      _paging = false;
    }
  }

  Future<HistoryMessage> _fromGallery(GalleryItem item, ChatStore store) async {
    if (item.messageType == 'links') {
      final url = item.linkUrl ?? '';
      return HistoryMessage(
        messageId: '${item.messageId}#$url',
        conversationId: widget.conversationId,
        senderId: item.senderId ?? '',
        messageType: 'links',
        status: 'sent',
        content: url,
        createdAt: item.createdAt,
        sender: item.sender,
      );
    }
    final mediaId = item.mediaId;
    var path = item.localPath;
    if (mediaId != null && (path == null || !File(path).existsSync())) {
      path = await store.localPathFor(mediaId);
    }
    return HistoryMessage(
      messageId: item.messageId,
      conversationId: widget.conversationId,
      senderId: item.senderId ?? '',
      messageType: item.messageType,
      status: 'sent',
      content: item.filename ?? item.contentPreview,
      createdAt: item.createdAt,
      mediaId: mediaId,
      url: item.url,
      durationSeconds: item.durationSeconds,
      localPath: path,
      sender: item.sender,
    );
  }

  List<HistoryMessage> _merge(
    List<HistoryMessage> current,
    List<HistoryMessage> incoming,
  ) {
    final byId = {for (final item in current) item.messageId: item};
    for (final item in incoming) {
      final previous = byId[item.messageId];
      final previousFile = previous?.localPath;
      if (previous != null &&
          previousFile != null &&
          File(previousFile).existsSync()) {
        continue;
      }
      byId[item.messageId] = item;
    }
    final rows = byId.values.toList();
    rows.sort(
      (a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );
    return rows;
  }

  Future<void> _download(HistoryMessage message) async {
    final mediaId = message.mediaId;
    if (mediaId == null || mediaId.isEmpty || _busy.contains(message.messageId)) {
      return;
    }
    setState(() => _busy.add(message.messageId));
    try {
      final bytes = await ref.read(chatMediaRepositoryProvider).download(mediaId);
      final ext = switch (message.messageType) {
        'image' => '.jpg',
        'video' => '.mp4',
        'audio' => '.m4a',
        _ => '.bin',
      };
      final file = await ChatMediaFiles.write(
        mediaId: mediaId,
        bytes: bytes,
        extension: ext,
      );
      await ref.read(chatStoreProvider).rememberLocalFile(
        mediaId: mediaId,
        localPath: file.path,
        conversationId: widget.conversationId,
        messageId: message.messageId,
        mediaType: message.messageType,
        remoteUrl: message.url,
        fileSize: bytes.length,
        durationSeconds: message.durationSeconds,
      );
      if (message.messageType == 'image' || message.messageType == 'video') {
        await ChatMediaFiles.saveToGallery(
          file.path,
          video: message.messageType == 'video',
        );
      }
      if (!mounted) return;
      setState(() => _files[message.messageId] = file.path);
      if (message.messageType == 'image' || message.messageType == 'video') {
        context.showMessage(context.l10n.mediaSaved, success: true);
      }
    } catch (_) {
      if (mounted) context.showMessage(context.l10n.errorsUnknown);
    } finally {
      if (mounted) setState(() => _busy.remove(message.messageId));
    }
  }

  Future<void> _toggleAudio(HistoryMessage message) async {
    if (_audioLoading && _playingId == message.messageId) return;
    if (_playingId == message.messageId && _player.playing) {
      await _player.pause();
      return;
    }
    await VoiceBus.instance.stop();
    if (_playingId == message.messageId) {
      await _player.play();
      return;
    }
    setState(() {
      _playingId = message.messageId;
      _audioLoading = true;
      _heard = Duration.zero;
    });
    try {
      final path = _fileOf(message);
      if (path == null) {
        if (mounted) {
          setState(() {
            _playingId = null;
            _audioLoading = false;
          });
        }
        await _download(message);
        return;
      }
      if (!mounted || _playingId != message.messageId) return;
      await _player.setFilePath(path);
      await _player.play();
    } catch (_) {
      if (mounted) _playingId = null;
    } finally {
      if (mounted) setState(() => _audioLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = [
      for (final item in _items)
        if (_kindOf(item.messageType) == _tab) item,
    ];
    return LightChrome(
      child: Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: Column(
        children: [
          _ToolHeader(
            title: widget.isGroup ? l10n.chatGroupMedia : l10n.chatPrivateMedia,
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
            child: Row(
              children: [
                for (final kind in _MediaKind.values)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3.w),
                      child: _KindChip(
                        label: switch (kind) {
                          _MediaKind.image => l10n.chatMediaImages,
                          _MediaKind.video => l10n.chatMediaVideos,
                          _MediaKind.audio => l10n.chatMediaAudios,
                          _MediaKind.file => l10n.chatMediaFiles,
                          _MediaKind.link => l10n.chatGalleryLinks,
                        },
                        selected: _tab == kind,
                        onTap: () {
                          if (kind != _MediaKind.audio) _player.pause();
                          setState(() => _tab = kind);
                          if (!_opened.contains(kind)) {
                            _fetch(kind, reset: true);
                          }
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : shown.isEmpty
                ? Center(
                    child: Text(
                      l10n.chatMediaEmpty,
                      style: TextStyle(
                        color: toneMuted(context, const Color(0xFF8B93A7)),
                        fontSize: 14.sp,
                      ),
                    ),
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (notice) {
                      if (notice.metrics.pixels >=
                          notice.metrics.maxScrollExtent - 240) {
                        _fetch(_tab, reset: false);
                      }
                      return false;
                    },
                    child: _tab == _MediaKind.image || _tab == _MediaKind.video
                ? GridView.builder(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8.w,
                      crossAxisSpacing: 8.w,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (context, index) {
                      final message = shown[index];
                      final ready = _fileOf(message) != null;
                      return _MediaTile(
                        message: message,
                        filePath: _fileOf(message),
                        downloading: _busy.contains(message.messageId),
                        onTap: () => ready
                            ? _openReady(message)
                            : _download(message),
                      );
                    },
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: toneLine(context)),
                    itemBuilder: (context, index) {
                      final message = shown[index];
                      if (_tab == _MediaKind.link) {
                        final url = message.content ?? '';
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.link, color: AppColors.gradientViolet),
                          title: Text(
                            url,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            if (url.isEmpty) return;
                            Clipboard.setData(ClipboardData(text: url));
                            context.showMessage(l10n.chatCopy, success: true);
                          },
                        );
                      }
                      if (_tab == _MediaKind.audio) {
                        final ready = _fileOf(message) != null;
                        return _AudioRow(
                          message: message,
                          playing:
                              _playingId == message.messageId &&
                              _player.playing,
                          loading:
                              _busy.contains(message.messageId) ||
                              (_playingId == message.messageId && _audioLoading),
                          heard: _playingId == message.messageId
                              ? _heard
                              : Duration.zero,
                          total: _playingId == message.messageId
                              ? _player.duration
                              : null,
                          needsDownload: !ready,
                          onTap: () => ready
                              ? _toggleAudio(message)
                              : _download(message),
                        );
                      }
                      final ready = _fileOf(message) != null;
                      final busy = _busy.contains(message.messageId);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: () => ready ? _openReady(message) : _download(message),
                        leading: Icon(
                          busy
                              ? Icons.downloading
                              : ready
                              ? Icons.insert_drive_file_outlined
                              : Icons.download,
                          color: AppColors.gradientViolet,
                        ),
                        title: Text(
                          (message.content?.isNotEmpty ?? false)
                              ? message.content!
                              : l10n.chatMediaFiles,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: message.createdAt == null
                            ? null
                            : Text(
                                _mediaWhen(context, message.createdAt!),
                                style: TextStyle(
                                  color: toneMuted(
                                    context,
                                    const Color(0xFF8B93A7),
                                  ),
                                  fontSize: 12.sp,
                                ),
                              ),
                      );
                    },
                  ),
                ),
          ),
        ],
      ),
    ),
    );
  }

  void _openReady(HistoryMessage message) {
    final path = _fileOf(message);
    final id = message.mediaId;
    if (path == null && (id == null || id.isEmpty)) return;
    context.push(
      AppRoutes.mediaLocation(
        id == null || id.isEmpty ? 'local' : id,
        message.messageType,
        file: path,
      ),
    );
  }
}

class ChatHistorySearchScreen extends ConsumerStatefulWidget {
  const ChatHistorySearchScreen({required this.conversationId, super.key});

  final String conversationId;

  @override
  ConsumerState<ChatHistorySearchScreen> createState() =>
      _ChatHistorySearchScreenState();
}

class _ChatHistorySearchScreenState
    extends ConsumerState<ChatHistorySearchScreen> {
  final _query = TextEditingController();
  var _all = const <HistoryMessage>[];
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void deactivate() {
    FocusManager.instance.primaryFocus?.unfocus();
    super.deactivate();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final messages = await ref
        .read(chatStoreProvider)
        .conversationMessages(widget.conversationId);
    if (!mounted) return;
    setState(() {
      _all = messages;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = _query.text.trim().toLowerCase();
    final hits = text.isEmpty
        ? const <HistoryMessage>[]
        : [
            for (final message in _all)
              if ((message.content ?? '').toLowerCase().contains(text))
                message,
          ];
    return LightChrome(
      child: DismissKeyboard(
      child: Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: Column(
        children: [
          _ToolHeader(title: l10n.chatSearchHistory),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
            child: TextField(
              controller: _query,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              cursorColor: AppColors.gradientViolet,
              decoration: InputDecoration(
                hintText: l10n.chatSearchHint,
                hintStyle: const TextStyle(color: Color(0xFF9AA3B2)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF9AA3B2)),
                filled: true,
                fillColor: toneCard(context),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                    itemCount: hits.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: toneLine(context)),
                    itemBuilder: (context, index) {
                      final message = hits[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          message.content ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: toneInk(context, const Color(0xFF241B4B)),
                            fontSize: 14.sp,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
      ),
    );
  }
}

class _ToolHeader extends StatelessWidget {
  const _ToolHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return DecoratedBox(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(_headerBg),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, top + 8.h, 16.w, 18.h),
        child: Row(
          children: [
            Material(
              color: Colors.white.withValues(alpha: 0.28),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                onPressed: () => context.pop(),
                icon: Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 18.r,
                ),
              ),
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(width: 48.r),
          ],
        ),
      ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? AppColors.gradientViolet : toneCard(context),
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected
                  ? Colors.white
                  : toneInk(context, const Color(0xFF241B4B)),
              fontWeight: FontWeight.w700,
              fontSize: 12.sp,
            ),
          ),
        ),
      ),
    );
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({
    required this.message,
    required this.onTap,
    this.filePath,
    this.downloading = false,
  });

  final HistoryMessage message;
  final String? filePath;
  final bool downloading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final file = filePath != null ? File(filePath!) : null;
    final ImageProvider<Object>? image = file != null && file.existsSync() && message.messageType == 'image'
        ? FileImage(file)
        : null;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12.r),
        child: ColoredBox(
          color: const Color(0xFFE8EEF8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (downloading)
                const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (image != null)
                Image(image: image, fit: BoxFit.cover)
              else
                Icon(
                  file == null
                      ? Icons.download
                      : message.messageType == 'video'
                      ? Icons.videocam_outlined
                      : Icons.image_outlined,
                  color: AppColors.gradientViolet,
                ),
              if (message.messageType == 'video' && file != null && !downloading)
                const Center(
                  child: Icon(
                    Icons.play_circle_fill,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              if (message.createdAt != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(4.w, 16.h, 4.w, 4.h),
                      child: Text(
                        _mediaWhen(context, message.createdAt!),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AudioRow extends StatelessWidget {
  const _AudioRow({
    required this.message,
    required this.playing,
    required this.loading,
    required this.heard,
    required this.total,
    required this.onTap,
    this.needsDownload = false,
  });

  final HistoryMessage message;
  final bool playing;
  final bool loading;
  final Duration heard;
  final Duration? total;
  final VoidCallback onTap;
  final bool needsDownload;

  @override
  Widget build(BuildContext context) {
    final known = message.durationSeconds == null
        ? null
        : Duration(seconds: message.durationSeconds!);
    final length = total ?? known ?? Duration.zero;
    final progress = length.inMilliseconds == 0
        ? 0.0
        : (heard.inMilliseconds / length.inMilliseconds).clamp(0.0, 1.0);
    final label = (message.content?.isNotEmpty ?? false)
        ? message.content!
        : context.l10n.chatPreviewAudio;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: DecoratedBox(
        decoration: BoxDecoration(
          color: toneDark(context)
              ? const Color(0xFF2A2048)
              : const Color(0xFFF3E8FF),
          shape: BoxShape.circle,
        ),
        child: SizedBox(
          width: 42,
          height: 42,
          child: loading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  needsDownload
                      ? Icons.download_rounded
                      : playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: AppColors.gradientViolet,
                ),
        ),
      ),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: toneInk(context, const Color(0xFF241B4B)),
          fontWeight: FontWeight.w700,
          fontSize: 14.sp,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 6.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(4.r),
            child: LinearProgressIndicator(
              value: playing || heard > Duration.zero ? progress : 0,
              minHeight: 4.h,
              backgroundColor: const Color(0xFFE8EEF8),
              color: AppColors.gradientViolet,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            message.createdAt == null
                ? '${_clock(heard)} / ${_clock(length)}'
                : '${_clock(heard)} / ${_clock(length)} · ${_mediaWhen(context, message.createdAt!)}',
            style: TextStyle(
              color: toneMuted(context, const Color(0xFF8B93A7)),
              fontSize: 11.sp,
            ),
          ),
        ],
      ),
    );
  }
}

String _mediaWhen(BuildContext context, DateTime time) {
  final l10n = context.l10n;
  return formatLastSeen(
    time,
    Localizations.localeOf(context).toString(),
    today: l10n.chatToday,
    yesterday: l10n.chatYesterday,
  );
}

String _clock(Duration value) {
  final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

enum _MediaKind { image, video, audio, file, link }

_MediaKind? _kindOf(String type) {
  return switch (type) {
    'image' => _MediaKind.image,
    'video' => _MediaKind.video,
    'audio' => _MediaKind.audio,
    'file' || 'document' => _MediaKind.file,
    'links' => _MediaKind.link,
    _ => null,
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

