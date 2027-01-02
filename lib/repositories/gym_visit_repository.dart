// P-7.2, P-13.1 – `gym_visits` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/report_limits.dart';
import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/visit_utils.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/gym_visit.dart';
import '../models/membership.dart';
import '../services/firebase_providers.dart';

final gymVisitRepositoryProvider = Provider<GymVisitRepository>(
  (ref) => GymVisitRepository(ref.watch(firestoreProvider)),
);

class GymVisitRepository {
  GymVisitRepository(this._firestore);

  static const String invalidMembershipMessage = 'Üyeliği geçerli değil.';
  static const String gymSuspendedMessage =
      'Salonunuz askıda olduğu için giriş kaydı yapılamıyor.';
  static const String alreadyCheckedOutMessage =
      'Bu üyenin çıkışı zaten yapılmış.';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _visits =>
      _firestore.collection(Collections.gymVisits);

  DocumentReference<Map<String, dynamic>> _gym(String gymId) =>
      _firestore.collection(Collections.gyms).doc(gymId);

  static List<GymVisit> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [for (final doc in snapshot.docs) GymVisit.fromMap(doc.id, doc.data())];

  /// Girişi kaydeder ve oluşan kaydı döndürür. Tek toplu yazmadır: giriş kaydı
  /// oluşturulur ve salonun doluluk sayacı bir artırılır; biri reddedilirse
  /// hiçbiri yazılmaz.
  ///
  /// Geçerli üyeliği Security Rules da denetler: uygulama atlatılsa bile
  /// geçersiz üyelikle giriş kaydı oluşturulamaz.
  // BR-VIS-05, BR-VIS-08, BR-VIS-13
  Future<GymVisit> checkIn({
    required AppUser actor,
    required AppUser member,
    required Membership membership,
    required VisitMethod method,
    required DateTime now,
  }) async {
    final gymId = actor.gymId;
    // BR-VIS-02
    if (gymId == null || member.gymId != gymId) {
      throw const ValidationFailure(VisitUtils.notMemberMessage);
    }
    final document = _visits.doc();
    final visit = GymVisit(
      id: document.id,
      gymId: gymId,
      memberId: member.id,
      memberName: member.fullName,
      membershipId: membership.id,
      checkInAt: now,
      method: method,
      autoClosed: false,
      createdBy: actor.id,
    );
    try {
      final batch = _firestore.batch();
      batch.set(document, {
        ...visit.toMap(),
        // Açıkça null yazılır: "içeridekiler" sorgusu bu alanın null olduğu
        // kayıtları arar; alan hiç yazılmasaydı kayıt sorguya girmezdi.
        'checkOutAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // Sayaç artırma sunucuda yapılır; iki cihaz aynı anda giriş yapsa da
      // sayı doğru kalır.
      batch.update(_gym(gymId), {'currentOccupancy': FieldValue.increment(1)});
      await batch.commit();
      return visit;
    } catch (error) {
      final failure = mapFailure(error);
      if (failure is PermissionFailure) {
        throw checkInDenied(await _gymStatus(gymId));
      }
      throw failure;
    }
  }

  /// Security Rules girişi reddettiğinde gösterilecek hata: genel yetki mesajı
  /// yerine görevlinin anlayacağı neden.
  static AppFailure checkInDenied(GymStatus? gymStatus) {
    return ValidationFailure(
      gymStatus == GymStatus.suspended
          ? gymSuspendedMessage
          : invalidMembershipMessage,
    );
  }

  Future<GymStatus?> _gymStatus(String gymId) async {
    try {
      final data = (await _gym(gymId).get()).data();
      return data == null
          ? null
          : GymStatus.fromValue(data['status'] as String?);
    } catch (_) {
      // Durum okunamazsa üyelik mesajına düşülür.
      return null;
    }
  }

  /// Çıkışı kaydeder ve güncel kaydı döndürür. Tek toplu yazmadır: çıkış
  /// zamanı yazılır ve sayaç bir azaltılır. Sayaç sıfırın altına inmez.
  // BR-VIS-05
  Future<GymVisit> checkOut({
    required GymVisit visit,
    required DateTime now,
  }) async {
    try {
      final current = (await _visits.doc(visit.id).get()).data();
      if (current == null) throw const NotFoundFailure();
      if (current['checkOutAt'] != null) {
        throw const ValidationFailure(alreadyCheckedOutMessage);
      }
      final occupancy = (await _gym(
        visit.gymId,
      ).get()).data()?['currentOccupancy'];
      final batch = _firestore.batch();
      batch.update(_visits.doc(visit.id), {
        'checkOutAt': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (occupancy is num && occupancy > 0) {
        batch.update(_gym(visit.gymId), {
          'currentOccupancy': FieldValue.increment(-1),
        });
      }
      await batch.commit();
      return visit.copyWith(checkOutAt: now);
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// İçeridekiler: çıkışı yapılmamış kayıtlar, son giren üstte; canlı dinlenir.
  Stream<List<GymVisit>> watchOpenVisits(String gymId) {
    return _visits
        .where('gymId', isEqualTo: gymId)
        .where('checkOutAt', isNull: true)
        .orderBy('checkInAt', descending: true)
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Salonun [from] anından sonraki giriş kayıtları, yeniden eskiye; canlı
  /// dinlenir. "Bugün" sekmesi günün ilk anını verir.
  Stream<List<GymVisit>> watchVisitsSince({
    required String gymId,
    required DateTime from,
  }) {
    return _visits
        .where('gymId', isEqualTo: gymId)
        .where('checkInAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .orderBy('checkInAt', descending: true)
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Üyenin bu salondaki açık (çıkışı yapılmamış) kaydı; yoksa null.
  Future<GymVisit?> fetchOpenVisit({
    required String gymId,
    required String memberId,
  }) async {
    try {
      final snapshot = await _visits
          .where('gymId', isEqualTo: gymId)
          .where('memberId', isEqualTo: memberId)
          .where('checkOutAt', isNull: true)
          .get();
      final visits = _fromSnapshot(snapshot);
      return visits.isEmpty ? null : visits.first;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Üyenin kendi giriş-çıkış geçmişi, yeniden eskiye; en fazla [limit] kayıt.
  /// Ekran "daha fazla" istendikçe sınırı büyüterek sayfalar.
  Stream<List<GymVisit>> watchOwnVisits({
    required String memberId,
    required int limit,
  }) {
    return _visits
        .where('memberId', isEqualTo: memberId)
        .orderBy('checkInAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Salon yöneticisinin üye detayında gördüğü son girişler. Sorgu salonla
  /// sınırlanır (Security Rules başka salonun kaydını okutmaz); sıralama ve
  /// [count] kesimi istemcide yapılır, böylece ek bir dizin gerekmez.
  Stream<List<GymVisit>> watchRecentMemberVisits({
    required String gymId,
    required String memberId,
    int count = 10,
  }) {
    return _visits
        .where('gymId', isEqualTo: gymId)
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map((snapshot) {
          final visits = _fromSnapshot(snapshot)
            ..sort((a, b) => b.checkInAt.compareTo(a.checkInAt));
          return visits.take(count).toList();
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Salonda çıkışı yapılmamış kayıt sayısı.
  Future<int> countOpenVisits(String gymId) async {
    try {
      final snapshot = await _visits
          .where('gymId', isEqualTo: gymId)
          .where('checkOutAt', isNull: true)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Doluluk sayacını gerçek sayıyla karşılaştırır; farklıysa sayacı açık
  /// kayıt sayısına eşitler. Düzeltme yapıldıysa true döner.
  // BR-VIS-11
  Future<bool> reconcileOccupancy(String gymId) async {
    try {
      final open = await countOpenVisits(gymId);
      final counter = (await _gym(gymId).get()).data()?['currentOccupancy'];
      if (counter == open) return false;
      await _gym(gymId).update({'currentOccupancy': open});
      return true;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-13.1
  /// Salonun [from] (dahil) ile [to] (hariç) arasındaki giriş kayıtları;
  /// "Girişler" raporunda kullanılır.
  // BR-DSH-07
  Future<List<GymVisit>> fetchVisitsBetween({
    required String gymId,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final snapshot = await _visits
          .where('gymId', isEqualTo: gymId)
          .where('checkInAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
          .where('checkInAt', isLessThan: Timestamp.fromDate(to))
          .orderBy('checkInAt', descending: true)
          .limit(ReportLimits.queryLimit)
          .get();
      return ReportLimits.ensureWithin(_fromSnapshot(snapshot));
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-13.1
  /// Salonun [from] anından sonraki giriş sayısı. Kayıtlar indirilmez;
  /// Firestore'un toplama sorgusu (count) kullanılır.
  Future<int> countVisitsSince({
    required String gymId,
    required DateTime from,
  }) async {
    try {
      final snapshot = await _visits
          .where('gymId', isEqualTo: gymId)
          .where('checkInAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
