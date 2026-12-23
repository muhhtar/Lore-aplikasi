import 'package:dio/dio.dart';

import '../models/album.dart';
import 'album_repository.dart';

/// Implementasi HTTP untuk [AlbumRepository] via backend Express.
class HttpAlbumRepository implements AlbumRepository {
  HttpAlbumRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Album>> listAlbums() async {
    final res = await _dio.get('/api/albums');
    return (res.data['albums'] as List)
        .map((e) => Album.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Album?> getAlbum(String id) async {
    final res = await _dio.get('/api/albums/$id');
    return Album.fromJson(res.data['album'] as Map<String, dynamic>);
  }

  @override
  Future<Album> createAlbum(Album album) async {
    final res = await _dio.post('/api/albums', data: {'name': album.name});
    return Album.fromJson(res.data['album'] as Map<String, dynamic>);
  }

  @override
  Future<Album> updateAlbum(Album album) async {
    final res = await _dio.put(
      '/api/albums/${album.id}',
      data: {'name': album.name, 'coverUrl': album.coverUrl},
    );
    return Album.fromJson(res.data['album'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteAlbum(String id) async {
    await _dio.delete('/api/albums/$id');
  }
}
