// P-8.7, P-13.1 – `trainer_clients` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/trainer_client.dart';
import '../models/trainer_profile.dart';
import '../services/firebase_providers.dart';

final trainerClientRepositoryProvider = Provider<TrainerClientRepository>(
  (ref) => TrainerClientRepository(ref.watch(firestoreProvider)),
);

class TrainerClientRepository {
  TrainerClientRepository(this._firestore);

  static const String alreadyClientMessage =
      'Bu üye zaten bu antrenörün öğrencisi.';
  static const String notOwnGymMessage =
      'Yalnızca kendi salonunuzdaki bir üyeyi öğrenci olarak atayabilirsiniz.';
  static const String alreadyEndedMessage =
      'Bu öğrenci ilişkisi zaten sonlanmış.';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _links =>
      _firestore.collection(Collections.trainerClients);

  static List<TrainerClient> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs) TrainerClient.fromMap(doc.id, doc.data()),
  ];

  static int _byName(TrainerClient a, TrainerClient b) =>
      Formatters.searchKey(a.memberName)
          .compareTo(Formatters.searchKey(b.memberName));

  /// Antrenörün etkin öğrencilerini ada göre sıralı, canlı dinler. Sorgu
  /// antrenörün kendi kimliğiyle yapılır.
  Stream<List<TrainerClient>> watchTrainerClients(String trainerId) {
    return _links
        .where('trainerId', isEqualTo: trainerId)
        .where('status', isEqualTo: ClientStatus.active.value)
        .orderBy('memberName')
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Salon yöneticisinin gördüğü: salondaki bir antrenörün etkin öğrencileri.
  /// Sorgu salonla sınırlanır; sıralama istemcide yapılır.
  Stream<List<TrainerClient>> watchGymTrainerClients({
    required String gymId,
    required String trainerId,
  }) {
    return _links
        .where('gymId', isEqualTo: gymId)
        .where('trainerId', isEqualTo: trainerId)
        .where('status', isEqualTo: ClientStatus.active.value)
        .snapshots()
        .map((snapshot) => _fromSnapshot(snapshot)..sort(_byName))
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Antrenör ile bir üye arasındaki ilişki kaydı; yoksa null. Kayıt kimliğiyle
  /// değil sorguyla aranır: kayıt yokken kimlikle okumayı Security Rules
  /// reddeder.
  Stream<TrainerClient?> watchLink({
    required String trainerId,
    required String memberId,
  }) {
    return _links
        .where('trainerId', isEqualTo: trainerId)
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map((snapshot) {
          final links = _fromSnapshot(snapshot);
          return links.isEmpty ? null : links.first;
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Salon yöneticisi bir üyeyi antrenöre öğrenci olarak atar. İlişki yoksa
  /// `assigned` kaynağıyla oluşturulur; sonlanmışsa yeniden etkinleştirilir.
  // BR-APT-13
  Future<void> assignClient({
    required AppUser actor,
    required TrainerProfile trainer,
    required AppUser member,
    required DateTime now,
  }) async {
    final gymId = actor.gymId;
    if (gymId == null ||
        trainer.gymId != gymId ||
        member.gymId != gymId ||
        member.role != UserRole.member) {
      throw const ValidationFailure(notOwnGymMessage);
    }
    try {
      final existing = await _links
          .where('gymId', isEqualTo: gymId)
          .where('trainerId', isEqualTo: trainer.id)
          .where('memberId', isEqualTo: member.id)
          .get();
      if (existing.docs.isEmpty) {
        final id = TrainerClient.buildId(trainer.id, member.id);
        final link = TrainerClient(
          id: id,
          gymId: gymId,
          trainerId: trainer.id,
          trainerName: trainer.fullName,
          memberId: member.id,
          memberName: member.fullName,
          status: ClientStatus.active,
          source: ClientSource.assigned,
          startedAt: now,
          createdBy: actor.id,
        );
        await _links.doc(id).set({
          ...link.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      }
      final current = existing.docs.first;
      if (current.data()['status'] == ClientStatus.active.value) {
        throw const ValidationFailure(alreadyClientMessage);
      }
      await current.reference.update({
        'status': ClientStatus.active.value,
        'startedAt': Timestamp.fromDate(now),
        'endedAt': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// İlişkiyi sonlandırır. Kayıt silinmez; durumu `ended` olur. İlişki
  /// sonlanınca antrenör o üyenin programına, takviye planına ve ölçümlerine
  /// erişemez (Security Rules bu kaydın durumuna bakar).
  // BR-APT-13
  Future<void> endRelationship({
    required String linkId,
    required DateTime now,
  }) async {
    try {
      final snapshot = await _links.doc(linkId).get();
      final data = snapshot.data();
      if (data == null) throw const NotFoundFailure();
      if (data['status'] != ClientStatus.active.value) {
        throw const ValidationFailure(alreadyEndedMessage);
      }
      await _links.doc(linkId).update({
        'status': ClientStatus.ended.value,
        'endedAt': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-13.1
  /// Antrenörün etkin öğrenci sayısı; toplama sorgusuyla (count).
  Future<int> countActiveClients(String trainerId) async {
    try {
      final snapshot = await _links
          .where('trainerId', isEqualTo: trainerId)
          .where('status', isEqualTo: ClientStatus.active.value)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
