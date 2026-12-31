// P-8.3 – Antrenör listesi ve boş saatler
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/membership_utils.dart';
import '../../models/membership.dart';
import '../../repositories/appointment_repository.dart';
import '../membership/my_membership_providers.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; salon bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Bir antrenörün bir gündeki dolu saatlerini isteyen anahtar. [day] günün
/// ilk anıdır.
typedef TrainerDay = ({String trainerId, DateTime day});

/// Antrenörün seçilen gündeki dolu saat anahtarları; canlı dinlenir. Başka
/// bir üye o saati alınca liste kendiliğinden güncellenir.
final takenSlotKeysProvider = StreamProvider.autoDispose
    .family<Set<String>, TrainerDay>((ref, request) {
      final (isKnown, gymId) = ref.watch(
        currentUserProvider.select(
          (user) => (user.hasValue, user.value?.gymId),
        ),
      );
      if (!isKnown) return _pending();
      if (gymId == null) return Stream.value(const {});
      final day = request.day;
      return ref
          .watch(appointmentRepositoryProvider)
          .watchTakenSlotKeys(
            gymId: gymId,
            trainerId: request.trainerId,
            from: day,
            to: DateTime(day.year, day.month, day.day + 1),
          );
    });

/// Oturumdaki üyenin şu anda geçerli üyeliği; yoksa null (BR-MBR-07).
final myValidMembershipProvider = Provider.autoDispose<AsyncValue<Membership?>>(
  (ref) => ref.watch(myMembershipsProvider).whenData((memberships) {
    final now = DateTime.now();
    for (final membership in memberships) {
      if (MembershipUtils.isCurrentlyValid(membership, now)) return membership;
    }
    return null;
  }),
);
