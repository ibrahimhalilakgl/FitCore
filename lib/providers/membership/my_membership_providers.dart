// P-6.7 – Üyenin kendi üyelikleri ve ödemeleri
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/membership.dart';
import '../../models/payment.dart';
import '../../repositories/membership_repository.dart';
import '../../repositories/payment_repository.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; kullanıcı bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının kimliği: (bilgi geldi mi, kimlik).
(bool, String?) _watchUserId(Ref ref) => ref.watch(
  currentUserProvider.select((user) => (user.hasValue, user.value?.id)),
);

/// Oturumdaki üyenin bütün üyelik kayıtları, yeniden eskiye.
final myMembershipsProvider = StreamProvider.autoDispose<List<Membership>>((
  ref,
) {
  final (isKnown, userId) = _watchUserId(ref);
  if (!isKnown) return _pending();
  if (userId == null) return Stream.value(const []);
  return ref.watch(membershipRepositoryProvider).watchOwnMemberships(userId);
});

/// Oturumdaki üyenin ödemeleri, yeniden eskiye.
final myPaymentsProvider = StreamProvider.autoDispose<List<Payment>>((ref) {
  final (isKnown, userId) = _watchUserId(ref);
  if (!isKnown) return _pending();
  if (userId == null) return Stream.value(const []);
  return ref
      .watch(paymentRepositoryProvider)
      .watchMemberPayments(memberId: userId);
});
