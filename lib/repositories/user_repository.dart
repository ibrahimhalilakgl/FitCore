// P-3.1, P-4.1 – `users` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../services/auth_service.dart';
import '../services/firebase_providers.dart';

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.watch(firestoreProvider)),
);

class UserRepository {
  UserRepository(this._firestore);

  final FirebaseFirestore _firestore;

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

  /// Kullanıcının kaydını canlı dinler; kayıt yoksa null yayar. Rol, salon ya
  /// da etkinlik değiştiğinde yeni değer kendiliğinden gelir.
  Stream<AppUser?> watchUser(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null ? null : AppUser.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }
}
