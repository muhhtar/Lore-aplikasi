import 'package:equatable/equatable.dart';

/// Entity album — immutable.
///
/// Disimpan di `users/{uid}/albums/{id}`.
class Album extends Equatable {
  const Album({
    required this.id,
    required this.name,
    this.coverUrl,
    this.memoryCount = 0,
  });

  final String id;
  final String name;

  /// URL sampul album (opsional — bisa diturunkan dari kenangan pertama).
  final String? coverUrl;

  /// Jumlah kenangan di album ini (denormalisasi untuk daftar cepat).
  final int memoryCount;

  /// Dari JSON response API (sudah camelCase dari backend).
  factory Album.fromJson(Map<String, dynamic> json) {
    return Album(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      coverUrl: json['coverUrl'] as String?,
      memoryCount: (json['memoryCount'] as num?)?.toInt() ?? 0,
    );
  }

  Album copyWith({
    String? id,
    String? name,
    String? coverUrl,
    int? memoryCount,
  }) {
    return Album(
      id: id ?? this.id,
      name: name ?? this.name,
      coverUrl: coverUrl ?? this.coverUrl,
      memoryCount: memoryCount ?? this.memoryCount,
    );
  }

  @override
  List<Object?> get props => [id, name, coverUrl, memoryCount];
}
