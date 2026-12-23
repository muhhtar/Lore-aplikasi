import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/providers/repository_providers.dart';
import '../../../../shared/widgets/widgets.dart';

/// Layar Beranda.
///
/// Sapaan, aksi cepat (tambah kenangan, Lore Studio, kapsul waktu),
/// dan kenangan terbaru.
/// Lihat wireframe: Lore - 2. Beranda
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final memoriesAsync = ref.watch(allMemoriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-memory'),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kenangan'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(allMemoriesProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Sapaan + ringkasan.
            Text(
              _greeting(),
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            memoriesAsync.when(
              data: (memories) => Text(
                memories.isEmpty
                    ? 'Belum ada kenangan'
                    : '${memories.length} kenangan tersimpan',
                style: theme.textTheme.headlineSmall,
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => Text('Gagal memuat', style: theme.textTheme.headlineSmall),
            ),
            const SizedBox(height: 20),

            // Aksi cepat.
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.auto_awesome,
                    label: 'Lore Studio',
                    onTap: () => context.push('/lore-studio'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.lock_clock,
                    label: 'Kapsul Waktu',
                    onTap: () => context.push('/time-capsule'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Text('Kenangan terbaru', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),

            memoriesAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, _) => _ErrorBox(
                message: 'Gagal memuat kenangan.\nPastikan backend berjalan.',
                onRetry: () => ref.invalidate(allMemoriesProvider),
              ),
              data: (memories) {
                if (memories.isEmpty) {
                  return _EmptyBox(
                    icon: Icons.auto_stories_outlined,
                    message: 'Mulai abadikan kenangan pertamamu',
                  );
                }
                final recent = memories.take(5).toList();
                return Column(
                  children: [
                    for (final m in recent) ...[
                      MemoryCard(memory: m, compact: true,
                          onTap: () => context.push('/memory/${m.id}')),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: scheme.primary, size: 28),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ],
      ),
    );
  }
}
