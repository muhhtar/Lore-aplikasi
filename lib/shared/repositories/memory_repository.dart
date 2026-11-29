import '../models/memory.dart';

/// Kontrak data kenangan — backend Express `GET/POST/PUT/DELETE /api/memories`.
abstract interface class MemoryRepository {
  /// Daftar kenangan; filter opsional per album/mood.
  Future<List<Memory>> listMemories({String? albumId, MemoryMood? mood});

  Future<Memory?> getMemory(String id);

  /// Tambah kenangan (opsional upload foto & rekaman).
  Future<Memory> createMemory(
    Memory memory, {
    Object? imageFile,
    Object? audioFile,
  });

  Future<Memory> updateMemory(
    Memory memory, {
    Object? imageFile,
  });

  Future<void> deleteMemory(String id);
}
