import '../models/user_settings.dart';

/// Kontrak data pengaturan — backend Express `/api/settings`.
abstract interface class UserSettingsRepository {
  Future<UserSettings> getSettings();

  Future<UserSettings> saveSettings(UserSettings settings);
}
