import 'package:dio/dio.dart';

import '../models/person.dart';
import 'person_repository.dart';

/// Implementasi HTTP untuk [PersonRepository] via backend Express.
class HttpPersonRepository implements PersonRepository {
  HttpPersonRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Person>> listPeople() async {
    final res = await _dio.get('/api/people');
    return (res.data['people'] as List)
        .map((e) => Person.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Person?> getPerson(String id) async {
    final res = await _dio.get('/api/people/$id');
    return Person.fromJson(res.data['person'] as Map<String, dynamic>);
  }

  @override
  Future<Person> createPerson(Person person) async {
    final res = await _dio.post('/api/people', data: {'name': person.name});
    return Person.fromJson(res.data['person'] as Map<String, dynamic>);
  }

  @override
  Future<Person> updatePerson(Person person) async {
    final res = await _dio.put(
      '/api/people/${person.id}',
      data: {'name': person.name, 'avatarUrl': person.avatarUrl},
    );
    return Person.fromJson(res.data['person'] as Map<String, dynamic>);
  }

  @override
  Future<void> deletePerson(String id) async {
    await _dio.delete('/api/people/$id');
  }
}
