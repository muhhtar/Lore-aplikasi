import 'package:dio/dio.dart';

import '../models/user_settings.dart';
import 'user_settings_repository.dart';

/// Implementasi HTTP untuk [UserSettingsRepository] via backend Express.
class HttpUserSettingsRepository implements UserSettingsRepository {
  HttpUserSettingsRepository(this._dio);

  final Dio _dio;

  @override
  Future<UserSettings> getSettings() async {
    final res = await _dio.get('/api/settings');
    return UserSettings.fromJson(res.data['settings'] as Map<String, dynamic>);
  }

  @override
  Future<UserSettings> saveSettings(UserSettings settings) async {
    final res = await _dio.put('/api/settings', data: settings.toJson());
    return UserSettings.fromJson(res.data['settings'] as Map<String, dynamic>);
  }
}
