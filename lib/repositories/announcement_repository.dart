// P-12.3 – `announcements` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/announcement_utils.dart';
import '../models/announcement.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../services/firebase_providers.dart';

final announcementRepositoryProvider = Provider<AnnouncementRepository>(
  (ref) => AnnouncementRepository(ref.watch(firestoreProvider)),
);

class AnnouncementRepository {
  AnnouncementRepository(this._firestore);

  static const String noGymMessage = 'Bir salona bağlı değilsiniz.';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _announcements =>
      _firestore.collection(Collections.announcements);

  /// Sistem duyuruları ("global") ile [gymId] salonunun duyurularını birlikte,
  /// canlı dinler: sabitlenenler üstte, sonra yeniden eskiye. Salonu olmayan
  /// kullanıcı yalnızca sistem duyurularını görür.
  ///
  /// Tek sorgudur: Security Rules sistem duyurusunu ve kullanıcının kendi
  /// salonunun duyurusunu okutur; sorgu da yalnızca bu ikisini ister.
  Stream<List<Announcement>> watchAnnouncements({String? gymId}) {
    return _announcements
        .where('gymId', whereIn: [AppConstants.globalGymId, ?gymId])
        .orderBy('isPinned', descending: true)
        .orderBy('publishedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => AnnouncementUtils.sort([
            for (final doc in snapshot.docs)
              Announcement.fromMap(doc.id, doc.data()),
          ]),
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Salonda bir duyuru daha sabitlenebiliyor mu; sabitlenemiyorsa hata verir.
  // BR-NTF-10
  Future<void> _ensureCanPin(String gymId, {String? exceptId}) async {
    final pinned = await _announcements
        .where('gymId', isEqualTo: gymId)
        .where('isPinned', isEqualTo: true)
        .get();
    final announcements = [
      for (final doc in pinned.docs) Announcement.fromMap(doc.id, doc.data()),
    ];
    if (!AnnouncementUtils.canPin(
      announcements,
      gymId: gymId,
      exceptId: exceptId,
    )) {
      throw const ValidationFailure(AnnouncementUtils.pinLimitMessage);
    }
  }

  /// İşlemi yapanın salonunda duyuru yayınlar. Yayınlayanın adı duyuruya
  /// kopyalanır. Duyuru yayınlamak kullanıcılara ayrıca bildirim oluşturmaz.
  // BR-NTF-08, BR-NTF-11
  Future<void> addAnnouncement({
    required AppUser actor,
    required String title,
    required String body,
    required Audience audience,
    required bool isPinned,
    required DateTime now,
  }) async {
    final gymId = actor.gymId;
    if (gymId == null) throw const ValidationFailure(noGymMessage);
    try {
      if (isPinned) await _ensureCanPin(gymId);
      await _announcements.add({
        'gymId': gymId,
        'title': title.trim(),
        'body': body.trim(),
        'audience': audience.value,
        'isPinned': isPinned,
        'publishedAt': Timestamp.fromDate(now),
        'createdBy': actor.id,
        'createdByName': actor.fullName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Duyurunun başlığını, metnini, hedef kitlesini ve sabitlemesini günceller.
  /// Salonu, yayın zamanı ve yayınlayanı değişmez.
  // BR-NTF-08
  Future<void> updateAnnouncement({
    required Announcement announcement,
    required String title,
    required String body,
    required Audience audience,
    required bool isPinned,
  }) async {
    try {
      if (isPinned && !announcement.isPinned) {
        await _ensureCanPin(announcement.gymId, exceptId: announcement.id);
      }
      await _announcements.doc(announcement.id).update({
        'title': title.trim(),
        'body': body.trim(),
        'audience': audience.value,
        'isPinned': isPinned,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // BR-NTF-08
  Future<void> deleteAnnouncement(String announcementId) async {
    try {
      await _announcements.doc(announcementId).delete();
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
