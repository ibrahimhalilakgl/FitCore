// P-8.3, P-8.4 – `appointments` ve `appointment_slots` koleksiyonlarının veri
// erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/membership_utils.dart';
import '../core/utils/slot_utils.dart';
import '../models/app_user.dart';
import '../models/appointment.dart';
import '../models/appointment_slot.dart';
import '../models/enums.dart';
import '../models/membership.dart';
import '../models/trainer_profile.dart';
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

  // P-8.4
  static const String slotTakenMessage =
      'Bu saat az önce doldu. Lütfen başka bir saat seçin.';
  static const String noMembershipMessage =
      'Randevu isteyebilmek için geçerli bir üyeliğiniz olmalı.';
  static const String membershipEndsMessage =
      'Üyeliğiniz bu tarihten önce bitiyor.';
  static const String notAcceptingMessage =
      'Bu antrenör şu anda yeni öğrenci kabul etmiyor.';
  static const String sameTimeMessage = 'Bu saatte başka bir randevunuz var.';
  static const String openLimitMessage = 'En fazla 5 açık randevunuz olabilir.';
  static const String slotUnavailableMessage =
      'Bu saat için randevu istenemiyor. Lütfen başka bir saat seçin.';
  static const String moduleClosedMessage =
      'Bu salonda PT randevusu alınamıyor.';
  static const String trainerUnavailableMessage =
      'Bu antrenörden randevu alınamıyor.';

  final FirebaseFirestore _firestore;
  final NotificationRepository _notifications;

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _firestore.collection(Collections.appointments);
  CollectionReference<Map<String, dynamic>> get _slots =>
      _firestore.collection(Collections.appointmentSlots);

  static List<Appointment> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs) Appointment.fromMap(doc.id, doc.data()),
  ];

  // P-8.3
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

  // P-8.4
  /// Saatin kilit kaydı var mı. Kilit, kimliğiyle değil sorguyla aranır:
  /// kilit yokken kimlikle okuma Security Rules tarafından reddedilir.
  Future<bool> _isSlotTaken({
    required String gymId,
    required String trainerId,
    required String slotKey,
  }) async {
    final snapshot = await _slots
        .where('gymId', isEqualTo: gymId)
        .where('trainerId', isEqualTo: trainerId)
        .where('slotKey', isEqualTo: slotKey)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  /// Üyenin [slot] saati için [trainer] antrenöründen randevu istemesi;
  /// oluşan randevunun kimliğini döndürür.
  ///
  /// Tek toplu yazmadır: `pending` durumunda randevu, saatin kilit kaydı ve
  /// antrenöre bildirim birlikte yazılır. Kilit kaydının kimliği
  /// `{trainerId}_{slotKey}`'dir ve güncellenemez; bu yüzden aynı saate ikinci
  /// talep gelirse kurallar toplu yazmanın tamamını reddeder. Yalnızca
  /// ekrandaki boş saat listesine güvenilmez (K-10).
  // BR-APT-06
  Future<String> requestAppointment({
    required AppUser member,
    required TrainerProfile trainer,
    required TimeSlot slot,
    required DateTime now,
    bool isModuleOpen = true,
    String? memberNote,
  }) async {
    final gymId = member.gymId;
    if (gymId == null || trainer.gymId != gymId || !trainer.isActive) {
      throw const ValidationFailure(trainerUnavailableMessage);
    }
    // BR-APT-03
    if (!isModuleOpen) throw const ValidationFailure(moduleClosedMessage);
    // BR-APT-02
    if (!slot.startAt.isAfter(now) ||
        !SlotUtils.isWithinBookingWindow(slot.startAt, now)) {
      throw const ValidationFailure(slotUnavailableMessage);
    }
    try {
      // BR-APT-03: geçerli üyelik ve üyeliğin randevu gününde bitmemiş olması.
      final memberships = [
        for (final doc
            in (await _firestore
                    .collection(Collections.memberships)
                    .where('memberId', isEqualTo: member.id)
                    .get())
                .docs)
          Membership.fromMap(doc.id, doc.data()),
      ];
      final membership = memberships
          .where((item) => MembershipUtils.isCurrentlyValid(item, now))
          .firstOrNull;
      if (membership == null) {
        throw const ValidationFailure(noMembershipMessage);
      }
      if (membership.endDate.isBefore(slot.startAt)) {
        throw const ValidationFailure(membershipEndsMessage);
      }
      // BR-APT-03: antrenör yeni öğrenci kabul ediyor olmalı ya da üye zaten
      // onun etkin öğrencisi olmalı.
      if (!trainer.isAcceptingClients) {
        final links = await _firestore
            .collection(Collections.trainerClients)
            .where('memberId', isEqualTo: member.id)
            .where('trainerId', isEqualTo: trainer.id)
            .get();
        final isClient = links.docs.any(
          (doc) => doc.data()['status'] == ClientStatus.active.value,
        );
        if (!isClient) throw const ValidationFailure(notAcceptingMessage);
      }
      // BR-APT-04: aynı saatte başka randevu olmamalı; en fazla 5 açık randevu.
      final open = [
        for (final appointment in _fromSnapshot(
          await _appointments.where('memberId', isEqualTo: member.id).get(),
        ))
          if (SlotUtils.isOpen(appointment, now)) appointment,
      ];
      if (open.any((item) => item.startAt.isAtSameMomentAs(slot.startAt))) {
        throw const ValidationFailure(sameTimeMessage);
      }
      if (open.length >= SlotUtils.maxOpenAppointments) {
        throw const ValidationFailure(openLimitMessage);
      }
      if (await _isSlotTaken(
        gymId: gymId,
        trainerId: trainer.id,
        slotKey: slot.slotKey,
      )) {
        throw const ConflictFailure(slotTakenMessage);
      }

      final document = _appointments.doc();
      final note = memberNote?.trim() ?? '';
      final appointment = Appointment(
        id: document.id,
        gymId: gymId,
        trainerId: trainer.id,
        trainerName: trainer.fullName,
        memberId: member.id,
        memberName: member.fullName,
        membershipId: membership.id,
        startAt: slot.startAt,
        endAt: slot.endAt,
        slotKey: slot.slotKey,
        status: AppointmentStatus.pending,
        memberNote: note.isEmpty ? null : note,
      );
      final lockId = AppointmentSlot.buildId(trainer.id, slot.slotKey);
      final lock = AppointmentSlot(
        id: lockId,
        gymId: gymId,
        trainerId: trainer.id,
        memberId: member.id,
        appointmentId: document.id,
        slotKey: slot.slotKey,
        startAt: slot.startAt,
      );
      final batch = _firestore.batch();
      batch.set(document, {
        ...appointment.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(_slots.doc(lockId), {
        ...lock.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      _notifications.addToBatch(
        batch,
        userId: trainer.id,
        gymId: gymId,
        type: NotificationType.appointmentRequested,
        title: 'Yeni randevu talebi',
        body:
            '${member.fullName}, ${AppDateUtils.dayTime(slot.startAt)} için '
            'randevu istedi.',
        relatedType: Collections.appointments,
        relatedId: document.id,
        createdBy: member.id,
      );
      try {
        await batch.commit();
      } catch (error) {
        // İki üye aynı anda istediyse ikincinin yazması kurallarca reddedilir.
        if (mapFailure(error) is PermissionFailure &&
            await _isSlotTaken(
              gymId: gymId,
              trainerId: trainer.id,
              slotKey: slot.slotKey,
            )) {
          throw const ConflictFailure(slotTakenMessage);
        }
        rethrow;
      }
      return document.id;
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
