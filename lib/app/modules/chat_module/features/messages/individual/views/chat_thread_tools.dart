import 'dart:async';
import 'dart:io';

import 'package:iuqt/app/core/widgets/cached_user_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import 'package:iuqt/app/core/config/app_config.dart';
import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/utils/formatters.dart';
import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/core/widgets/dismiss_keyboard.dart';
import 'package:iuqt/app/modules/chat_module/features/messages/individual/models/message_models.dart';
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
    _load();
  }

  @override
  void dispose() {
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
    setState(() {
      _items = messages;
      _loading = false;
    });
  }

  Future<void> _toggleAudio(HistoryMessage message) async {
    if (_audioLoading && _playingId == message.messageId) return;
    if (_playingId == message.messageId && _player.playing) {
      await _player.pause();
      return;
    }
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
      final path = await _audioFile(message);
      if (!mounted || path == null || _playingId != message.messageId) return;
      await _player.setFilePath(path);
      await _player.play();
    } catch (_) {
      if (mounted) _playingId = null;
    } finally {
      if (mounted) setState(() => _audioLoading = false);
    }
  }

  Future<String?> _audioFile(HistoryMessage message) async {
    final local = message.localPath;
    if (local != null && File(local).existsSync()) return local;
    final mediaId = message.mediaId;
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
      conversationId: message.conversationId,
      messageId: message.messageId,
      mediaType: 'audio',
      remoteUrl: message.url,
      fileSize: bytes.length,
      durationSeconds: message.durationSeconds,
    );
    return file.path;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = [
      for (final item in _items)
        if (_kindOf(item.messageType) == _tab) item,
    ];
    return Scaffold(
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
                        },
                        selected: _tab == kind,
                        onTap: () {
                          if (kind != _MediaKind.audio) _player.pause();
                          setState(() => _tab = kind);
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
                : _tab == _MediaKind.image || _tab == _MediaKind.video
                ? GridView.builder(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8.w,
                      crossAxisSpacing: 8.w,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (context, index) =>
                        _MediaTile(message: shown[index]),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: toneLine(context)),
                    itemBuilder: (context, index) {
                      final message = shown[index];
                      if (_tab == _MediaKind.audio) {
                        return _AudioRow(
                          message: message,
                          playing:
                              _playingId == message.messageId &&
                              _player.playing,
                          loading:
                              _playingId == message.messageId && _audioLoading,
                          heard: _playingId == message.messageId
                              ? _heard
                              : Duration.zero,
                          total: _playingId == message.messageId
                              ? _player.duration
                              : null,
                          onTap: () => _toggleAudio(message),
                        );
                      }
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.insert_drive_file_outlined,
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
        ],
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
    return DismissKeyboard(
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
  const _MediaTile({required this.message});

  final HistoryMessage message;

  @override
  Widget build(BuildContext context) {
    final path = message.localPath;
    final file = path != null && path.isNotEmpty ? File(path) : null;
    final remote = _photoUrl(message.url);
    final ImageProvider<Object>? image = file != null && file.existsSync()
        ? FileImage(file)
        : remote == null
        ? null
        : cachedUserImage(remote);
    return GestureDetector(
      onTap: () => _open(context, message),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12.r),
        child: ColoredBox(
          color: const Color(0xFFE8EEF8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image != null && message.messageType == 'image')
                Image(image: image, fit: BoxFit.cover)
              else
                Icon(
                  message.messageType == 'video'
                      ? Icons.videocam_outlined
                      : Icons.image_outlined,
                  color: AppColors.gradientViolet,
                ),
              if (message.messageType == 'video')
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
  });

  final HistoryMessage message;
  final bool playing;
  final bool loading;
  final Duration heard;
  final Duration? total;
  final VoidCallback onTap;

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
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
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

void _open(BuildContext context, HistoryMessage message) {
  final id = message.mediaId;
  if ((id == null || id.isEmpty) &&
      (message.localPath == null || message.localPath!.isEmpty)) {
    return;
  }
  context.push(
    AppRoutes.mediaLocation(
      id == null || id.isEmpty ? 'local' : id,
      message.messageType,
      file: message.localPath,
    ),
  );
}

enum _MediaKind { image, video, audio, file }

_MediaKind? _kindOf(String type) {
  return switch (type) {
    'image' => _MediaKind.image,
    'video' => _MediaKind.video,
    'audio' => _MediaKind.audio,
    'file' || 'document' => _MediaKind.file,
    _ => null,
  };
}

String? _photoUrl(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  if (path.startsWith('/')) return '${AppConfig.apiBaseUrl}$path';
  return null;
}
