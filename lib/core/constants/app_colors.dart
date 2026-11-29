import 'package:flutter/material.dart';

/// Palet warna aplikasi Lore — diambil dari wireframe.
///
/// Nuansa hangat & nostalgik: krem, cokelat kayu, aksen hijau sage.
abstract final class AppColors {
  // ── Terang ────────────────────────────────────────────────
  /// Latar utama terang (krem hangat).
  static const backgroundLight = Color(0xFFFBF3E4);

  /// Warna utama — cokelat kayu.
  static const primary = Color(0xFF8B5E3C);

  /// Teks utama — cokelat tua (bukan hitam murni agar tetap hangat).
  static const textLight = Color(0xFF3E2C20);

  /// Teks sekunder terang.
  static const textSecondaryLight = Color(0xFF7A6552);

  /// Kartu putih gading.
  static const cardLight = Color(0xFFFFFCF6);

  /// Aksen hijau sage untuk badge/chip.
  static const sage = Color(0xFFCFDACB);

  /// Teks di atas chip sage.
  static const onSage = Color(0xFF3F5140);

  // ── Gelap ─────────────────────────────────────────────────
  /// Latar utama gelap — cokelat sangat tua.
  static const backgroundDark = Color(0xFF1C140F);

  /// Surface gelap (kartu, app bar).
  static const surfaceDark = Color(0xFF2A1F18);

  /// Surface terangkat (dialog, bottom sheet).
  static const surfaceElevatedDark = Color(0xFF372A20);

  /// Teks utama gelap — krem.
  static const textDark = Color(0xFFF2E6D2);

  /// Teks sekunder gelap.
  static const textSecondaryDark = Color(0xFFBBA88F);

  /// Cokelat utama versi gelap — lebih terang agar kontras cukup.
  static const primaryDark = Color(0xFFC8926A);

  /// Aksen sage versi gelap.
  static const sageDark = Color(0xFF46584A);

  /// Teks di atas chip sage gelap.
  static const onSageDark = Color(0xFFD6E3D3);

  // ── Bersama ───────────────────────────────────────────────
  /// Warna kapsul waktu.
  static const capsule = Color(0xFF6B7F99);

  /// Warna status sukses.
  static const success = Color(0xFF6A9C78);

  /// Warna status peringatan.
  static const warning = Color(0xFFD9A441);

  /// Warna status error.
  static const error = Color(0xFFC1666B);
}
