import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show ThemeMode;

/// Entity pengaturan pengguna — immutable.
///
/// Disimpan sebagai dokumen `users/{uid}`.
class UserSettings extends Equatable {
  const UserSettings({
    this.reminderEnabled = true,
    this.reminderTime = '20:00',
    this.biometricEnabled = false,
    this.themeMode = 'system',
    this.favoriteIllustrationStyle,
    this.dailyIllustrationUsed = 0,
    this.dailyIllustrationLimit = 5,
  });

  /// Pengingat harian kenangan (format "HH:mm").
  final bool reminderEnabled;
  final String reminderTime;

  /// Kunci biometrik untuk membuka app.
  final bool biometricEnabled;

  /// 'system' | 'light' | 'dark'.
  final String themeMode;

  /// Gaya ilustrasi AI favorit di Lore Studio (mis. 'watercolor').
  final String? favoriteIllustrationStyle;

  /// Penggunaan ilustrasi AI hari ini / batas harian (default 5).
  final int dailyIllustrationUsed;
  final int dailyIllustrationLimit;

  /// Konversi [themeMode] string ke enum Flutter.
  ThemeMode get themeModeEnum => switch (themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  /// Sisa kuota ilustrasi AI hari ini.
  int get dailyIllustrationRemaining =>
      (dailyIllustrationLimit - dailyIllustrationUsed).clamp(0, dailyIllustrationLimit);

  /// Dari JSON response API (sudah camelCase dari backend).
  ///
  /// `reminderTime` backend mengirim 'HH:mm'.
  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      reminderEnabled: json['reminderEnabled'] as bool? ?? true,
      reminderTime: json['reminderTime'] as String? ?? '20:00',
      biometricEnabled: json['biometricEnabled'] as bool? ?? false,
      themeMode: json['themeMode'] as String? ?? 'system',
      favoriteIllustrationStyle: json['favoriteIllustrationStyle'] as String?,
      dailyIllustrationUsed:
          (json['dailyIllustrationUsed'] as num?)?.toInt() ?? 0,
      dailyIllustrationLimit:
          (json['dailyIllustrationLimit'] as num?)?.toInt() ?? 5,
    );
  }

  /// Body JSON untuk PUT /api/settings (hanya field non-default boleh dikirim).
  Map<String, dynamic> toJson() {
    return {
      'reminderEnabled': reminderEnabled,
      'reminderTime': reminderTime,
      'biometricEnabled': biometricEnabled,
      'themeMode': themeMode,
      'favoriteIllustrationStyle': favoriteIllustrationStyle,
      'dailyIllustrationUsed': dailyIllustrationUsed,
      'dailyIllustrationLimit': dailyIllustrationLimit,
    };
  }

  UserSettings copyWith({
    bool? reminderEnabled,
    String? reminderTime,
    bool? biometricEnabled,
    String? themeMode,
    String? favoriteIllustrationStyle,
    int? dailyIllustrationUsed,
    int? dailyIllustrationLimit,
  }) {
    return UserSettings(
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      themeMode: themeMode ?? this.themeMode,
      favoriteIllustrationStyle:
          favoriteIllustrationStyle ?? this.favoriteIllustrationStyle,
      dailyIllustrationUsed: dailyIllustrationUsed ?? this.dailyIllustrationUsed,
      dailyIllustrationLimit: dailyIllustrationLimit ?? this.dailyIllustrationLimit,
    );
  }

  @override
  List<Object?> get props => [
        reminderEnabled,
        reminderTime,
        biometricEnabled,
        themeMode,
        favoriteIllustrationStyle,
        dailyIllustrationUsed,
        dailyIllustrationLimit,
      ];
}
