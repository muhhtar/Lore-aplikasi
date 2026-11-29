import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/models/memory.dart';
import '../../../../shared/providers/repository_providers.dart';
import '../../../../shared/widgets/widgets.dart';

/// Layar Linimasa.
///
/// Daftar kenangan kronologis + filter mood (FilterChipRow).
/// Lihat wireframe: Lore - 3. Linimasa
class TimelineScreen extends ConsumerStatefulWidget {
  const TimelineScreen({super.key});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  MemoryMood? _selectedMood;

  @override
  Widget build(BuildContext context) {
    final filter = (albumId: null, mood: _selectedMood);
    final memoriesAsync = ref.watch(memoriesProvider(filter));

    return Scaffold(
      appBar: AppBar(title: const Text('Linimasa')),
      body: Column(
        children: [
          // Filter mood.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: FilterChipRow(
              selected: _selectedMood,
              onChanged: (mood) => setState(() => _selectedMood = mood),
            ),
          ),
          Expanded(
            child: memoriesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Gagal memuat linimasa'),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => ref.invalidate(memoriesProvider(filter)),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
              data: (memories) {
                if (memories.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada kenangan untuk filter ini'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(memoriesProvider(filter).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                    itemCount: memories.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => MemoryCard(
                      memory: memories[i],
                      onTap: () => context.push('/memory/${memories[i].id}'),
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
