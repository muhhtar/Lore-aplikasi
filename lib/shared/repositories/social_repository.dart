import 'package:dio/dio.dart';

import '../../features/auth/domain/repositories/auth_repository.dart'
    show AuthException;
import '../models/social.dart';

/// Kontrak fitur sosial (teman + cerita).
abstract interface class SocialRepository {
  /// Daftar teman yang sudah berteman.
  Future<List<FriendUser>> listFriends();

  /// Permintaan masuk & keluar yang masih menunggu.
  Future<({List<FriendRequest> incoming, List<FriendRequest> outgoing})>
      listRequests();

  /// Kirim permintaan berteman lewat email.
  Future<void> sendRequest(String email);

  /// Terima atau tolak permintaan.
  Future<void> respond(String requestId, {required bool accept});

  /// Hapus teman / batalkan permintaan.
  Future<void> removeFriend(String userId);

  /// Cari pengguna lain (untuk menambah teman).
  Future<List<FriendUser>> searchUsers(String query);

  /// Umpan cerita dari diri sendiri + teman.
  Future<List<SharedStory>> feed();

  /// Bagikan cerita baru (teks + foto opsional).
  Future<SharedStory> createStory(String body, {Object? imageFile});

  /// Hapus cerita milik sendiri.
  Future<void> deleteStory(String id);

  /// Toggle suka, mengembalikan cerita terbaru.
  Future<SharedStory> toggleLike(SharedStory story);

  /// Tambah komentar, mengembalikan cerita terbaru.
  Future<SharedStory> addComment(SharedStory story, String body);
}

/// Implementasi HTTP via backend Express.
class HttpSocialRepository implements SocialRepository {
  HttpSocialRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<FriendUser>> listFriends() async {
    final res = await _dio.get('/api/friends');
    return (res.data['friends'] as List)
        .map((e) => FriendUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<({List<FriendRequest> incoming, List<FriendRequest> outgoing})>
      listRequests() async {
    final res = await _dio.get('/api/friends/requests');
    List<FriendRequest> parse(String key) =>
        (res.data[key] as List? ?? const [])
            .map((e) => FriendRequest.fromJson(e as Map<String, dynamic>))
            .toList();
    return (incoming: parse('incoming'), outgoing: parse('outgoing'));
  }

  @override
  Future<void> sendRequest(String email) async {
    await _guard(() => _dio.post('/api/friends/request', data: {'email': email}),
        'Gagal mengirim permintaan');
  }

  @override
  Future<void> respond(String requestId, {required bool accept}) async {
    await _guard(
      () => _dio.post('/api/friends/respond',
          data: {'requestId': requestId, 'accept': accept}),
      'Gagal menjawab permintaan',
    );
  }

  @override
  Future<void> removeFriend(String userId) async {
    await _guard(() => _dio.delete('/api/friends/$userId'),
        'Gagal menghapus teman');
  }

  @override
  Future<List<FriendUser>> searchUsers(String query) async {
    final res = await _dio.get('/api/auth/search', queryParameters: {'q': query});
    return (res.data['users'] as List)
        .map((e) => FriendUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<SharedStory>> feed() async {
    final res = await _dio.get('/api/social/feed');
    return (res.data['stories'] as List)
        .map((e) => SharedStory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<SharedStory> createStory(String body, {Object? imageFile}) async {
    final map = <String, dynamic>{'body': body};
    if (imageFile != null) map['image'] = imageFile;
    final res = await _guard(
      () => _dio.post('/api/social/stories', data: FormData.fromMap(map)),
      'Gagal membagikan cerita',
    );
    return SharedStory.fromJson(res!.data['story'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteStory(String id) async {
    await _guard(() => _dio.delete('/api/social/stories/$id'),
        'Gagal menghapus cerita');
  }

  @override
  Future<SharedStory> toggleLike(SharedStory story) async {
    final res = await _guard(
      () => _dio.post('/api/social/stories/${story.id}/like'),
      'Gagal menyukai cerita',
    );
    final data = res!.data as Map<String, dynamic>;
    return story.copyWith(
      likedByMe: data['liked'] as bool? ?? !story.likedByMe,
      likeCount: (data['likeCount'] as num?)?.toInt() ?? story.likeCount,
    );
  }

  @override
  Future<SharedStory> addComment(SharedStory story, String body) async {
    final res = await _guard(
      () => _dio.post('/api/social/stories/${story.id}/comments',
          data: {'body': body}),
      'Gagal menambah komentar',
    );
    final comment = StoryComment.fromJson(
      res!.data['comment'] as Map<String, dynamic>,
    );
    return story.copyWith(comments: [...story.comments, comment]);
  }

  /// Jalankan request & ubah DioException menjadi [AuthException] berpesan jelas.
  Future<Response<dynamic>?> _guard(
    Future<Response<dynamic>> Function() run,
    String fallback,
  ) async {
    try {
      return await run();
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = (data is Map && data['error'] is String)
          ? data['error'] as String
          : fallback;
      throw AuthException(message);
    }
  }
}
