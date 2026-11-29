import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Base URL backend Express — otomatis menyesuaikan platform.
///
/// - Chrome/Edge debug: `http://localhost:3000`
/// - Android (emulator & fisik): `http://<IP-PC>:3000` — HP harus 1 Wi-Fi dengan PC.
///
/// Ganti [deviceApiBaseUrl] bila IP komputer berubah (cek: `ipconfig`).
/// - WiFi PC `http://<IP-PC>:3000` — HP harus 1 Wi-Fi dengan PC.
/// - Fallback USB: `adb reverse tcp:3000 tcp:3000` memetakan port 3000 PC ke
///   `127.0.0.1:3000` di HP, jadi URL ini bekerja meski IP PC berubah.
const String wifiApiBaseUrl = 'http://172.20.10.7:3000';
const String usbApiBaseUrl = 'http://127.0.0.1:3000';

/// Daftar base URL kandidat (WiFi lalu fallback USB).
const List<String> apiBaseUrls = <String>[wifiApiBaseUrl, usbApiBaseUrl];

/// Base URL aktif untuk platform berjalan.
final String apiBaseUrl = kIsWeb ? 'http://localhost:3000' : apiBaseUrls.first;

/// Key penyimpanan JWT di SharedPreferences.
const String authTokenKey = 'auth_token';

/// URL aktif yang sedang dipakai request (Web: localhost; Android: WiFi/USB).
String _activeBaseUrl = kIsWeb ? 'http://localhost:3000' : wifiApiBaseUrl;

/// Base URL aktif saat ini (berguna untuk membangun URL absolut).
String get activeApiBaseUrl => _activeBaseUrl;

/// Kandidat URL berikutnya (WiFi → USB) untuk fallback.
String? _nextBaseUrl(String current) {
  final index = apiBaseUrls.indexOf(current);
  if (index < 0 || index + 1 >= apiBaseUrls.length) return null;
  return apiBaseUrls[index + 1];
}

/// True bila error disebabkan koneksi (bukan respons server).
bool _isConnectionError(DioException error) {
  return error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.message?.contains('Connection refused') == true;
}

/// Instance SharedPreferences — di-override di `main()` setelah di-await.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override di main()'),
);

/// Ubah URL relatif backend ('/uploads/x.jpg') menjadi URL absolut.
///
/// Backend mengirim path relatif; browser/Flutter butuh URL lengkap.
String resolveFileUrl(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http')) return url;
  return '$_activeBaseUrl$url';
}

/// Dio client dengan JWT otomatis dari SharedPreferences.
///
/// - Request `Authorization: Bearer <token>` ditambahkan bila token ada.
/// - Error 401 → token dihapus (sesi kedaluwarsa).
/// - Koneksi gagal → otomatis coba URL berikutnya (WiFi → USB), sekali.
Dio createApiDio(SharedPreferences prefs) {
  final dio = Dio(
    BaseOptions(
      baseUrl: _activeBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = prefs.getString(authTokenKey);
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final status = error.response?.statusCode;
        if (status == 401) {
          prefs.remove(authTokenKey);
        }
        final retried = error.requestOptions.extra['__fallbackRetried'];
        final next = _nextBaseUrl(_activeBaseUrl);
        if (retried != true && _isConnectionError(error) && next != null) {
          _activeBaseUrl = next;
          dio.options.baseUrl = next;
          final options = error.requestOptions
            ..baseUrl = next
            ..extra['__fallbackRetried'] = true;
          try {
            final response = await dio.fetch<dynamic>(options);
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                data: response.data,
                statusCode: response.statusCode,
                headers: response.headers,
              ),
            );
          } on DioException catch (retriedError) {
            handler.next(retriedError);
          } on Object catch (retriedError) {
            handler.next(
              DioException(requestOptions: options, error: retriedError),
            );
          }
          return;
        }
        handler.next(error);
      },
    ),
  );

  return dio;
}

/// Provider Dio — dibuat dari SharedPreferences yang sudah di-override di main().
final apiDioProvider = Provider<Dio>(
  (ref) => createApiDio(ref.watch(sharedPreferencesProvider)),
);
