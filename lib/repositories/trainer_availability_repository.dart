// P-8.2 – `trainer_availability` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/slot_utils.dart';
import '../models/trainer_availability.dart';
import '../services/firebase_providers.dart';

final trainerAvailabilityRepositoryProvider =
    Provider<TrainerAvailabilityRepository>(
      (ref) => TrainerAvailabilityRepository(ref.watch(firestoreProvider)),
    );

class TrainerAvailabilityRepository {
  TrainerAvailabilityRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _availability =>
      _firestore.collection(Collections.trainerAvailability);

  static List<TrainerAvailability> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs)
      TrainerAvailability.fromMap(doc.id, doc.data()),
  ]..sort(_compare);

  /// Haftanın gününe, sonra başlangıç saatine göre.
  static int _compare(TrainerAvailability a, TrainerAvailability b) {
    final byDay = a.weekday.compareTo(b.weekday);
    return byDay != 0 ? byDay : a.startTime.compareTo(b.startTime);
  }

  Query<Map<String, dynamic>> _query(String gymId, String trainerId) {
    // Sorgu salonla da sınırlanır; Security Rules başka salonun aralıklarını
    // okutmaz.
    return _availability
        .where('gymId', isEqualTo: gymId)
        .where('trainerId', isEqualTo: trainerId);
  }

  /// Antrenörün müsaitlik aralıklarını canlı dinler: haftanın gününe ve
  /// başlangıç saatine göre sıralı.
  Stream<List<TrainerAvailability>> watchAvailability({
    required String gymId,
    required String trainerId,
  }) {
    return _query(gymId, trainerId)
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Aralığı ekler ([TrainerAvailability.id] boşsa) ya da günceller.
  /// Kaydetmeden önce aralık doğrulanır: bitiş başlangıçtan sonra olmalı,
  /// aralık en az bir ders süresi kadar uzun olmalı ve aynı gündeki başka bir
  /// aralıkla çakışmamalıdır.
  // BR-APT-01
  Future<void> save({
    required TrainerAvailability availability,
    required int sessionMinutes,
  }) async {
    try {
      final others = _fromSnapshot(
        await _query(availability.gymId, availability.trainerId).get(),
      );
      final error = AppointmentValidators.availability(
        candidate: availability,
        others: others,
        sessionMinutes: sessionMinutes,
      );
      if (error != null) throw ValidationFailure(error);
      if (availability.id.isEmpty) {
        await _availability.add({
          ...availability.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _availability.doc(availability.id).update({
          'weekday': availability.weekday,
          'startTime': availability.startTime,
          'endTime': availability.endTime,
          'isActive': availability.isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Aralığı siler. Alınmış randevular etkilenmez; yalnızca yeni boş saatler
  /// üretilmez.
  Future<void> delete(String availabilityId) async {
    try {
      await _availability.doc(availabilityId).delete();
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
