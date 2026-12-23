import 'package:dio/dio.dart';

import '../models/time_capsule.dart';
import 'time_capsule_repository.dart';

/// Implementasi HTTP untuk [TimeCapsuleRepository] via backend Express.
class HttpTimeCapsuleRepository implements TimeCapsuleRepository {
  HttpTimeCapsuleRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<TimeCapsule>> listCapsules() async {
    final res = await _dio.get('/api/capsules');
    return (res.data['capsules'] as List)
        .map((e) => TimeCapsule.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<TimeCapsule?> getCapsule(String id) async {
    final res = await _dio.get('/api/capsules/$id');
    return TimeCapsule.fromJson(res.data['capsule'] as Map<String, dynamic>);
  }

  @override
  Future<TimeCapsule> createTimeCapsule(TimeCapsule capsule) async {
    final res = await _dio.post('/api/capsules', data: _body(capsule));
    return TimeCapsule.fromJson(res.data['capsule'] as Map<String, dynamic>);
  }

  @override
  Future<TimeCapsule> updateTimeCapsule(TimeCapsule capsule) async {
    final res = await _dio.put('/api/capsules/${capsule.id}', data: _body(capsule));
    return TimeCapsule.fromJson(res.data['capsule'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteTimeCapsule(String id) async {
    await _dio.delete('/api/capsules/$id');
  }

  Map<String, dynamic> _body(TimeCapsule c) => {
        'title': c.title,
        'openDate': c.openDate.toIso8601String(),
        'isLocked': c.isLocked,
        'letterText': c.letterText,
        'memoryIds': c.memoryIds,
      };
}
