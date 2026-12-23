import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../models/album.dart';
import '../models/memory.dart';
import '../models/person.dart';
import '../models/social.dart';
import '../models/time_capsule.dart';
import '../models/user_settings.dart';
import '../network/studio_service.dart';
import '../repositories/album_repository.dart';
import '../repositories/social_repository.dart';
import '../repositories/http_album_repository.dart';
import '../repositories/http_memory_repository.dart';
import '../repositories/http_person_repository.dart';
import '../repositories/http_time_capsule_repository.dart';
import '../repositories/http_user_settings_repository.dart';
import '../repositories/memory_repository.dart';
import '../repositories/person_repository.dart';
import '../repositories/time_capsule_repository.dart';
import '../repositories/user_settings_repository.dart';

// ── Repository ──────────────────────────────────────────────

final memoryRepositoryProvider = Provider<MemoryRepository>(
  (ref) => HttpMemoryRepository(ref.watch(apiDioProvider)),
);

final albumRepositoryProvider = Provider<AlbumRepository>(
  (ref) => HttpAlbumRepository(ref.watch(apiDioProvider)),
);

final personRepositoryProvider = Provider<PersonRepository>(
  (ref) => HttpPersonRepository(ref.watch(apiDioProvider)),
);

final timeCapsuleRepositoryProvider = Provider<TimeCapsuleRepository>(
  (ref) => HttpTimeCapsuleRepository(ref.watch(apiDioProvider)),
);

final userSettingsRepositoryProvider = Provider<UserSettingsRepository>(
  (ref) => HttpUserSettingsRepository(ref.watch(apiDioProvider)),
);

final studioServiceProvider = Provider<StudioService>(
  (ref) => StudioService(ref.watch(apiDioProvider)),
);

final socialRepositoryProvider = Provider<SocialRepository>(
  (ref) => HttpSocialRepository(ref.watch(apiDioProvider)),
);

// ── Data per fitur (auto-refresh via invalidasi) ────────────

/// Kenangan milik user; filter opsional per album/mood.
final memoriesProvider = FutureProvider.autoDispose
    .family<List<Memory>, ({String? albumId, MemoryMood? mood})>((ref, filter) {
  return ref
      .watch(memoryRepositoryProvider)
      .listMemories(albumId: filter.albumId, mood: filter.mood);
});

/// Kenangan tanpa filter — untuk Beranda.
final allMemoriesProvider = FutureProvider.autoDispose<List<Memory>>(
  (ref) => ref.watch(memoryRepositoryProvider).listMemories(),
);

final albumsProvider = FutureProvider.autoDispose<List<Album>>(
  (ref) => ref.watch(albumRepositoryProvider).listAlbums(),
);

final peopleProvider = FutureProvider.autoDispose<List<Person>>(
  (ref) => ref.watch(personRepositoryProvider).listPeople(),
);

final capsulesProvider = FutureProvider.autoDispose<List<TimeCapsule>>(
  (ref) => ref.watch(timeCapsuleRepositoryProvider).listCapsules(),
);

final userSettingsProvider = FutureProvider.autoDispose<UserSettings>(
  (ref) => ref.watch(userSettingsRepositoryProvider).getSettings(),
);

/// Detail satu kenangan berdasar id.
final memoryDetailProvider = FutureProvider.autoDispose
    .family<Memory?, String>((ref, id) {
  return ref.watch(memoryRepositoryProvider).getMemory(id);
});

// ── Sosial: teman & cerita ──────────────────────────────────

/// Daftar teman yang sudah berteman.
final friendsProvider = FutureProvider.autoDispose<List<FriendUser>>(
  (ref) => ref.watch(socialRepositoryProvider).listFriends(),
);

/// Permintaan pertemanan masuk & keluar.
final friendRequestsProvider = FutureProvider.autoDispose<
    ({List<FriendRequest> incoming, List<FriendRequest> outgoing})>(
  (ref) => ref.watch(socialRepositoryProvider).listRequests(),
);

/// Umpan cerita dari diri sendiri + teman.
final socialFeedProvider = FutureProvider.autoDispose<List<SharedStory>>(
  (ref) => ref.watch(socialRepositoryProvider).feed(),
);

/// Segarkan semua data sosial setelah ada perubahan (teman/cerita).
///
/// [invalidate] cukup `ref.invalidate` — cocok untuk `Ref` maupun `WidgetRef`.
void refreshSocial(void Function(ProviderOrFamily) invalidate) {
  invalidate(friendsProvider);
  invalidate(friendRequestsProvider);
  invalidate(socialFeedProvider);
}
