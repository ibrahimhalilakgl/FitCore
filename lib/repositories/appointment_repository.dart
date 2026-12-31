// P-8.3 – `appointments` ve `appointment_slots` koleksiyonlarının veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/failure_mapper.dart';
import '../services/firebase_providers.dart';
import 'notification_repository.dart';

final appointmentRepositoryProvider = Provider<AppointmentRepository>(
  (ref) => AppointmentRepository(
    ref.watch(firestoreProvider),
    notifications: ref.watch(notificationRepositoryProvider),
  ),
);

class AppointmentRepository {
  AppointmentRepository(
    this._firestore, {
    NotificationRepository? notifications,
  }) : _notifications = notifications ?? NotificationRepository(_firestore);

  final FirebaseFirestore _firestore;
  // Bildirimler P-8.4'ten itibaren randevu işlemleriyle aynı toplu yazmada
  // oluşturulur.
  // ignore: unused_field
  final NotificationRepository _notifications;

  CollectionReference<Map<String, dynamic>> get _slots =>
      _firestore.collection(Collections.appointmentSlots);

  /// Antrenörün [from] (dahil) ile [to] (hariç) arasındaki dolu saatlerinin
  /// anahtarlarını canlı dinler. Dolu saat, kilit kaydı olan saattir (K-10).
  /// Sorgu salonu da belirtir; Security Rules bunu ister.
  Stream<Set<String>> watchTakenSlotKeys({
    required String gymId,
    required String trainerId,
    required DateTime from,
    required DateTime to,
  }) {
    return _slots
        .where('gymId', isEqualTo: gymId)
        .where('trainerId', isEqualTo: trainerId)
        .where('startAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('startAt', isLessThan: Timestamp.fromDate(to))
        .snapshots()
        .map(
          (snapshot) => {
            for (final doc in snapshot.docs) '${doc.data()['slotKey'] ?? ''}',
          },
        )
        .handleError((Object error) => throw mapFailure(error));
  }
}
