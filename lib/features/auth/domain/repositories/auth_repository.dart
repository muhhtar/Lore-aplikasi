import '../entities/auth_user.dart';

/// Exception autentikasi dengan pesan siap tampilkan ke pengguna.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Kontrak autentikasi.
///
/// Implementasi saat ini: [LocalAuthRepository] (SharedPreferences).
/// Nanti bisa diganti FirebaseAuth tanpa mengubah UI.
abstract interface class AuthRepository {
  /// Stream status login — emit [AuthUser] saat login, null saat logout.
  Stream<AuthUser?> authStateChanges();

  /// User yang sedang login saat ini (snapshot cepat).
  AuthUser? get currentUser;

  /// Login dengan email & kata sandi.
  Future<AuthUser> signIn({required String email, required String password});

  /// Daftar akun baru dengan email & kata sandi.
  Future<AuthUser> signUp({
    required String email,
    required String password,
    String? displayName,
  });

  /// Keluar dari sesi saat ini.
  Future<void> signOut();

  /// Perbarui nama tampilan. Mengembalikan user terbaru.
  Future<AuthUser> updateDisplayName(String displayName);

  /// Ganti kata sandi (wajib menyertakan sandi lama).
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Unggah/ganti foto profil. Mengembalikan user terbaru.
  Future<AuthUser> updateAvatar(Object imageFile);

  /// Hapus akun beserta seluruh data (tidak bisa dibatalkan).
  Future<void> deleteAccount();
}
