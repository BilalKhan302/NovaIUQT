import 'package:iuqt/app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../models/call_models.dart';
import 'call_chrome.dart';

class CallSignals extends StatefulWidget {
  const CallSignals({
    required this.room,
    required this.revision,
    required this.builder,
    super.key,
  });

  final Room? room;
  final int revision;
  final Widget Function(BuildContext context, Map<String, double> levels) builder;

  @override
  State<CallSignals> createState() => _CallSignalsState();
}

class _CallSignalsState extends State<CallSignals> {
  EventsListener<RoomEvent>? _events;
  Room? _room;
  var _levels = const <String, double>{};

  @override
  void initState() {
    super.initState();
    _bind(widget.room);
  }

  @override
  void didUpdateWidget(CallSignals oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room != widget.room) {
      _bind(widget.room);
      return;
    }
    if (oldWidget.revision != widget.revision) _read();
  }

  @override
  void dispose() {
    _events?.dispose();
    super.dispose();
  }

  void _bind(Room? room) {
    _events?.dispose();
    _events = null;
    _room = room;
    if (room == null) {
      _levels = const {};
      return;
    }
    _events = room.createListener()
      ..on<ActiveSpeakersChangedEvent>((_) => _read());
    _read();
  }

  void _read() {
    final room = _room;
    if (room == null || !mounted) return;
    final next = <String, double>{};
    void take(Participant? person) {
      if (person == null || !person.isSpeaking) return;
      final level = person.audioLevel;
      next[person.identity] = level <= 0 ? 0.35 : level.clamp(0, 1).toDouble();
    }

    take(room.localParticipant);
    for (final person in room.remoteParticipants.values) {
      take(person);
    }
    setState(() => _levels = next);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _levels);
}

class CallParticipantTile extends StatelessWidget {
  const CallParticipantTile({
    required this.name,
    required this.imageUrl,
    required this.status,
    this.video,
    this.muted = false,
    this.mirror = false,
    this.speaking = false,
    this.level = 0,
    this.audio = false,
    this.onTap,
    super.key,
  });

  final String name;
  final String imageUrl;
  final String status;
  final VideoTrack? video;
  final bool muted;
  final bool mirror;
  final bool speaking;
  final double level;
  final bool audio;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (audio) {
      final ink = Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : const Color(0xFF1C2430);
      return SizedBox(
        width: 108,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CallAvatar(
              name: name,
              imageUrl: imageUrl,
              size: 76,
              speaking: speaking,
              level: level,
            ),
            const SizedBox(height: 8),
            Text(
              status == 'ringing' ? '$name · ringing' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: ink, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            if (speaking)
              CallWaveform(level: level, color: AppColors.gradientViolet)
            else if (muted)
              Icon(Icons.mic_off, size: 16, color: ink.withValues(alpha: 0.7)),
          ],
        ),
      );
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.all(speaking ? 3 : 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: speaking ? AppColors.brandGradient : null,
      ),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF1C2430)),
          if (video != null)
            VideoTrackRenderer(
              video!,
              fit: VideoViewFit.cover,
              mirrorMode: mirror ? VideoViewMirrorMode.mirror : VideoViewMirrorMode.off,
            )
          else
            Center(
              child: CallAvatar(
                name: name,
                imageUrl: imageUrl,
                size: 72,
                speaking: speaking,
                level: level,
              ),
            ),
          if (onTap != null)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
              ),
            ),
          if (speaking)
            Positioned(
              top: 10,
              right: 10,
              child: CallWaveform(level: level),
            ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    status == 'ringing' ? '$name · ringing' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
                if (muted) const Icon(Icons.mic_off, color: Colors.white, size: 16),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class CallRoster extends StatelessWidget {
  const CallRoster({
    required this.call,
    required this.room,
    required this.myId,
    required this.remoteMuted,
    this.mirrorLocal = true,
    this.chrome = true,
    this.video = false,
    this.myImage = '',
    this.levels = const {},
    this.onTileTap,
    super.key,
  });

  final CallRecord? call;
  final Room? room;
  final String? myId;
  final Map<String, bool> remoteMuted;
  final bool mirrorLocal;
  final bool chrome;
  final bool video;
  final String myImage;
  final Map<String, double> levels;
  final VoidCallback? onTileTap;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[];
    final seen = <String>{};
    final local = room?.localParticipant;
    if (local != null) {
      seen.add(local.identity);
      tiles.add(
        CallParticipantTile(
          name: 'You',
          imageUrl: myImage,
          status: 'joined',
          video: video ? _videoOf(local) : null,
          muted: local.isMuted,
          mirror: mirrorLocal,
          speaking: levels.containsKey(local.identity),
          level: levels[local.identity] ?? 0,
          audio: !video,
          onTap: onTileTap,
        ),
      );
    }
    final remotes = room?.remoteParticipants.values ?? const Iterable<RemoteParticipant>.empty();
    for (final person in remotes) {
      seen.add(person.identity);
      final known = call?.participantFor(person.identity);
      tiles.add(
        CallParticipantTile(
          name: person.name.isEmpty
              ? (known?.label ?? person.identity)
              : person.name,
          imageUrl: callImageUrl(known?.profileImage),
          status: 'joined',
          video: video ? _videoOf(person) : null,
          muted: remoteMuted[person.identity] ?? person.isMuted,
          speaking: levels.containsKey(person.identity),
          level: levels[person.identity] ?? 0,
          audio: !video,
          onTap: onTileTap,
        ),
      );
    }
    for (final person in call?.participants ?? const <CallParticipant>[]) {
      if (seen.contains(person.userId) || person.userId == myId) continue;
      if (!person.isRinging && !person.isJoined) continue;
      tiles.add(
        CallParticipantTile(
          name: person.label,
          imageUrl: callImageUrl(person.profileImage),
          status: person.status,
          audio: !video,
          onTap: onTileTap,
        ),
      );
    }
    if (tiles.isEmpty) return const SizedBox.shrink();
    final pad = EdgeInsets.fromLTRB(16, chrome ? 88 : 16, 16, chrome ? 180 : 16);
    if (!video) {
      return Padding(
        padding: pad,
        child: Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 18,
            runSpacing: 18,
            children: tiles,
          ),
        ),
      );
    }
    if (tiles.length == 1) {
      return Padding(padding: pad, child: tiles.first);
    }
    if (tiles.length == 2) {
      return Padding(
        padding: pad,
        child: Column(
          children: [
            Expanded(flex: 3, child: tiles[0]),
            const SizedBox(height: 8),
            Expanded(flex: 2, child: tiles[1]),
          ],
        ),
      );
    }
    final columns = tiles.length <= 6 ? 2 : 3;
    final pageSize = columns * 3;
    if (tiles.length <= pageSize) {
      return _tileGrid(tiles, columns, pad);
    }
    final pages = <List<Widget>>[];
    for (var start = 0; start < tiles.length; start += pageSize) {
      final end = start + pageSize > tiles.length ? tiles.length : start + pageSize;
      pages.add(tiles.sublist(start, end));
    }
    return PageView(
      children: [
        for (final page in pages) _tileGrid(page, columns, pad),
      ],
    );
  }

  Widget _tileGrid(List<Widget> tiles, int columns, EdgeInsets padding) {
    return GridView.count(
      crossAxisCount: columns,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: tiles.length <= 2 ? 0.8 : 0.75,
      padding: padding,
      children: tiles,
    );
  }
}

class CallPrivateVideo extends StatefulWidget {
  const CallPrivateVideo({
    required this.room,
    required this.remoteMuted,
    required this.mirrorLocal,
    required this.onStageTap,
    super.key,
  });

  final Room? room;
  final Map<String, bool> remoteMuted;
  final bool mirrorLocal;
  final VoidCallback onStageTap;

  @override
  State<CallPrivateVideo> createState() => _CallPrivateVideoState();
}

class _CallPrivateVideoState extends State<CallPrivateVideo> {
  static const _smallWidth = 108.0;
  static const _smallHeight = 160.0;

  final _stageKey = GlobalKey();
  var _localLarge = false;
  var _hidden = false;
  var _dockRight = true;
  var _dragged = false;
  double _dx = 0;
  double _dy = 72;
  var _placed = false;
  Offset _grab = Offset.zero;

  RenderBox? get _stageBox {
    final box = _stageKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.attached && box.hasSize) return box;
    return null;
  }

  void _swap() => setState(() => _localLarge = !_localLarge);

  void _moveTo(Offset stagePoint, Size stage) {
    final nextX = stagePoint.dx - _grab.dx;
    final nextY = stagePoint.dy - _grab.dy;
    const minY = 8.0;
    final maxY = stage.height - _smallHeight - 8;
    setState(() {
      _dx = nextX;
      _dy = _between(nextY, minY, maxY < minY ? minY : maxY);
    });
  }

  void _finishDrag(DragEndDetails details, Size stage) {
    final velocity = details.velocity.pixelsPerSecond.dx;
    final maxX = stage.width - _smallWidth - 8;
    final restMaxY = stage.height - _smallHeight - 180;
    final offLeft = _dx < -_smallWidth * 0.35 || (_dx < 0 && velocity < -700);
    final offRight =
        _dx > maxX + _smallWidth * 0.35 || (_dx > maxX && velocity > 700);
    setState(() {
      if (offLeft) {
        _hidden = true;
        _dockRight = false;
        return;
      }
      if (offRight) {
        _hidden = true;
        _dockRight = true;
        return;
      }
      final center = _dx + _smallWidth / 2;
      _dx = center < stage.width / 2 ? 8 : (maxX < 8 ? 8 : maxX);
      _dy = _between(_dy, 8, restMaxY < 8 ? 8 : restMaxY);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _dragged = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final local = widget.room?.localParticipant;
    final remote = widget.room?.remoteParticipants.values.firstOrNull;
    final localVideo = local == null ? null : _videoOf(local);
    final remoteVideo = remote == null ? null : _videoOf(remote);
    final large = _localLarge ? localVideo : remoteVideo;
    final small = _localLarge ? remoteVideo : localVideo;
    final showSmall = local != null || remote != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stage = Size(constraints.maxWidth, constraints.maxHeight);
        final maxX = stage.width - _smallWidth - 8;
        final maxY = stage.height - _smallHeight - 8;
        if (!_placed && stage.width.isFinite && stage.height.isFinite) {
          _dx = maxX < 8 ? 8 : maxX;
          _dy = _between(72, 8, maxY < 8 ? 8 : maxY);
          _placed = true;
        }
        return Stack(
          key: _stageKey,
          fit: StackFit.expand,
          children: [
            _PinnedVideo(
              key: ValueKey(_localLarge ? 'local-video' : 'remote-video'),
              track: large,
              large: true,
              mirror: _localLarge && widget.mirrorLocal,
              onTap: widget.onStageTap,
            ),
            if (showSmall && !_hidden)
              _PinnedVideo(
                key: ValueKey(_localLarge ? 'remote-video' : 'local-video'),
                track: small,
                large: false,
                mirror: !_localLarge && widget.mirrorLocal,
                left: _dx,
                top: _dy,
                onTap: () {
                  if (_dragged) return;
                  _swap();
                },
                onPanStart: (details) {
                  _dragged = false;
                  _grab = details.localPosition;
                },
                onPanUpdate: (details) {
                  final box = _stageBox;
                  if (box == null) return;
                  _dragged = true;
                  _moveTo(box.globalToLocal(details.globalPosition), box.size);
                },
                onPanEnd: (details) {
                  final box = _stageBox;
                  _finishDrag(details, box?.size ?? stage);
                },
                onPanCancel: () => _dragged = false,
              ),
            if (_hidden)
              Positioned(
                left: _dockRight ? null : 0,
                right: _dockRight ? 0 : null,
                top: _between(_dy, 64, maxY < 64 ? 64 : maxY),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() {
                    _hidden = false;
                    _dx = _dockRight ? (maxX < 8 ? 8 : maxX) : 8;
                  }),
                  child: Container(
                    width: 28,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.horizontal(
                        left: _dockRight ? const Radius.circular(12) : Radius.zero,
                        right: _dockRight ? Radius.zero : const Radius.circular(12),
                      ),
                    ),
                    child: Icon(
                      _dockRight ? Icons.chevron_left : Icons.chevron_right,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            if (remote != null && (widget.remoteMuted[remote.identity] ?? remote.isMuted))
              const Positioned(
                left: 16,
                top: 72,
                child: Icon(Icons.mic_off, color: Colors.white),
              ),
          ],
        );
      },
    );
  }
}

class _PinnedVideo extends StatelessWidget {
  const _PinnedVideo({
    required this.track,
    required this.large,
    required this.onTap,
    this.mirror = false,
    this.left = 0,
    this.top = 0,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
    this.onPanCancel,
    super.key,
  });

  final VideoTrack? track;
  final bool large;
  final bool mirror;
  final VoidCallback onTap;
  final double left;
  final double top;
  final GestureDragStartCallback? onPanStart;
  final GestureDragUpdateCallback? onPanUpdate;
  final GestureDragEndCallback? onPanEnd;
  final GestureDragCancelCallback? onPanCancel;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: large ? 0 : left,
      top: large ? 0 : top,
      right: large ? 0 : null,
      bottom: large ? 0 : null,
      width: large ? null : 108,
      height: large ? null : 160,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(large ? 0 : 14),
          border: large ? null : Border.all(color: Colors.white, width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(large ? 0 : 12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _VideoSurface(track: track, mirror: mirror),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  onPanStart: onPanStart,
                  onPanUpdate: onPanUpdate,
                  onPanEnd: onPanEnd,
                  onPanCancel: onPanCancel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoSurface extends StatelessWidget {
  const _VideoSurface({required this.track, this.mirror = false});

  final VideoTrack? track;
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    if (track == null) return const ColoredBox(color: Color(0xFF101318));
    return IgnorePointer(
      child: VideoTrackRenderer(
        track!,
        fit: VideoViewFit.cover,
        mirrorMode: mirror ? VideoViewMirrorMode.mirror : VideoViewMirrorMode.off,
      ),
    );
  }
}

class CallFloatingVideo extends StatelessWidget {
  const CallFloatingVideo({
    required this.room,
    required this.mirrorLocal,
    super.key,
  });

  final Room? room;
  final bool mirrorLocal;

  @override
  Widget build(BuildContext context) {
    final local = room?.localParticipant;
    final remote = room?.remoteParticipants.values.firstOrNull;
    final remoteTrack = remote == null ? null : _videoOf(remote);
    final localTrack = local == null ? null : _videoOf(local);
    final track = remoteTrack ?? localTrack;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 112,
        height: 168,
        child: _VideoSurface(
          track: track,
          mirror: remoteTrack == null && mirrorLocal,
        ),
      ),
    );
  }
}

double _between(double value, double min, double max) {
  if (value < min) return min;
  if (value > max) return max;
  return value;
}

VideoTrack? _videoOf(Participant participant) {
  for (final publication in participant.videoTrackPublications) {
    final track = publication.track;
    if (track is VideoTrack && !publication.muted) return track;
  }
  return null;
}

