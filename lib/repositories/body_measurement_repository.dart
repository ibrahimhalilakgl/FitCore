// P-11.1 – `body_measurements` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/measurement_utils.dart';
import '../models/app_user.dart';
import '../models/body_measurement.dart';
import '../models/enums.dart';
import '../services/firebase_providers.dart';

final bodyMeasurementRepositoryProvider = Provider<BodyMeasurementRepository>(
  (ref) => BodyMeasurementRepository(ref.watch(firestoreProvider)),
);

class BodyMeasurementRepository {
  BodyMeasurementRepository(this._firestore);

  static const String notClientMessage = 'Bu üye artık öğrenciniz değil.';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _measurements =>
      _firestore.collection(Collections.bodyMeasurements);

  /// Bir üyenin ölçümlerini yeniden eskiye, canlı dinler. Ölçüm salona değil
  /// üyeye aittir; kayıtta `gymId` yoktur ve sorgu üyenin kimliğiyle yapılır.
  /// Security Rules yalnızca üyenin kendisine ve onun etkin antrenörüne
  /// okutur.
  Stream<List<BodyMeasurement>> watchMeasurements(String memberId) {
    return _measurements
        .where('memberId', isEqualTo: memberId)
        .orderBy('measuredAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              BodyMeasurement.fromMap(doc.id, doc.data()),
          ],
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  static void _ensureValidDate(DateTime measuredAt, DateTime now) {
    final error = MeasurementValidators.date(measuredAt, now);
    if (error != null) throw ValidationFailure(error);
  }

  /// Girilen değerler. İsteğe bağlı bir değer girilmediyse kayıtta yer almaz;
  /// güncellemede önceki değeri silinir.
  // BR-MSR-02
  static Map<String, dynamic> _values(
    BodyMeasurement measurement, {
    required bool isUpdate,
  }) {
    final note = measurement.note?.trim() ?? '';
    final optional = <String, Object?>{
      'bodyFatPercent': measurement.bodyFatPercent,
      'muscleMassKg': measurement.muscleMassKg,
      'chestCm': measurement.chestCm,
      'waistCm': measurement.waistCm,
      'hipCm': measurement.hipCm,
      'armCm': measurement.armCm,
      'thighCm': measurement.thighCm,
      'note': note.isEmpty ? null : note,
    };
    return {
      'measuredAt': Timestamp.fromDate(measurement.measuredAt),
      'weightKg': measurement.weightKg,
      for (final entry in optional.entries)
        if (entry.value != null)
          entry.key: entry.value
        else if (isUpdate)
          entry.key: FieldValue.delete(),
    };
  }

  /// [memberId] için ölçüm ekler. Kaydı giren, oturumdaki kullanıcıdır:
  /// üyenin kendisiyse `member`, antrenörse `trainer` olarak yazılır. Antrenör
  /// yalnızca etkin öğrencisine ölçüm ekleyebilir.
  // BR-MSR-04, BR-MSR-08
  Future<void> addMeasurement({
    required AppUser actor,
    required String memberId,
    required BodyMeasurement measurement,
    required DateTime now,
  }) async {
    _ensureValidDate(measurement.measuredAt, now);
    final isOwn = actor.id == memberId;
    try {
      if (!isOwn) {
        // İlişki kimliğiyle değil sorguyla aranır (kayıt yokken kimlikle okuma
        // reddedilir).
        final links = await _firestore
            .collection(Collections.trainerClients)
            .where('trainerId', isEqualTo: actor.id)
            .where('memberId', isEqualTo: memberId)
            .get();
        final isClient = links.docs.any(
          (doc) => doc.data()['status'] == ClientStatus.active.value,
        );
        if (!isClient) throw const ValidationFailure(notClientMessage);
      }
      await _measurements.add({
        'memberId': memberId,
        ..._values(measurement, isUpdate: false),
        'recordedBy': actor.id,
        'recordedByRole': (isOwn ? UserRole.member : UserRole.trainer).value,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Ölçümün tarihini ve değerlerini günceller. Ölçümün sahibi ve kaydı giren
  /// değişmez; güncellemeyi yalnızca kaydı giren kişi yapabilir (Security
  /// Rules).
  // BR-MSR-03
  Future<void> updateMeasurement({
    required BodyMeasurement measurement,
    required DateTime now,
  }) async {
    _ensureValidDate(measurement.measuredAt, now);
    try {
      await _measurements.doc(measurement.id).update({
        ..._values(measurement, isUpdate: true),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // BR-MSR-03
  Future<void> deleteMeasurement(String measurementId) async {
    try {
      await _measurements.doc(measurementId).delete();
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
