// P-9.1, P-10.1 – `exercises` koleksiyonunun veri erişimi
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../models/app_user.dart';
import '../models/exercise.dart';
import '../services/firebase_providers.dart';

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => ExerciseRepository(ref.watch(firestoreProvider)),
);

class ExerciseRepository {
  ExerciseRepository(this._firestore, {AssetBundle? assets})
    : _assets = assets ?? rootBundle;

  /// Ortak egzersiz kataloğunun örnek verisi (docs/04, Bölüm 8).
  static const String seedAsset = 'assets/seed/exercises.json';
  static const String alreadySeededMessage = 'Ortak katalog zaten yüklü.';

  final FirebaseFirestore _firestore;
  final AssetBundle _assets;

  CollectionReference<Map<String, dynamic>> get _exercises =>
      _firestore.collection(Collections.exercises);

  /// Kullanıcının görebildiği katalog: ortak ("global") kayıtlar ve
  /// [gymId] salonunun kayıtları, ada göre sıralı; canlı dinlenir. Başka
  /// salonun kayıtları sorguya girmez (BR-WRK-01).
  ///
  /// İki kaynak tek sorguyla okunur (`gymId in [global, salon]`); Security
  /// Rules bu sorguya izin verir, listeye başka bir salon eklenirse reddeder.
  // BR-WRK-01
  Stream<List<Exercise>> watchCatalog({String? gymId}) {
    return _exercises
        .where('gymId', whereIn: [AppConstants.globalGymId, ?gymId])
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              Exercise.fromMap(doc.id, doc.data()),
          ]..sort((a, b) => a.nameLower.compareTo(b.nameLower)),
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Yeni egzersiz ekler. [gymId] ortak katalog için "global", salona özel
  /// kayıt için salon kimliğidir.
  Future<void> addExercise({
    required AppUser actor,
    required Exercise exercise,
  }) async {
    try {
      await _exercises.add({
        ..._writable(exercise),
        'gymId': exercise.gymId,
        'createdBy': actor.id,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Egzersizi günceller. Egzersiz silinmez; seçilmesin isteniyorsa
  /// pasifleştirilir. Kaydın hangi kataloğa ait olduğu (`gymId`) değişmez.
  // BR-WRK-02
  Future<void> updateExercise(Exercise exercise) async {
    try {
      await _exercises.doc(exercise.id).update({
        ..._writable(exercise),
        if (_text(exercise.description) == null)
          'description': FieldValue.delete(),
        if (_text(exercise.videoUrl) == null) 'videoUrl': FieldValue.delete(),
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
  static Map<String, dynamic> _writable(Exercise exercise) {
    final name = exercise.name.trim();
    return {
      'name': name,
      'nameLower': Formatters.searchKey(name),
      'muscleGroup': exercise.muscleGroup.value,
      'equipment': exercise.equipment.value,
      'difficulty': exercise.difficulty.value,
      'description': ?_text(exercise.description),
      'videoUrl': ?_text(exercise.videoUrl),
      'isActive': exercise.isActive,
    };
  }

  // P-10.1
  /// Ortak katalogda en az bir egzersiz var mı.
  Future<bool> hasGlobalRecords() async {
    try {
      final snapshot = await _exercises
          .where('gymId', isEqualTo: AppConstants.globalGymId)
          .limit(1)
          .get();
      return snapshot.docs.isNotEmpty;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Örnek egzersiz kataloğunu ortak ("global") kayıtlar olarak yükler;
  /// yüklenen kayıt sayısını döndürür. Tek toplu yazmadır. Ortak katalogda
  /// kayıt varsa yükleme yapılmaz.
  Future<int> seedSampleCatalog({required AppUser actor}) async {
    try {
      final existing = await _exercises
          .where('gymId', isEqualTo: AppConstants.globalGymId)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        throw const ValidationFailure(alreadySeededMessage);
      }
      final records = (jsonDecode(
        await _assets.loadString(seedAsset),
      ) as List<dynamic>).cast<Map<String, dynamic>>();
      final batch = _firestore.batch();
      for (final record in records) {
        batch.set(_exercises.doc(), {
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
