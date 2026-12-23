import 'package:dio/dio.dart';

/// Hasil generate ilustrasi dari Lore Studio.
class IllustrationResult {
  const IllustrationResult({
    required this.illustrationUrl,
    required this.remaining,
  });

  final String illustrationUrl;

  /// Sisa kuota harian ilustrasi AI.
  final int remaining;
}

/// Akses fitur Lore Studio — backend Express `/api/studio`.
class StudioService {
  StudioService(this._dio);

  final Dio _dio;

  /// Generate ilustrasi AI dari deskripsi (mock — server membuat PNG).
  Future<IllustrationResult> generateIllustration(String description) async {
    final res = await _dio.post(
      '/api/studio/illustration',
      data: {'description': description},
    );
    return IllustrationResult(
      illustrationUrl: res.data['illustrationUrl'] as String,
      remaining: (res.data['remaining'] as num?)?.toInt() ?? 0,
    );
  }
}
