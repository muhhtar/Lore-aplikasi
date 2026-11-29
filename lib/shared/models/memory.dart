import 'package:equatable/equatable.dart';

/// Sumber visual sebuah kenangan.
enum ImageSource { fotoAsli, ilustrasiAi }

/// Kode wire (snake_case) yang dipakai backend & kolom DB.
///
/// Penting: jangan kirim `enum.name` (mis. `fotoAsli`) — kolom DB adalah
/// ENUM('foto_asli','ilustrasi_ai') sehingga INSERT akan gagal.
extension ImageSourceWire on ImageSource {
  /// Nilai yang dikirim ke / diterima dari API.
  String get wire => switch (this) {
        ImageSource.fotoAsli => 'foto_asli',
        ImageSource.ilustrasiAi => 'ilustrasi_ai',
      };

  /// Parse nilai wire (toleran terhadap camelCase lama).
  static ImageSource fromWire(Object? value) {
    final raw = value?.toString() ?? '';
    if (raw == 'ilustrasi_ai' || raw == 'ilustrasiAi') {
      return ImageSource.ilustrasiAi;
    }
    return ImageSource.fotoAsli;
  }
}

/// Mood/kategori kenangan — sesuai wireframe.
enum MemoryMood { nasihat, liburan, lucu, hangat, haru, rindu }

/// Ekstensi label tampilan untuk enum.
extension MemoryMoodX on MemoryMood {
  /// Label Indonesia untuk ditampilkan di UI.
  String get label => switch (this) {
        MemoryMood.nasihat => 'Nasihat',
        MemoryMood.liburan => 'Liburan',
        MemoryMood.lucu => 'Lucu',
        MemoryMood.hangat => 'Hangat',
        MemoryMood.haru => 'Haru',
        MemoryMood.rindu => 'Rindu',
      };
}

extension ImageSourceX on ImageSource {
  /// Label badge: "Foto asli" / "Ilustrasi AI".
  String get label => switch (this) {
        ImageSource.fotoAsli => 'Foto asli',
        ImageSource.ilustrasiAi => 'Ilustrasi AI',
      };
}

/// Parse tanggal dari response API: 'YYYY-MM-DD' atau ISO 8601 lengkap.
DateTime parseApiDate(Object? value) {
  if (value is! String || value.isEmpty) {
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.tryParse(value) ??
      DateTime.tryParse(value.replaceAll(' ', 'T')) ??
      DateTime.fromMillisecondsSinceEpoch(0);
}

/// Entity kenangan — immutable.
class Memory extends Equatable {
  const Memory({
    required this.id,
    required this.title,
    required this.content,
    this.audioUrl,
    this.audioDurationSec,
    required this.date,
    required this.isApproximate,
    required this.mood,
    required this.imageSource,
    this.imageUrl,
    this.personIds = const [],
    this.albumIds = const [],
    this.place,
    this.isDraft = false,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String content;

  /// URL rekaman suara (opsional).
  final String? audioUrl;
  final int? audioDurationSec;

  /// Tanggal kejadian kenangan.
  final DateTime date;

  /// True bila pengguna hanya ingat kira-kira (mis. "sekitar 2019").
  final bool isApproximate;
  final MemoryMood mood;
  final ImageSource imageSource;
  final String? imageUrl;

  /// Id orang yang menandai kenangan ini.
  final List<String> personIds;

  /// Id album yang memuat kenangan ini.
  final List<String> albumIds;
  final String? place;
  final bool isDraft;
  final DateTime createdAt;

  /// Dari JSON response API (sudah camelCase dari backend).
  factory Memory.fromJson(Map<String, dynamic> json) {
    return Memory(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
      audioUrl: json['audioUrl'] as String?,
      audioDurationSec: (json['audioDurationSec'] as num?)?.toInt(),
      date: parseApiDate(json['date']),
      isApproximate: json['isApproximate'] as bool? ?? false,
      mood: MemoryMood.values.firstWhere(
        (m) => m.name == json['mood'],
        orElse: () => MemoryMood.hangat,
      ),
      imageSource: ImageSourceWire.fromWire(json['imageSource']),
      imageUrl: json['imageUrl'] as String?,
      personIds: List<String>.from(json['personIds'] as List? ?? const []),
      albumIds: List<String>.from(json['albumIds'] as List? ?? const []),
      place: json['place'] as String?,
      isDraft: json['isDraft'] as bool? ?? false,
      createdAt: parseApiDate(json['createdAt']),
    );
  }

  Memory copyWith({
    String? id,
    String? title,
    String? content,
    String? audioUrl,
    int? audioDurationSec,
    DateTime? date,
    bool? isApproximate,
    MemoryMood? mood,
    ImageSource? imageSource,
    String? imageUrl,
    List<String>? personIds,
    List<String>? albumIds,
    String? place,
    bool? isDraft,
    DateTime? createdAt,
  }) {
    return Memory(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      audioUrl: audioUrl ?? this.audioUrl,
      audioDurationSec: audioDurationSec ?? this.audioDurationSec,
      date: date ?? this.date,
      isApproximate: isApproximate ?? this.isApproximate,
      mood: mood ?? this.mood,
      imageSource: imageSource ?? this.imageSource,
      imageUrl: imageUrl ?? this.imageUrl,
      personIds: personIds ?? this.personIds,
      albumIds: albumIds ?? this.albumIds,
      place: place ?? this.place,
      isDraft: isDraft ?? this.isDraft,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        content,
        audioUrl,
        audioDurationSec,
        date,
        isApproximate,
        mood,
        imageSource,
        imageUrl,
        personIds,
        albumIds,
        place,
        isDraft,
        createdAt,
      ];
}
