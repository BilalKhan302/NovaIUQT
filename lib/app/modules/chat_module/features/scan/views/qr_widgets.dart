import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/qr_payload.dart';

class ScanAvatar extends StatelessWidget {
  const ScanAvatar({required this.name, required this.imageUrl, this.radius = 52, super.key});

  final String name;
  final String imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final resolved = scanImageUrl(imageUrl);
    final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFE8EEF5),
      backgroundImage: resolved.startsWith('http') ? CachedNetworkImageProvider(resolved) : null,
      child: resolved.startsWith('http')
          ? null
          : Text(letter, style: TextStyle(fontSize: radius * 0.7, color: const Color(0xFF1C2430))),
    );
  }
}
