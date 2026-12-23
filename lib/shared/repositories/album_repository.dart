import '../models/album.dart';

/// Kontrak data album — backend Express `/api/albums`.
abstract interface class AlbumRepository {
  Future<List<Album>> listAlbums();

  Future<Album?> getAlbum(String id);

  Future<Album> createAlbum(Album album);

  Future<Album> updateAlbum(Album album);

  Future<void> deleteAlbum(String id);
}
