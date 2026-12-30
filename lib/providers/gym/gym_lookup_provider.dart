// P-4.2 – Kimliği bilinen bir salonun kaydı
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/gym.dart';
import '../../repositories/gym_repository.dart';

/// Kimliği verilen salonu canlı dinler; ayrıntı ekranlarında salonun adını
/// göstermek için kullanılır.
final gymByIdProvider = StreamProvider.family<Gym?, String>(
  (ref, gymId) => ref.watch(gymRepositoryProvider).watchGym(gymId),
);
