import 'package:equatable/equatable.dart';

/// Representasi user yang sedang login.
class AuthUser extends Equatable {
  const AuthUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.avatarUrl,
  });

  final String uid;
  final String email;
  final String? displayName;
  final String? avatarUrl;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      uid: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }

  AuthUser copyWith({String? displayName, String? avatarUrl}) => AuthUser(
        uid: uid,
        email: email,
        displayName: displayName ?? this.displayName,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );

  @override
  List<Object?> get props => [uid, email, displayName, avatarUrl];
}
