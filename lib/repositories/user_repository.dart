// P-3.1, P-4.1 – P-4.3, P-5.3, P-6.3, P-7.4, P-13.1, P-14.3 – `users` koleksiyonunun veri
// erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../core/utils/user_rules.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../services/auth_service.dart';
import '../services/firebase_providers.dart';
import 'audit_log_repository.dart';

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(
    ref.watch(firestoreProvider),
    auditLogs: ref.watch(auditLogRepositoryProvider),
  ),
);

// P-4.2
/// Sayfalı kullanıcı listesinin bir sayfası.
class UserPage {
  const UserPage({
    required this.users,
    required this.cursor,
    required this.hasMore,
  });

  final List<AppUser> users;

  /// Sonraki sayfanın nereden başlayacağını gösteren son kayıt.
  final DocumentSnapshot<Map<String, dynamic>>? cursor;
  final bool hasMore;
}

// P-14.3
/// Kullanıcı kaydının hangi görüntülerinin yayılacağına karar verir.
///
/// Kayıt ilk kez oluşturulurken gelen "yazma bekliyor" görüntüsü atlanır;
/// sunucu kaydı onayladığında gelen görüntü yayılır. Kayıt sunucuda bir kez
/// görüldükten sonraki değişiklikler (ör. profil düzenleme) beklemeden
/// yayılır, çünkü kayıt artık sunucuda vardır.
// BR-AUTH-09
class UserSnapshotFilter {
  bool _seenOnServer = false;

  bool shouldEmit({required bool exists, required bool hasPendingWrites}) {
    if (exists && !hasPendingWrites) _seenOnServer = true;
    final isCreationPending = exists && hasPendingWrites && !_seenOnServer;
    return !isCreationPending;
  }
}

class UserRepository {
  UserRepository(this._firestore, {AuditLogRepository? auditLogs})
    : _auditLogs = auditLogs ?? AuditLogRepository(_firestore);

  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogs;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(Collections.users);

  /// Yeni kullanıcının kaydını oluşturur. Kayıt her zaman üye rolüyle,
  /// salonsuz ve etkin olarak yazılır; başka değerle yazma isteğini Security
  /// Rules zaten reddeder.
  // BR-AUTH-01
  Future<void> createUser({
    required String uid,
    required String email,
    required String fullName,
  }) async {
    final name = fullName.trim();
    final user = AppUser(
      id: uid,
      email: AuthService.normalizeEmail(email), // BR-AUTH-02
      fullName: name,
      fullNameLower: Formatters.searchKey(name),
      role: UserRole.member,
      isActive: true,
    );
    try {
      await _users.doc(uid).set({
        ...user.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-4.1
  /// Kullanıcının profil alanlarını günceller. İsteğe bağlı alan null
  /// verilirse kayıttan silinir. Ad değiştiğinde arama alanı da güncellenir;
  /// kullanıcı antrenörse herkese görünen antrenör profilindeki ad da aynı
  /// toplu yazmada güncellenir, böylece iki kayıt birbirinden ayrışmaz.
  // BR-USR-08
  Future<void> updateProfile({
    required AppUser user,
    required String fullName,
    String? phone,
    DateTime? birthDate,
    Gender? gender,
    double? heightCm,
  }) async {
    final name = fullName.trim();
    final nameLower = Formatters.searchKey(name);
    try {
      final batch = _firestore.batch();
      batch.update(_users.doc(user.id), {
        'fullName': name,
        'fullNameLower': nameLower,
        'phone': phone ?? FieldValue.delete(),
        'birthDate': birthDate == null
            ? FieldValue.delete()
            : Timestamp.fromDate(birthDate),
        'gender': gender?.value ?? FieldValue.delete(),
        'heightCm': heightCm ?? FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (user.role == UserRole.trainer && name != user.fullName) {
        batch.update(
          _firestore.collection(Collections.trainerProfiles).doc(user.id),
          {
            'fullName': name,
            'fullNameLower': nameLower,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      }
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-4.2
  /// Kullanıcıları ada göre sıralı, sayfa sayfa getirir. [search] ada göre
  /// önek aramasıdır; [role] verilirse yalnızca o roldekiler gelir.
  Future<UserPage> fetchUsers({
    String search = '',
    UserRole? role,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConstants.pageSize,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _users;
      if (role != null) query = query.where('role', isEqualTo: role.value);
      final key = Formatters.searchKey(search);
      if (key.isNotEmpty) {
        // Firestore tam metin araması yapmaz; küçük harfli ad üzerinde önek
        // aralığı sorgulanır.
        query = query
            .where('fullNameLower', isGreaterThanOrEqualTo: key)
            .where('fullNameLower', isLessThan: '$key\uf8ff');
      }
      query = query.orderBy('fullNameLower');
      if (startAfter != null) query = query.startAfterDocument(startAfter);
      final snapshot = await query.limit(limit).get();
      return UserPage(
        users: [
          for (final doc in snapshot.docs) AppUser.fromMap(doc.id, doc.data()),
        ],
        cursor: snapshot.docs.isEmpty ? startAfter : snapshot.docs.last,
        hasMore: snapshot.docs.length == limit,
      );
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-5.3
  static const String pendingApplicationMessage =
      'Bekleyen salon başvurunuz varken bir salona katılamazsınız.';
  static const String gymNotAcceptingMessage =
      'Bu salon şu anda yeni üye kabul etmiyor.';

  /// Kullanıcıyı bir salona bağlar. Kullanıcının salonu olmamalı, salon
  /// etkin olmalı ve kullanıcının bekleyen salon başvurusu bulunmamalıdır.
  /// İlk iki koşulu Security Rules da uygular.
  // BR-GYM-04, BR-GYM-11
  Future<void> joinGym({required AppUser user, required String gymId}) async {
    if (user.gymId != null) {
      throw const ValidationFailure('Zaten bir salona bağlısınız.');
    }
    try {
      final application = await _firestore
          .collection(Collections.gymApplications)
          .doc(user.id)
          .get();
      if (application.data()?['status'] == ApplicationStatus.pending.value) {
        throw const ValidationFailure(pendingApplicationMessage);
      }
      final gym = await _firestore
          .collection(Collections.gyms)
          .doc(gymId)
          .get();
      if (gym.data()?['status'] != GymStatus.active.value) {
        throw const ValidationFailure(gymNotAcceptingMessage);
      }
      await _users.doc(user.id).update({
        'gymId': gymId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-4.3
  /// Verilen roldeki kullanıcı sayısı. Kayıtlar indirilmez; sayım sunucuda
  /// yapılır.
  Future<int> countByRole(UserRole role) async {
    try {
      final snapshot = await _users
          .where('role', isEqualTo: role.value)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-4.2
  /// Platform yöneticisinin rol değişikliği. Yalnızca izinli geçişler
  /// yapılır; değişiklik ve işlem kaydı aynı toplu yazmadadır.
  // BR-USR-02, BR-USR-09
  Future<void> changeRole({
    required AppUser actor,
    required AppUser target,
    required UserRole newRole,
  }) async {
    if (!allowedRoleTransitions(target.role).contains(newRole)) {
      throw const ValidationFailure('Bu rol değişikliği yapılamaz.');
    }
    try {
      final batch = _firestore.batch();
      batch.update(_users.doc(target.id), {
        'role': newRole.value,
        // Platform yöneticisi bir salona bağlı değildir (docs/06, Bölüm 3).
        if (newRole == UserRole.superAdmin) 'gymId': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: target.gymId,
        action: AuditAction.userRoleChanged,
        targetType: Collections.users,
        targetId: target.id,
        summary: '${target.fullName}: ${target.role.label} → ${newRole.label}',
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Hesabı pasifleştirir ya da etkinleştirir; işlem kaydıyla aynı toplu
  /// yazmada.
  // BR-USR-09
  Future<void> setActive({
    required AppUser actor,
    required AppUser target,
    required bool isActive,
  }) async {
    try {
      final batch = _firestore.batch();
      batch.update(_users.doc(target.id), {
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: target.gymId,
        action: isActive
            ? AuditAction.userActivated
            : AuditAction.userDeactivated,
        targetType: Collections.users,
        targetId: target.id,
        summary: isActive
            ? '${target.fullName} hesabı etkinleştirildi'
            : '${target.fullName} hesabı pasifleştirildi',
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-6.3
  /// Salonun üyelerini (rolü `member`) ada göre sıralı canlı dinler; en
  /// fazla [limit] kayıt okunur. [search] ada göre önek aramasıdır.
  Stream<List<AppUser>> watchGymMembers({
    required String gymId,
    String search = '',
    int limit = 500,
  }) {
    Query<Map<String, dynamic>> query = _users
        .where('gymId', isEqualTo: gymId)
        .where('role', isEqualTo: UserRole.member.value);
    final key = Formatters.searchKey(search);
    if (key.isNotEmpty) {
      query = query
          .where('fullNameLower', isGreaterThanOrEqualTo: key)
          .where('fullNameLower', isLessThan: '$key\uf8ff');
    }
    return query
        .orderBy('fullNameLower')
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              AppUser.fromMap(doc.id, doc.data()),
          ],
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  // P-7.4
  /// Kullanıcının kaydını bir kez okur; kayıt yoksa null döner. QR okutulunca
  /// üyeyi bulmak için kullanılır.
  Future<AppUser?> fetchUser(String uid) async {
    try {
      final snapshot = await _users.doc(uid).get();
      final data = snapshot.data();
      return data == null ? null : AppUser.fromMap(snapshot.id, data);
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Kullanıcının kaydını canlı dinler; kayıt yoksa null yayar. Rol, salon ya
  /// da etkinlik değiştiğinde yeni değer kendiliğinden gelir.
  ///
  /// P-14.3: yeni oluşturulan kayıt, sunucu onaylayana kadar yayılmaz.
  /// Firestore bir yazmayı sunucuya ulaşmadan önce yerel olarak bildirir;
  /// Security Rules ise her istekte kullanıcının sunucudaki kaydına bakar. Kayıt
  /// sunucuya ulaşmadan kullanıcı "hazır" sayılırsa o anda başlatılan okumalar
  /// (rol kaydı, bildirimler, duyurular) reddedilir.
  // BR-AUTH-09
  Stream<AppUser?> watchUser(String uid) {
    final filter = UserSnapshotFilter();
    return _users
        .doc(uid)
        .snapshots(includeMetadataChanges: true)
        .where(
          (snapshot) => filter.shouldEmit(
            exists: snapshot.exists,
            hasPendingWrites: snapshot.metadata.hasPendingWrites,
          ),
        )
        .map((snapshot) {
          final data = snapshot.data();
          return data == null ? null : AppUser.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  // P-13.1
  /// Kullanıcı sayısı; [role] verilirse yalnızca o roldekiler. Kayıtlar
  /// indirilmez; toplama sorgusu (count) kullanılır.
  Future<int> countUsers({UserRole? role}) async {
    try {
      final Query<Map<String, dynamic>> query = role == null
          ? _users
          : _users.where('role', isEqualTo: role.value);
      final snapshot = await query.count().get();
      return snapshot.count ?? 0;
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
