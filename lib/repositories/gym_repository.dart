// P-3.1 – `gyms` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/failure_mapper.dart';
import '../models/gym.dart';
import '../services/firebase_providers.dart';

final gymRepositoryProvider = Provider<GymRepository>(
  (ref) => GymRepository(ref.watch(firestoreProvider)),
);

class GymRepository {
  GymRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _gyms =>
      _firestore.collection(Collections.gyms);

  /// Salon kaydını canlı dinler; kayıt yoksa null yayar. Tema rengi ve salon
  /// ayarları bu kayıttan geldiği için değişiklik anında yansır.
  Stream<Gym?> watchGym(String gymId) {
    return _gyms
        .doc(gymId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null ? null : Gym.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }
}
