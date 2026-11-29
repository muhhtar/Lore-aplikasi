import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/time_capsule.dart';
import '../../../../shared/providers/repository_providers.dart';

/// Layar Kapsul Waktu.
///
/// Daftar kapsul (terkunci dengan hitung mundur, atau siap dibuka),
/// buat kapsul baru, buka kapsul saat tanggal tiba.
/// Lihat wireframe: Lore - 8. Kapsul Waktu
class TimeCapsuleScreen extends ConsumerWidget {
  const TimeCapsuleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(capsulesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kapsul Waktu')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(context, ref),
        icon: const Icon(Icons.lock_clock),
        label: const Text('Buat Kapsul'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Gagal memuat kapsul waktu'),
              TextButton(
                onPressed: () => ref.invalidate(capsulesProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
        data: (capsules) {
          if (capsules.isEmpty) {
            return const Center(
              child: Text('Belum ada kapsul waktu.\nBuat pesan untuk masa depan!',
                  textAlign: TextAlign.center),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(capsulesProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
              itemCount: capsules.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) =>
                  _CapsuleCard(capsule: capsules[i]),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context, WidgetRef ref) async {
    final titleController = TextEditingController();
    final letterController = TextEditingController();
    DateTime? openDate;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Kapsul waktu baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Judul'),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(
                    openDate == null
                        ? 'Pilih tanggal dibuka'
                        : fullDateLabel(openDate!),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => openDate = picked);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: letterController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Surat untuk masa depan',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (created != true) return;
    if (!context.mounted) return;
    if (titleController.text.trim().isEmpty || openDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Judul dan tanggal wajib diisi')),
      );
      return;
    }

    try {
      await ref.read(timeCapsuleRepositoryProvider).createTimeCapsule(
            TimeCapsule(
              id: '',
              title: titleController.text.trim(),
              openDate: openDate!,
              isLocked: true,
              letterText: letterController.text.trim(),
            ),
          );
      ref.invalidate(capsulesProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal: $e')));
      }
    }
  }
}

class _CapsuleCard extends ConsumerWidget {
  const _CapsuleCard({required this.capsule});
  final TimeCapsule capsule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final days = daysUntil(capsule.openDate);
    final canOpen = days <= 0 && capsule.isLocked;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  capsule.isLocked ? Icons.lock_clock : Icons.mark_email_read_outlined,
                  color: capsule.isLocked ? theme.colorScheme.primary : theme.colorScheme.tertiary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(capsule.title, style: theme.textTheme.titleMedium),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () async {
                    await ref
                        .read(timeCapsuleRepositoryProvider)
                        .deleteTimeCapsule(capsule.id);
                    ref.invalidate(capsulesProvider);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (capsule.isLocked) ...[
              Text(
                days > 0
                    ? 'Dibuka ${fullDateLabel(capsule.openDate)} • $days hari lagi'
                    : 'Siap dibuka!',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (canOpen) ...[
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () async {
                    await ref.read(timeCapsuleRepositoryProvider).updateTimeCapsule(
                          capsule.copyWith(isLocked: false),
                        );
                    ref.invalidate(capsulesProvider);
                  },
                  child: const Text('Buka Kapsul'),
                ),
              ],
            ] else ...[
              Text(capsule.letterText.isEmpty
                  ? '(tanpa surat)'
                  : capsule.letterText,
                  style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Text(
                'Dibuka ${fullDateLabel(capsule.openDate)}',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
