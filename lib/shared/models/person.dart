import 'package:equatable/equatable.dart';

/// Entity orang (tokoh dalam kenangan) — immutable.
///
/// Disimpan di `users/{uid}/people/{id}`.
class Person extends Equatable {
  const Person({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.memoryCount = 0,
  });

  final String id;
  final String name;

  /// URL foto profil (opsional).
  final String? avatarUrl;

  /// Jumlah kenangan yang menandai orang ini (denormalisasi).
  final int memoryCount;

  /// Dari JSON response API (sudah camelCase dari backend).
  factory Person.fromJson(Map<String, dynamic> json) {
    return Person(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      memoryCount: (json['memoryCount'] as num?)?.toInt() ?? 0,
    );
  }

  Person copyWith({
    String? id,
    String? name,
    String? avatarUrl,
    int? memoryCount,
  }) {
    return Person(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      memoryCount: memoryCount ?? this.memoryCount,
    );
  }

  @override
  List<Object?> get props => [id, name, avatarUrl, memoryCount];
}
