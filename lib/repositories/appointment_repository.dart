// P-8.3, P-13.1, P-14.1 – P-8.7 – `appointments` ve `appointment_slots` koleksiyonlarının veri
// erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/report_limits.dart';
import '../core/constants/collections.dart';
import '../core/constants/notification_texts.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/membership_utils.dart';
import '../core/utils/slot_utils.dart';
import '../models/app_user.dart';
import '../models/appointment.dart';
import '../models/appointment_slot.dart';
import '../models/enums.dart';
import '../models/membership.dart';
import '../models/trainer_client.dart';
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
        // Bitiş saati randevuyla birlikte saklanır; salonun ders süresi
        // sonradan değişse de mevcut randevunun bitişi değişmez.
        // BR-APT-16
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
        text: NotificationTexts.appointmentRequested(
          member.fullName,
          slot.startAt,
        ),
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

  // P-8.5
  static const String statusChangedMessage = 'Bu randevunun durumu değişti.';
  static const String notYetStartedMessage = 'Randevu saati henüz gelmedi.';
  static const String expiredRequestNote = 'Süresi içinde yanıtlanmadı';

  /// Bir toplu yazmaya konan en fazla işlem sayısı (Firestore sınırı 500).
  static const int maxBatchWrites = 450;

  /// Antrenörün bütün randevuları, başlangıca göre sıralı; canlı dinlenir.
  Stream<List<Appointment>> watchTrainerAppointments(String trainerId) {
    return _appointments
        .where('trainerId', isEqualTo: trainerId)
        .orderBy('startAt')
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Randevunun güncel kaydını okur ve [actor] tarafının onu [target] durumuna
  /// geçirip geçiremeyeceğini denetler (docs/04, Bölüm 5). Karar ekrandaki
  /// kopyaya göre değil bu kayda göre verilir.
  Future<Appointment> _currentFor(
    String appointmentId,
    AppointmentActor actor,
    AppointmentStatus target,
  ) async {
    final snapshot = await _appointments.doc(appointmentId).get();
    final data = snapshot.data();
    if (data == null) throw const NotFoundFailure();
    final appointment = Appointment.fromMap(snapshot.id, data);
    if (!SlotUtils.allowedTransitions(
      appointment.status,
      actor,
    ).contains(target)) {
      throw const ValidationFailure(statusChangedMessage);
    }
    return appointment;
  }

  DocumentReference<Map<String, dynamic>> _lockOf(Appointment appointment) =>
      _slots.doc(
        AppointmentSlot.buildId(appointment.trainerId, appointment.slotKey),
      );

  /// Talebi onaylar. Tek toplu yazmadır: randevu `approved` olur; antrenör ile
  /// üye arasında öğrenci ilişkisi yoksa oluşturulur, sonlanmışsa yeniden
  /// etkinleştirilir; üyeye bildirim gider.
  // BR-APT-07
  Future<void> approve({
    required AppUser actor,
    required String appointmentId,
    required DateTime now,
    String? responseNote,
  }) async {
    try {
      final appointment = await _currentFor(
        appointmentId,
        AppointmentActor.trainer,
        AppointmentStatus.approved,
      );
      final note = responseNote?.trim() ?? '';
      final linkId = TrainerClient.buildId(
        appointment.trainerId,
        appointment.memberId,
      );
      final links = _firestore.collection(Collections.trainerClients);
      // İlişki kimliğiyle değil sorguyla aranır: kayıt yokken kimlikle okumayı
      // Security Rules reddeder.
      final existing = await links
          .where('trainerId', isEqualTo: appointment.trainerId)
          .where('memberId', isEqualTo: appointment.memberId)
          .get();
      final batch = _firestore.batch();
      batch.update(_appointments.doc(appointment.id), {
        'status': AppointmentStatus.approved.value,
        if (note.isNotEmpty) 'responseNote': note,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (existing.docs.isEmpty) {
        final link = TrainerClient(
          id: linkId,
          gymId: appointment.gymId,
          trainerId: appointment.trainerId,
          trainerName: appointment.trainerName,
          memberId: appointment.memberId,
          memberName: appointment.memberName,
          status: ClientStatus.active,
          source: ClientSource.appointment,
          sourceAppointmentId: appointment.id,
          startedAt: now,
          createdBy: actor.id,
        );
        batch.set(links.doc(linkId), {
          ...link.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (existing.docs.first.data()['status'] !=
          ClientStatus.active.value) {
        batch.update(existing.docs.first.reference, {
          'status': ClientStatus.active.value,
          'startedAt': Timestamp.fromDate(now),
          'endedAt': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      _notifications.addToBatch(
        batch,
        userId: appointment.memberId,
        gymId: appointment.gymId,
        type: NotificationType.appointmentApproved,
        text: NotificationTexts.appointmentApproved(
          appointment.trainerName,
          appointment.startAt,
        ),
        relatedType: Collections.appointments,
        relatedId: appointment.id,
        createdBy: actor.id,
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Talebi reddeder. Tek toplu yazmadır: randevu `rejected` olur, kilit
  /// silinir (saat yeniden boşalır), üyeye bildirim gider.
  // BR-APT-08
  Future<void> reject({
    required AppUser actor,
    required String appointmentId,
    String? responseNote,
  }) async {
    try {
      final appointment = await _currentFor(
        appointmentId,
        AppointmentActor.trainer,
        AppointmentStatus.rejected,
      );
      final batch = _firestore.batch();
      _addRejectionToBatch(batch, actor, appointment, responseNote);
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  void _addRejectionToBatch(
    WriteBatch batch,
    AppUser actor,
    Appointment appointment,
    String? responseNote,
  ) {
    final note = responseNote?.trim() ?? '';
    batch.update(_appointments.doc(appointment.id), {
      'status': AppointmentStatus.rejected.value,
      if (note.isNotEmpty) 'responseNote': note,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.delete(_lockOf(appointment));
    _notifications.addToBatch(
      batch,
      userId: appointment.memberId,
      gymId: appointment.gymId,
      type: NotificationType.appointmentRejected,
      text: NotificationTexts.appointmentRejected(
        appointment.trainerName,
        appointment.startAt,
      ),
      relatedType: Collections.appointments,
      relatedId: appointment.id,
      createdBy: actor.id,
    );
  }

  /// Antrenör onaylı randevuyu iptal eder; neden zorunludur. Tek toplu
  /// yazmadır: randevu `cancelled` olur, kilit silinir, üyeye bildirim gider.
  // BR-APT-09
  Future<void> cancelByTrainer({
    required AppUser actor,
    required String appointmentId,
    required String reason,
  }) async {
    final text = reason.trim();
    final reasonError = MembershipValidators.cancelReason(text);
    if (reasonError != null) throw ValidationFailure(reasonError);
    try {
      final appointment = await _currentFor(
        appointmentId,
        AppointmentActor.trainer,
        AppointmentStatus.cancelled,
      );
      final batch = _firestore.batch();
      _addCancellationToBatch(
        batch,
        actor: actor,
        appointment: appointment,
        notifyUserId: appointment.memberId,
        reason: text,
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// İptalin üç kaydı: randevu, kilidin silinmesi ve karşı tarafa bildirim.
  void _addCancellationToBatch(
    WriteBatch batch, {
    required AppUser actor,
    required Appointment appointment,
    required String notifyUserId,
    required String reason,
  }) {
    batch.update(_appointments.doc(appointment.id), {
      'status': AppointmentStatus.cancelled.value,
      'cancelledBy': actor.id,
      if (reason.isNotEmpty) 'cancelReason': reason,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.delete(_lockOf(appointment));
    _notifications.addToBatch(
      batch,
      // Bildirim işlemi yapana değil karşı tarafa gider.
      // BR-NTF-03
      userId: notifyUserId,
      gymId: appointment.gymId,
      type: NotificationType.appointmentCancelled,
      text: NotificationTexts.appointmentCancelled(
        appointment.startAt,
        reason: reason,
      ),
      relatedType: Collections.appointments,
      relatedId: appointment.id,
      createdBy: actor.id,
    );
  }

  /// Randevuyu "Tamamlandı" olarak işaretler.
  Future<void> markCompleted({
    required String appointmentId,
    required DateTime now,
  }) => _markOutcome(appointmentId, AppointmentStatus.completed, now);

  /// Randevuyu "Gelmedi" olarak işaretler.
  Future<void> markNoShow({
    required String appointmentId,
    required DateTime now,
  }) => _markOutcome(appointmentId, AppointmentStatus.noShow, now);

  /// Yalnızca başlangıç saati geçtikten sonra işaretlenebilir; kilit kaydı
  /// silinmez (o saat artık geçmiştir).
  // BR-APT-11
  Future<void> _markOutcome(
    String appointmentId,
    AppointmentStatus outcome,
    DateTime now,
  ) async {
    try {
      final appointment = await _currentFor(
        appointmentId,
        AppointmentActor.trainer,
        outcome,
      );
      if (!SlotUtils.canMarkOutcome(appointment, now)) {
        throw const ValidationFailure(notYetStartedMessage);
      }
      await _appointments.doc(appointment.id).update({
        'status': outcome.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Başlangıç saati geçmiş bekleyen talepleri "Süresi içinde yanıtlanmadı"
  /// notuyla reddeder; kaç talebin reddedildiğini döndürür.
  // BR-APT-12
  Future<int> rejectExpiredRequests({
    required AppUser actor,
    required DateTime now,
  }) async {
    try {
      final expired = _fromSnapshot(
        await _appointments
            .where('trainerId', isEqualTo: actor.id)
            .where('status', isEqualTo: AppointmentStatus.pending.value)
            .where('startAt', isLessThan: Timestamp.fromDate(now))
            .get(),
      );
      // Her ret üç işlem yazar: randevu, kilit ve bildirim.
      const perBatch = maxBatchWrites ~/ 3;
      for (var start = 0; start < expired.length; start += perBatch) {
        final batch = _firestore.batch();
        for (final appointment in expired.skip(start).take(perBatch)) {
          _addRejectionToBatch(batch, actor, appointment, expiredRequestNote);
        }
        await batch.commit();
      }
      return expired.length;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-8.6
  static String cancelWindowMessage(int cancelHours) =>
      'Randevuya $cancelHours saatten az kaldığı için iptal edilemiyor.';

  /// Üyenin bütün randevuları, yeniden eskiye; canlı dinlenir. Sorgu yalnızca
  /// üyenin kimliğiyle yapılır; Security Rules ona başkasının randevusunu
  /// okutmaz.
  Stream<List<Appointment>> watchMemberAppointments(String memberId) {
    return _appointments
        .where('memberId', isEqualTo: memberId)
        .orderBy('startAt', descending: true)
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Üye randevusunu iptal eder; neden isteğe bağlıdır. Tek toplu yazmadır:
  /// randevu `cancelled` olur, kilit silinir, antrenöre bildirim gider.
  /// Randevunun başlangıcına salonun iptal süresinden az zaman kaldıysa iptal
  /// edilemez; aynı koşulu Security Rules da uygular.
  // BR-APT-09, BR-APT-10
  Future<void> cancelByMember({
    required AppUser actor,
    required String appointmentId,
    required int cancelHours,
    required DateTime now,
    String? reason,
  }) async {
    final text = reason?.trim() ?? '';
    final reasonError = AppointmentValidators.note(text);
    if (reasonError != null) throw ValidationFailure(reasonError);
    try {
      final appointment = await _currentFor(
        appointmentId,
        AppointmentActor.member,
        AppointmentStatus.cancelled,
      );
      if (!SlotUtils.canMemberCancel(appointment, cancelHours, now)) {
        throw ValidationFailure(cancelWindowMessage(cancelHours));
      }
      final batch = _firestore.batch();
      _addCancellationToBatch(
        batch,
        actor: actor,
        appointment: appointment,
        notifyUserId: appointment.trainerId,
        reason: text,
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-8.7
  /// Antrenörün bir öğrencisiyle bütün randevuları (geçmiş ve yaklaşan),
  /// yeniden eskiye; canlı dinlenir. Sıralama istemcide yapılır.
  Stream<List<Appointment>> watchAppointmentsBetween({
    required String trainerId,
    required String memberId,
  }) {
    return _appointments
        .where('trainerId', isEqualTo: trainerId)
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map(
          (snapshot) =>
              _fromSnapshot(snapshot)
                ..sort((a, b) => b.startAt.compareTo(a.startAt)),
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  // P-13.1
  /// Salonun [from] (dahil) ile [to] (hariç) arasında başlayan randevuları;
  /// "Antrenör başına randevu" raporunda kullanılır.
  // BR-DSH-07
  Future<List<Appointment>> fetchGymAppointmentsBetween({
    required String gymId,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final snapshot = await _appointments
          .where('gymId', isEqualTo: gymId)
          .where('startAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
          .where('startAt', isLessThan: Timestamp.fromDate(to))
          .orderBy('startAt')
          .limit(ReportLimits.queryLimit)
          .get();
      return ReportLimits.ensureWithin(_fromSnapshot(snapshot));
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-13.1
  /// Antrenörün yanıt bekleyen, başlangıcı [now] anından sonraki talep sayısı;
  /// toplama sorgusuyla (count). S24'ün "Talepler" bölümüyle aynı tanımdır:
  /// saati geçmiş talep sayılmaz.
  Future<int> countPendingRequests({
    required String trainerId,
    required DateTime now,
  }) async {
    try {
      final snapshot = await _appointments
          .where('trainerId', isEqualTo: trainerId)
          .where('status', isEqualTo: AppointmentStatus.pending.value)
          .where('startAt', isGreaterThan: Timestamp.fromDate(now))
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
