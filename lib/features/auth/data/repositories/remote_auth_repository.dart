import 'dart:async';

import 'package:cross_file/cross_file.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/utils/audio_recorder.dart' show toMultipartFile;
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Autentikasi via backend Express (email & kata sandi + JWT).
///
/// Token disimpan di SharedPreferences → sesi bertahan setelah app ditutup,
/// dan Dio otomatis mengirimkannya (lihat api_client.dart).
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._dio, this._prefs);

  final Dio _dio;
  final SharedPreferences _prefs;
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final res = await _dio.post(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    );
    return _onSuccess(res.data);
  }

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final body = <String, dynamic>{'email': email, 'password': password};
    if (displayName != null) body['displayName'] = displayName;
    final res = await _dio.post('/api/auth/register', data: body);
    return _onSuccess(res.data);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    await _prefs.remove(authTokenKey);
    _controller.add(null);
  }

  @override
  Future<AuthUser> updateDisplayName(String displayName) async {
    try {
      final res = await _dio.put(
        '/api/auth/profile',
        data: {'displayName': displayName},
      );
      return _applyUser(res.data);
    } on DioException catch (e) {
      throw AuthException(_messageFrom(e, 'Gagal menyimpan nama'));
    }
  }

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.put('/api/auth/password', data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
    } on DioException catch (e) {
      throw AuthException(_messageFrom(e, 'Gagal mengganti kata sandi'));
    }
  }

  @override
  Future<AuthUser> updateAvatar(Object imageFile) async {
    final upload = imageFile is MultipartFile
        ? imageFile
        : await toMultipartFile(imageFile as XFile);
    final form = FormData.fromMap({'avatar': upload});
    try {
      final res = await _dio.post('/api/auth/avatar', data: form);
      return _applyUser(res.data);
    } on DioException catch (e) {
      throw AuthException(_messageFrom(e, 'Gagal mengunggah foto profil'));
    }
  }

  @override
  Future<void> deleteAccount() async {
    await _dio.delete('/api/auth/account');
    await signOut();
  }

  /// Pulihkan sesi: validasi token tersimpan ke GET /api/auth/me.
  /// Dipanggil sekali saat app start oleh provider.
  Future<void> restoreSession() async {
    final token = _prefs.getString(authTokenKey);
    if (token == null || token.isEmpty) return;

    try {
      final res = await _dio.get('/api/auth/me');
      final u = res.data['user'] as Map<String, dynamic>;
      _currentUser = AuthUser.fromJson(u);
      _controller.add(_currentUser);
    } on DioException catch (e) {
      // 401 → token kedaluwarsa (sudah dihapus oleh interceptor).
      // Error jaringan lain: biarkan sesi "belum tahu" — user bisa retry.
      if (e.response?.statusCode == 401) {
        _currentUser = null;
        _controller.add(null);
      }
    }
  }

  AuthUser _onSuccess(Map<String, dynamic> data) {
    final token = data['token'] as String?;
    if (token != null) _prefs.setString(authTokenKey, token);
    return _applyUser(data);
  }

  /// Simpan user terbaru dari response & beri tahu pendengar.
  AuthUser _applyUser(Map<String, dynamic> data) {
    final u = data['user'] as Map<String, dynamic>;
    final user = AuthUser.fromJson(u);
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  /// Ambil pesan error dari backend bila ada.
  String _messageFrom(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['error'] is String) return data['error'] as String;
    return fallback;
  }
}
