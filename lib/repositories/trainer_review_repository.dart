// P-13.1 – `trainer_reviews` koleksiyonunun veri erişimi (yalnızca okuma)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/failure_mapper.dart';
import '../models/trainer_review.dart';
import '../services/firebase_providers.dart';

final trainerReviewRepositoryProvider = Provider<TrainerReviewRepository>(
  (ref) => TrainerReviewRepository(ref.watch(firestoreProvider)),
);

/// Antrenörün puan özeti: ortalama ve değerlendirme sayısı.
typedef RatingSummary = ({double average, int count});

class TrainerReviewRepository {
  TrainerReviewRepository(this._firestore);

  final FirebaseFirestore _firestore;

  /// Antrenörün değerlendirmelerinin ortalaması ve sayısı; değerlendirme
  /// yoksa sayı 0'dır. Sorgu salonu da içerir: Security Rules değerlendirmeyi
  /// yalnızca aynı salondaki kullanıcıya okutur.
  Future<RatingSummary> fetchRatingSummary({
    required String gymId,
    required String trainerId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(Collections.trainerReviews)
          .where('gymId', isEqualTo: gymId)
          .where('trainerId', isEqualTo: trainerId)
          .get();
      final ratings = [
        for (final doc in snapshot.docs)
          TrainerReview.fromMap(doc.id, doc.data()).rating,
      ];
      if (ratings.isEmpty) return (average: 0.0, count: 0);
      final total = ratings.fold<int>(0, (total, rating) => total + rating);
      return (average: total / ratings.length, count: ratings.length);
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
