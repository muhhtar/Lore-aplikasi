import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../shared/models/memory.dart';

/// Chip badge sumber kenangan: "Foto asli" / "Ilustrasi AI".
class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.source, this.compact = false});

  final ImageSource source;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isAi = source == ImageSource.ilustrasiAi;
    final color = isAi ? AppColors.capsule : AppColors.onSage;

    return Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
          : const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isAi ? AppColors.capsule.withValues(alpha: 0.14) : AppColors.sage,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAi ? Icons.auto_awesome : Icons.photo_camera_outlined,
            size: compact ? 11 : 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            source.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
