import '../models/time_capsule.dart';

/// Kontrak data kapsul waktu — backend Express `/api/capsules`.
abstract interface class TimeCapsuleRepository {
  Future<List<TimeCapsule>> listCapsules();

  Future<TimeCapsule?> getCapsule(String id);

  Future<TimeCapsule> createTimeCapsule(TimeCapsule capsule);

  Future<TimeCapsule> updateTimeCapsule(TimeCapsule capsule);

  Future<void> deleteTimeCapsule(String id);
}
