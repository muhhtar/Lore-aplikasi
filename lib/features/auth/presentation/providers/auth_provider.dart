import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/remote_auth_repository.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

export '../../../../core/network/api_client.dart' show sharedPreferencesProvider;
export '../../domain/entities/auth_user.dart';
export '../../domain/repositories/auth_repository.dart' show AuthException;

/// Repository autentikasi via backend Express (email & sandi + JWT).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repo = RemoteAuthRepository(
    ref.watch(apiDioProvider),
    ref.watch(sharedPreferencesProvider),
  );
  // Pulihkan sesi login sebelumnya (fire & forget — emit via stream).
  unawaited(repo.restoreSession());
  return repo;
});

/// Status login realtime: [AuthUser] saat login, null saat logout.
final authStateProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// User yang sedang login (snapshot dari stream auth).
final currentUserProvider = Provider<AuthUser?>(
  (ref) => ref.watch(authStateProvider).valueOrNull,
);
