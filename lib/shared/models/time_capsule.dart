import 'package:equatable/equatable.dart';

import 'memory.dart' show parseApiDate;

/// Entity kapsul waktu — immutable.
///
/// Disimpan di `capsules` (id, user_id, title, open_date, is_locked, letter_text).
/// Kapsul terkunci sampai [openDate] tiba.
class TimeCapsule extends Equatable {
  const TimeCapsule({
    required this.id,
    required this.title,
    required this.openDate,
    required this.isLocked,
    this.memoryIds = const [],
    this.letterText = '',
  });

  final String id;
  final String title;

  /// Tanggal kapsul boleh dibuka.
  final DateTime openDate;

  /// Status kunci. Saat [openDate] tercapai, kapsul dibuka otomatis.
  final bool isLocked;

  /// Kenangan yang dikunci di dalam kapsul.
  final List<String> memoryIds;

  /// Surat/kutipan teks bebas di dalam kapsul.
  final String letterText;

  /// Dari JSON response API (sudah camelCase dari backend).
  factory TimeCapsule.fromJson(Map<String, dynamic> json) {
    return TimeCapsule(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      openDate: parseApiDate(json['openDate']),
      isLocked: json['isLocked'] as bool? ?? true,
      memoryIds: List<String>.from(json['memoryIds'] as List? ?? const []),
      letterText: json['letterText'] as String? ?? '',
    );
  }

  TimeCapsule copyWith({
    String? id,
    String? title,
    DateTime? openDate,
    bool? isLocked,
    List<String>? memoryIds,
    String? letterText,
  }) {
    return TimeCapsule(
      id: id ?? this.id,
      title: title ?? this.title,
      openDate: openDate ?? this.openDate,
      isLocked: isLocked ?? this.isLocked,
      memoryIds: memoryIds ?? this.memoryIds,
      letterText: letterText ?? this.letterText,
    );
  }

  @override
  List<Object?> get props =>
      [id, title, openDate, isLocked, memoryIds, letterText];
}
