import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_client.dart' show resolveFileUrl;
import '../../shared/models/memory.dart';
import 'shimmer_placeholder.dart';
import 'source_badge.dart';

/// Kartu kenangan: thumbnail rounded + judul + "bulan tahun · mood" + badge.
class MemoryCard extends StatelessWidget {
  const MemoryCard({
    super.key,
    required this.memory,
    this.onTap,
    this.compact = false,
  });

  final Memory memory;
  final VoidCallback? onTap;

  /// true → tanpa thumbnail, cocok untuk list padat.
  final bool compact;

  static final DateFormat _monthYear = DateFormat('MMMM yyyy', 'id');

  /// "Maret 2019" atau "sekitar Maret 2019" bila tanggal perkiraan.
  String get _dateLabel {
    final label = _monthYear.format(memory.date);
    return memory.isApproximate ? 'sekitar $label' : label;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: compact
            ? _buildCompact(context, theme)
            : _buildFull(context, theme),
      ),
    );
  }

  Widget _buildFull(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Thumbnail
        AspectRatio(
          aspectRatio: 16 / 9,
          child: memory.imageUrl == null
              ? _fallbackThumb(context)
              : CachedNetworkImage(
                  imageUrl: resolveFileUrl(memory.imageUrl),
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      const ShimmerPlaceholder(borderRadius: 0),
                  errorWidget: (context, url, error) =>
                      _fallbackThumb(context),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                memory.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                '$_dateLabel · ${memory.mood.label}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  SourceBadge(source: memory.imageSource, compact: true),
                  if (memory.place != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        memory.place!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                    const Icon(Icons.place_outlined, size: 14),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompact(BuildContext context, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          // Thumbnail kecil rounded.
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 64,
              height: 64,
              child: memory.imageUrl == null
                  ? _fallbackThumb(context)
                  : CachedNetworkImage(
                      imageUrl: resolveFileUrl(memory.imageUrl),
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          const ShimmerPlaceholder(borderRadius: 12),
                      errorWidget: (context, url, error) =>
                          _fallbackThumb(context),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  memory.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '$_dateLabel · ${memory.mood.label}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                SourceBadge(source: memory.imageSource, compact: true),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }

  /// Thumbnail fallback saat tidak ada gambar.
  Widget _fallbackThumb(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Icon(
        Icons.auto_stories_outlined,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    );
  }
}
