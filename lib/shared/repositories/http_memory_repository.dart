import 'package:cross_file/cross_file.dart';
import 'package:dio/dio.dart';

import '../../core/utils/audio_recorder.dart' show toMultipartFile;
import '../models/memory.dart';
import 'memory_repository.dart';

/// Implementasi HTTP untuk [MemoryRepository] via backend Express.
class HttpMemoryRepository implements MemoryRepository {
  HttpMemoryRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Memory>> listMemories({String? albumId, MemoryMood? mood}) async {
    final query = <String, dynamic>{};
    if (albumId != null) query['albumId'] = albumId;
    if (mood != null) query['mood'] = mood.name;
    final res = await _dio.get('/api/memories', queryParameters: query);
    return (res.data['memories'] as List)
        .map((e) => Memory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Memory?> getMemory(String id) async {
    final res = await _dio.get('/api/memories/$id');
    return Memory.fromJson(res.data['memory'] as Map<String, dynamic>);
  }

  @override
  Future<Memory> createMemory(
    Memory memory, {
    Object? imageFile,
    Object? audioFile,
  }) async {
    final map = {..._fields(memory)};
    if (imageFile != null) map['image'] = await _asUpload(imageFile);
    if (audioFile != null) map['audio'] = await _asUpload(audioFile);
    final form = FormData.fromMap(map);
    final res = await _dio.post('/api/memories', data: form);
    return Memory.fromJson(res.data['memory'] as Map<String, dynamic>);
  }

  @override
  Future<Memory> updateMemory(Memory memory, {Object? imageFile}) async {
    final data = imageFile != null
        ? FormData.fromMap({
            ..._fields(memory),
            'image': await _asUpload(imageFile),
          })
        : _fields(memory);
    final res = await _dio.put('/api/memories/${memory.id}', data: data);
    return Memory.fromJson(res.data['memory'] as Map<String, dynamic>);
  }

  /// Ubah file apa pun (XFile dari picker/recorder) menjadi MultipartFile
  /// dengan contentType yang benar, sehingga backend tidak menolaknya.
  Future<MultipartFile> _asUpload(Object file) async {
    if (file is MultipartFile) return file;
    if (file is XFile) return toMultipartFile(file);
    throw ArgumentError('Tipe file tidak didukung: ${file.runtimeType}');
  }

  @override
  Future<void> deleteMemory(String id) async {
    await _dio.delete('/api/memories/$id');
  }

  /// Field form multipart / JSON body mengikuti kontrak backend.
  Map<String, dynamic> _fields(Memory m) => {
        'title': m.title,
        'content': m.content,
        'date': m.date.toIso8601String().substring(0, 10),
        'isApproximate': m.isApproximate.toString(),
        'mood': m.mood.name,
        'imageSource': m.imageSource.wire,
        'place': m.place ?? '',
        'isDraft': m.isDraft.toString(),
        if (m.audioUrl != null) 'audioUrl': m.audioUrl!,
        if (m.audioDurationSec != null)
          'audioDurationSec': m.audioDurationSec.toString(),
        // Kirim penuh bila ada — backend menulis ulang pivot.
        'personIds': m.personIds,
        'albumIds': m.albumIds,
      };
}
