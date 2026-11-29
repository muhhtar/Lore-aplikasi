import 'dart:async';
import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Rekaman suara sederhana berbasis package `record`.
///
/// Catatan penting soal `record` 7.x:
/// - `start()`/`stop()` bisa melempar exception; wajib dibungkus try/catch.
/// - Error asinkron juga dikirim lewat `onStateChanged()` (bukan hanya throw),
///   jadi stream itu didengarkan agar kegagalan tidak hilang diam-diam.
/// - `dispose()` bersifat async dan wajib di-await agar mikrofon dilepas.
class SimpleAudioRecorder {
  SimpleAudioRecorder() {
    // Tangkap error asinkron dari plugin supaya bisa dilaporkan ke pengguna.
    _stateSub = _recorder.onStateChanged().listen(
      (_) {},
      onError: (Object error) {
        lastError = 'Plugin perekam: $error';
        debugPrint('[SimpleAudioRecorder] state error: $error');
      },
    );
  }

  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<RecordState>? _stateSub;

  /// Pesan error terakhir (null bila tidak ada) — ditampilkan di UI.
  String? lastError;

  /// Minta izin mikrofon. True bila diberikan.
  Future<bool> requestPermission() async {
    try {
      // request: true → sekaligus memunculkan dialog izin bila belum ada.
      return await _recorder.hasPermission();
    } catch (e) {
      lastError = 'Gagal meminta izin mikrofon: $e';
      return false;
    }
  }

  /// Mulai merekam. Melempar [AudioRecordException] bila gagal.
  Future<void> start() async {
    lastError = null;

    const config = RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: 128000,
      sampleRate: 44100,
      numChannels: 1,
    );

    try {
      if (kIsWeb) {
        await _recorder.start(config, path: 'recording.m4a');
        return;
      }

      // Pastikan direktori ada — di sebagian perangkat, folder temp belum
      // dibuat sehingga plugin gagal membuka file output.
      final dir = await getTemporaryDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final path =
          '${dir.path}${Platform.pathSeparator}lore_rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(config, path: path);
    } catch (e, st) {
      lastError = 'Gagal mulai merekam: $e';
      debugPrint('[SimpleAudioRecorder] start gagal: $e\n$st');
      throw AudioRecordException(lastError!);
    }
  }

  /// Berhenti & kembalikan file siap upload (null bila tidak ada rekaman).
  Future<XFile?> stop() async {
    try {
      final path = await _recorder.stop();
      if (path == null) {
        lastError = 'Tidak ada data rekaman yang dihasilkan.';
        return null;
      }

      if (kIsWeb) {
        // Web: path berupa blob URL — ambil bytenya.
        final res = await http.get(Uri.parse(path));
        if (res.bodyBytes.isEmpty) {
          lastError = 'Rekaman kosong.';
          return null;
        }
        return XFile.fromData(
          res.bodyBytes,
          name: 'recording_${DateTime.now().millisecondsSinceEpoch}.m4a',
          mimeType: 'audio/mp4',
        );
      }

      final file = File(path);
      if (!await file.exists() || await file.length() == 0) {
        lastError = 'File rekaman tidak ditemukan atau kosong.';
        return null;
      }
      return XFile(path, name: file.uri.pathSegments.last, mimeType: 'audio/mp4');
    } catch (e, st) {
      lastError = 'Gagal menghentikan rekaman: $e';
      debugPrint('[SimpleAudioRecorder] stop gagal: $e\n$st');
      throw AudioRecordException(lastError!);
    }
  }

  /// Batalkan & hapus rekaman yang sedang berjalan.
  Future<void> cancel() async {
    try {
      await _recorder.cancel();
    } catch (_) {
      // Diabaikan: tujuan cancel memang membersihkan state.
    }
  }

  /// Lepaskan sumber daya perekam (wajib di-await).
  Future<void> dispose() async {
    await _stateSub?.cancel();
    _stateSub = null;
    try {
      await _recorder.dispose();
    } catch (_) {
      // Diabaikan saat pembongkaran.
    }
  }
}

/// Kesalahan rekaman dengan pesan yang ramah untuk ditampilkan.
class AudioRecordException implements Exception {
  AudioRecordException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Bungkus XFile jadi MultipartFile Dio untuk upload multipart.
///
/// Content type harus eksplisit: `MultipartFile.fromBytes` tanpa contentType
/// mengirim `application/octet-stream`, yang ditolak fileFilter backend.
Future<MultipartFile> toMultipartFile(XFile file) async {
  final bytes = await file.readAsBytes();
  final name = file.name.isNotEmpty ? file.name : _fallbackName(file.path);
  return MultipartFile.fromBytes(
    bytes,
    filename: name,
    contentType: DioMediaType.parse(file.mimeType ?? _mimeFromName(name)),
  );
}

/// Tebak content type dari ekstensi (dipakai bila XFile tidak melaporkannya).
String _mimeFromName(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.mp3')) return 'audio/mpeg';
  if (lower.endsWith('.wav')) return 'audio/wav';
  if (lower.endsWith('.ogg')) return 'audio/ogg';
  if (lower.endsWith('.webm')) return 'audio/webm';
  return 'audio/mp4'; // AAC/.m4a — encoder bawaan `record`.
}

String _fallbackName(String path) {
  final parts = path.split(RegExp(r'[\\/]'));
  return parts.isNotEmpty ? parts.last : 'upload.m4a';
}
