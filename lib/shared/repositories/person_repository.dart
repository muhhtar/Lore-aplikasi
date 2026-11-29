import '../models/person.dart';

/// Kontrak data orang — backend Express `/api/people`.
abstract interface class PersonRepository {
  Future<List<Person>> listPeople();

  Future<Person?> getPerson(String id);

  Future<Person> createPerson(Person person);

  Future<Person> updatePerson(Person person);

  Future<void> deletePerson(String id);
}
