import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';

/// Avatar bulat dengan foto (bila ada) atau inisial warna sage.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.label,
    this.avatarUrl,
    this.radius = 22,
  });

  /// Nama atau email — dipakai untuk inisial.
  final String label;

  /// URL foto profil (relatif atau absolut).
  final String? avatarUrl;

  final double radius;

  @override
  Widget build(BuildContext context) {
    final full = resolveFileUrl(avatarUrl);
    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
      foregroundImage: full.isEmpty ? null : CachedNetworkImageProvider(full),
      child: Text(
        _initials(label),
        style: TextStyle(
          fontSize: radius * 0.7,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  String _initials(String source) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed[0].toUpperCase();
  }
}
