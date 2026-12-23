import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../shared/models/memory.dart';

/// Ikon untuk mood — dipakai bersama (chip, detail, kartu).
IconData moodIcon(MemoryMood mood) => switch (mood) {
      MemoryMood.nasihat => Icons.forum_outlined,
      MemoryMood.liburan => Icons.flight_outlined,
      MemoryMood.lucu => Icons.mood,
      MemoryMood.hangat => Icons.local_fire_department_outlined,
      MemoryMood.haru => Icons.favorite_outline,
      MemoryMood.rindu => Icons.nightlight_outlined,
    };

/// Chip mood tunggal (ikon + label) — bisa dipilih bila [selected].
class MoodChip extends StatelessWidget {
  const MoodChip({
    super.key,
    required this.mood,
    this.selected = false,
    this.onSelected,
  });

  final MemoryMood mood;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(mood.label),
      avatar: Icon(moodIcon(mood), size: 16),
      selected: selected,
      onSelected: onSelected,
    );
  }
}

/// Deretan chip mood untuk filter — bisa pilih salah satu atau semua.
class FilterChipRow extends StatelessWidget {
  const FilterChipRow({
    super.key,
    required this.selected,
    this.onChanged,
    this.includeAll = true,
  });

  /// Mood terpilih, atau null = "Semua".
  final MemoryMood? selected;
  final ValueChanged<MemoryMood?>? onChanged;

  /// Tampilkan chip "Semua" di awal baris.
  final bool includeAll;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (includeAll) ...[
            FilterChip(
              label: const Text('Semua'),
              selected: selected == null,
              onSelected: (_) => onChanged?.call(null),
            ),
            const SizedBox(width: 8),
          ],
          for (final mood in MemoryMood.values) ...[
            MoodChip(
              mood: mood,
              selected: selected == mood,
              onSelected: (v) => onChanged?.call(v ? mood : null),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

/// Palet ikon mood dipakai bersama di UI (mis. dot kecil di kartu).
Color moodColor(MemoryMood mood) => switch (mood) {
      MemoryMood.nasihat => AppColors.primary,
      MemoryMood.liburan => AppColors.capsule,
      MemoryMood.lucu => AppColors.warning,
      MemoryMood.hangat => AppColors.success,
      MemoryMood.haru => AppColors.error,
      MemoryMood.rindu => const Color(0xFF7B6FA8),
    };
