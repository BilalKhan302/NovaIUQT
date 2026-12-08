import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../models/call_models.dart';

class CallParticipantTile extends StatelessWidget {
  const CallParticipantTile({
    required this.name,
    required this.imageUrl,
    required this.status,
    this.video,
    this.muted = false,
    super.key,
  });

  final String name;
  final String imageUrl;
  final String status;
  final VideoTrack? video;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF1C2430)),
          if (video != null)
            VideoTrackRenderer(video!, fit: VideoViewFit.cover)
          else
            Center(child: _Avatar(name: name, imageUrl: imageUrl, size: 72)),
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
    );
  }
}

class CallRoster extends StatelessWidget {
  const CallRoster({
    required this.call,
    required this.room,
    required this.myId,
    required this.remoteMuted,
    super.key,
  });

  final CallRecord? call;
  final Room? room;
  final String? myId;
  final Map<String, bool> remoteMuted;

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
          imageUrl: '',
          status: 'joined',
          video: _videoOf(local),
          muted: local.isMuted,
        ),
      );
    }
    final remotes = room?.remoteParticipants.values ?? const Iterable<RemoteParticipant>.empty();
    for (final person in remotes) {
      seen.add(person.identity);
      tiles.add(
        CallParticipantTile(
          name: person.name.isEmpty ? person.identity : person.name,
          imageUrl: '',
          status: 'joined',
          video: _videoOf(person),
          muted: remoteMuted[person.identity] ?? person.isMuted,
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
        ),
      );
    }
    if (tiles.isEmpty) return const SizedBox.shrink();
    final columns = tiles.length <= 1 ? 1 : 2;
    return GridView.count(
      crossAxisCount: columns,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: tiles.length <= 2 ? 0.8 : 0.75,
      padding: const EdgeInsets.fromLTRB(16, 88, 16, 150),
      children: tiles,
    );
  }
}

class CallPrivateVideo extends StatelessWidget {
  const CallPrivateVideo({required this.room, required this.remoteMuted, super.key});

  final Room? room;
  final Map<String, bool> remoteMuted;

  @override
  Widget build(BuildContext context) {
    final local = room?.localParticipant;
    final remote = room?.remoteParticipants.values.firstOrNull;
    final remoteVideo = remote == null ? null : _videoOf(remote);
    final localVideo = local == null ? null : _videoOf(local);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (remoteVideo != null)
          VideoTrackRenderer(remoteVideo, fit: VideoViewFit.cover)
        else
          const ColoredBox(color: Color(0xFF101318)),
        if (localVideo != null)
          Positioned(
            right: 16,
            top: 72,
            width: 108,
            height: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: VideoTrackRenderer(localVideo, fit: VideoViewFit.cover),
            ),
          ),
        if (remote != null && (remoteMuted[remote.identity] ?? remote.isMuted))
          const Positioned(
            left: 16,
            top: 72,
            child: Icon(Icons.mic_off, color: Colors.white),
          ),
      ],
    );
  }
}

VideoTrack? _videoOf(Participant participant) {
  for (final publication in participant.videoTrackPublications) {
    final track = publication.track;
    if (track is VideoTrack && !publication.muted) return track;
  }
  return null;
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.imageUrl, required this.size});

  final String name;
  final String imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return CircleAvatar(
      radius: size / 2,
      backgroundImage: imageUrl.startsWith('http') ? CachedNetworkImageProvider(imageUrl) : null,
      child: imageUrl.startsWith('http')
          ? null
          : Text(letter, style: TextStyle(fontSize: size * 0.38)),
    );
  }
}
