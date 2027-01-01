// P-10.1 – `supplements` koleksiyonunun veri erişimi
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/collections.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../models/app_user.dart';
import '../models/supplement.dart';
import '../services/firebase_providers.dart';

final supplementRepositoryProvider = Provider<SupplementRepository>(
  (ref) => SupplementRepository(ref.watch(firestoreProvider)),
);

class SupplementRepository {
  SupplementRepository(this._firestore, {AssetBundle? assets})
    : _assets = assets ?? rootBundle;

  /// Ortak takviye kataloğunun örnek verisi (docs/04, Bölüm 8).
  static const String seedAsset = 'assets/seed/supplements.json';

  final FirebaseFirestore _firestore;
  final AssetBundle _assets;

  CollectionReference<Map<String, dynamic>> get _supplements =>
      _firestore.collection(Collections.supplements);

  /// Kullanıcının görebildiği katalog: ortak ("global") kayıtlar ve [gymId]
  /// salonunun kayıtları, ada göre sıralı; canlı dinlenir. Egzersiz
  /// kataloğuyla aynı biçimde tek sorguyla okunur.
  // BR-SUP-01
  Stream<List<Supplement>> watchCatalog({String? gymId}) {
    return _supplements
        .where('gymId', whereIn: [AppConstants.globalGymId, ?gymId])
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              Supplement.fromMap(doc.id, doc.data()),
          ]..sort((a, b) => a.nameLower.compareTo(b.nameLower)),
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Yeni takviye ekler. Kaydın `gymId` alanı ortak katalog için "global",
  /// salona özel kayıt için salon kimliğidir.
  Future<void> addSupplement({
    required AppUser actor,
    required Supplement supplement,
  }) async {
    try {
      await _supplements.add({
        ..._writable(supplement),
        'gymId': supplement.gymId,
        'createdBy': actor.id,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Takviyeyi günceller. Takviye silinmez; seçilmesin isteniyorsa
  /// pasifleştirilir. Kaydın hangi kataloğa ait olduğu değişmez.
  // BR-SUP-01
  Future<void> updateSupplement(Supplement supplement) async {
    try {
      await _supplements.doc(supplement.id).update({
        ..._writable(supplement),
        if (_text(supplement.description) == null)
          'description': FieldValue.delete(),
        if (_text(supplement.warnings) == null) 'warnings': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  static String? _text(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  /// Formdan yazılan alanlar; `gymId` ve `createdBy` burada yer almaz.
  static Map<String, dynamic> _writable(Supplement supplement) {
    final name = supplement.name.trim();
    return {
      'name': name,
      'nameLower': Formatters.searchKey(name),
      'category': supplement.category.value,
      'description': ?_text(supplement.description),
      'defaultDosage': supplement.defaultDosage.trim(),
      'warnings': ?_text(supplement.warnings),
      'isActive': supplement.isActive,
    };
  }

  /// Ortak katalogda en az bir takviye var mı.
  Future<bool> hasGlobalRecords() async {
    try {
      final snapshot = await _supplements
          .where('gymId', isEqualTo: AppConstants.globalGymId)
          .limit(1)
          .get();
      return snapshot.docs.isNotEmpty;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Örnek takviye kataloğunu ortak ("global") kayıtlar olarak tek toplu
  /// yazmayla yükler; yüklenen kayıt sayısını döndürür.
  Future<int> seedSampleCatalog({required AppUser actor}) async {
    try {
      final records = (jsonDecode(
        await _assets.loadString(seedAsset),
      ) as List<dynamic>).cast<Map<String, dynamic>>();
      final batch = _firestore.batch();
      for (final record in records) {
        batch.set(_supplements.doc(), {
          ...record,
          'gymId': AppConstants.globalGymId,
          'createdBy': actor.id,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      return records.length;
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
