import 'package:equatable/equatable.dart';

/// Ringkasan pengguna lain (teman, pengirim permintaan, penulis cerita).
class FriendUser extends Equatable {
  const FriendUser({
    required this.id,
    required this.email,
    this.displayName,
    this.avatarUrl,
  });

  final String id;
  final String email;
  final String? displayName;
  final String? avatarUrl;

  /// Nama tampilan, jatuh ke email bila kosong.
  String get label => (displayName?.trim().isNotEmpty ?? false)
      ? displayName!.trim()
      : email;

  /// Inisial untuk avatar tanpa foto.
  String get initials {
    final source = label.trim();
    if (source.isEmpty) return '?';
    final parts = source.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return source[0].toUpperCase();
  }

  factory FriendUser.fromJson(Map<String, dynamic> json) {
    return FriendUser(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, email, displayName, avatarUrl];
}

/// Permintaan pertemanan (masuk atau keluar).
class FriendRequest extends Equatable {
  const FriendRequest({
    required this.requestId,
    required this.user,
    required this.createdAt,
  });

  final String requestId;
  final FriendUser user;
  final DateTime createdAt;

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      requestId: json['requestId'] as String? ?? '',
      user: FriendUser.fromJson(json['user'] as Map<String, dynamic>),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [requestId, user, createdAt];
}

/// Komentar pada sebuah cerita.
class StoryComment extends Equatable {
  const StoryComment({
    required this.id,
    required this.body,
    required this.author,
    required this.createdAt,
  });

  final String id;
  final String body;
  final FriendUser author;
  final DateTime createdAt;

  factory StoryComment.fromJson(Map<String, dynamic> json) {
    return StoryComment(
      id: json['id'] as String? ?? '',
      body: json['body'] as String? ?? '',
      author: FriendUser.fromJson(json['author'] as Map<String, dynamic>),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, body, author, createdAt];
}

/// Cerita yang dibagikan ke teman.
class SharedStory extends Equatable {
  const SharedStory({
    required this.id,
    required this.body,
    required this.author,
    required this.createdAt,
    this.imageUrl,
    this.likeCount = 0,
    this.likedByMe = false,
    this.comments = const [],
  });

  final String id;
  final String body;
  final String? imageUrl;
  final FriendUser author;
  final DateTime createdAt;
  final int likeCount;
  final bool likedByMe;
  final List<StoryComment> comments;

  factory SharedStory.fromJson(Map<String, dynamic> json) {
    return SharedStory(
      id: json['id'] as String? ?? '',
      body: json['body'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      author: FriendUser.fromJson(json['author'] as Map<String, dynamic>),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
      likedByMe: json['likedByMe'] as bool? ?? false,
      comments: (json['comments'] as List? ?? const [])
          .map((e) => StoryComment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  SharedStory copyWith({
    int? likeCount,
    bool? likedByMe,
    List<StoryComment>? comments,
  }) {
    return SharedStory(
      id: id,
      body: body,
      imageUrl: imageUrl,
      author: author,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      likedByMe: likedByMe ?? this.likedByMe,
      comments: comments ?? this.comments,
    );
  }

  @override
  List<Object?> get props =>
      [id, body, imageUrl, author, createdAt, likeCount, likedByMe, comments];
}
