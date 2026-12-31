// P-7.2 – Giriş-çıkış kayıtları
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/gym_visit.dart';
import '../../repositories/gym_visit_repository.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; salon bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Salon yöneticisinin üye detayında gördüğü: üyenin son 10 giriş-çıkış kaydı.
final memberRecentVisitsProvider = StreamProvider.autoDispose
    .family<List<GymVisit>, String>((ref, memberId) {
      final (isKnown, gymId) = ref.watch(
        currentUserProvider.select(
          (user) => (user.hasValue, user.value?.gymId),
        ),
      );
      if (!isKnown) return _pending();
      if (gymId == null) return Stream.value(const []);
      return ref
          .watch(gymVisitRepositoryProvider)
          .watchRecentMemberVisits(gymId: gymId, memberId: memberId);
    });
