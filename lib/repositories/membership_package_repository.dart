// P-6.2 – `membership_packages` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../models/membership_package.dart';
import '../services/firebase_providers.dart';

final membershipPackageRepositoryProvider =
    Provider<MembershipPackageRepository>(
      (ref) => MembershipPackageRepository(ref.watch(firestoreProvider)),
    );

class MembershipPackageRepository {
  MembershipPackageRepository(this._firestore);

  static const String duplicateNameMessage =
      'Bu adla etkin bir paket zaten var.';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _packages =>
      _firestore.collection(Collections.membershipPackages);

  /// Salonun bütün paketlerini canlı dinler: etkin olanlar üstte, sonra ada
  /// göre sıralı.
  Stream<List<MembershipPackage>> watchPackages(String gymId) {
    return _packages
        .where('gymId', isEqualTo: gymId)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              MembershipPackage.fromMap(doc.id, doc.data()),
          ]..sort(_compare),
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Salonun yalnızca etkin paketleri; yeni satışta ve salon detayında
  /// bunlar gösterilir.
  // BR-MBR-01
  Stream<List<MembershipPackage>> watchActivePackages(String gymId) {
    return watchPackages(gymId).map(
      (packages) => [
        for (final package in packages)
          if (package.isActive) package,
      ],
    );
  }

  static int _compare(MembershipPackage a, MembershipPackage b) {
    if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
    return Formatters.searchKey(a.name).compareTo(Formatters.searchKey(b.name));
  }

  Future<void> addPackage({
    required String gymId,
    required String name,
    required int durationDays,
    required double price,
    String? description,
    bool isActive = true,
  }) async {
    try {
      if (isActive) await _ensureUniqueName(gymId: gymId, name: name);
      final text = description?.trim() ?? '';
      await _packages.add({
        'gymId': gymId,
        'name': name.trim(),
        if (text.isNotEmpty) 'description': text,
        'durationDays': durationDays,
        'price': price,
        'isActive': isActive,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Paketi günceller. Paket silinmez; satışı durdurmak için pasifleştirilir.
  /// Değişiklik satılmış üyelikleri etkilemez, çünkü üyelik paketin adını,
  /// süresini ve fiyatını kopyalar.
  // BR-MBR-01
  Future<void> updatePackage(MembershipPackage package) async {
    try {
      if (package.isActive) {
        await _ensureUniqueName(
          gymId: package.gymId,
          name: package.name,
          exceptId: package.id,
        );
      }
      final text = package.description?.trim() ?? '';
      await _packages.doc(package.id).update({
        'name': package.name.trim(),
        'description': text.isEmpty ? FieldValue.delete() : text,
        'durationDays': package.durationDays,
        'price': package.price,
        'isActive': package.isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Aynı salonda aynı adla iki etkin paket olamaz. Ad karşılaştırması
  /// büyük-küçük harfe ve baştaki-sondaki boşluğa bakmaz.
  // BR-MBR-02
  Future<void> _ensureUniqueName({
    required String gymId,
    required String name,
    String? exceptId,
  }) async {
    final key = Formatters.searchKey(name);
    final snapshot = await _packages.where('gymId', isEqualTo: gymId).get();
    final isTaken = snapshot.docs.any(
      (doc) =>
          doc.id != exceptId &&
          doc.data()['isActive'] == true &&
          Formatters.searchKey('${doc.data()['name'] ?? ''}') == key,
    );
    if (isTaken) throw const ValidationFailure(duplicateNameMessage);
  }
}
