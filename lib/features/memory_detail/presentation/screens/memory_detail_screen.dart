import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_client.dart' show resolveFileUrl;
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/memory.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../../../../shared/widgets/widgets.dart';

/// Layar Detail Kenangan.
///
/// Tampilkan foto, cerita, audio player, tempat; edit (nanti) & hapus.
/// Lihat wireframe: Lore - 6. Detail Kenangan
class MemoryDetailScreen extends ConsumerWidget {
  const MemoryDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(memoryDetailProvider(id));
    final theme = Theme.of(context);

    return async.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Kenangan')),
        body: Center(child: Text('Gagal memuat: $e')),
      ),
      data: (memory) {
        if (memory == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Kenangan')),
            body: const Center(child: Text('Kenangan tidak ditemukan')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Kenangan'),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, ref),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Foto.
              if (memory.imageUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: CachedNetworkImage(
                    imageUrl: resolveFileUrl(memory.imageUrl),
                    fit: BoxFit.cover,
                    placeholder: (c, u) =>
                        const ShimmerPlaceholder(height: 220, borderRadius: 16),
                    errorWidget: (c, u, e) =>
                        const SizedBox(height: 120, child: ColoredBox(color: Colors.black12)),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              Text(memory.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    memory.isApproximate
                        ? 'sekitar ${fullDateLabel(memory.date)}'
                        : fullDateLabel(memory.date),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SourceBadge(source: memory.imageSource, compact: true),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  Chip(
                    avatar: Icon(moodIcon(memory.mood), size: 16),
                    label: Text(memory.mood.label),
                  ),
                  if (memory.place != null)
                    Chip(
                      avatar: const Icon(Icons.place_outlined, size: 16),
                      label: Text(memory.place!),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Cerita.
              Text(memory.content, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 16),

              // Audio player.
              if (memory.audioUrl != null) _AudioPlayerBox(url: resolveFileUrl(memory.audioUrl)),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kenangan?'),
        content: const Text('Kenangan yang dihapus tidak bisa dikembalikan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    try {
      await ref.read(memoryRepositoryProvider).deleteMemory(id);
      ref.invalidate(allMemoriesProvider);
      ref.invalidate(memoriesProvider);
      if (context.mounted) context.pop();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
      }
    }
  }
}

/// Pemutar audio sederhana: putar/jeda + posisi.
class _AudioPlayerBox extends StatefulWidget {
  const _AudioPlayerBox({required this.url});
  final String url;

  @override
  State<_AudioPlayerBox> createState() => _AudioPlayerBoxState();
}

class _AudioPlayerBoxState extends State<_AudioPlayerBox> {
  final _player = AudioPlayer();
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _position = Duration.zero;
        });
      }
    });
    _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.pause();
        setState(() => _playing = false);
      } else {
        if (_position == Duration.zero) {
          await _player.play(UrlSource(widget.url));
        } else {
          await _player.resume();
        }
        setState(() => _playing = true);
      }
    } catch (_) {
      setState(() => _error = true);
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Gagal memuat rekaman suara'),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            IconButton.filledTonal(
              onPressed: _toggle,
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rekaman suara', style: Theme.of(context).textTheme.labelMedium),
                  Slider(
                    value: _position.inMilliseconds
                        .clamp(0, _duration.inMilliseconds)
                        .toDouble(),
                    max: _duration.inMilliseconds.toDouble().clamp(1, double.infinity),
                    onChanged: (v) => _player.seek(Duration(milliseconds: v.round())),
                  ),
                ],
              ),
            ),
            Text(
              '${_fmt(_position)} / ${_fmt(_duration)}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
