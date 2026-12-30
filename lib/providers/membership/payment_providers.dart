// P-6.6 – Ödemeler
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/payment.dart';
import '../../repositories/payment_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; salon bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Salon yöneticisinin gördüğü: bir üyenin bu salondaki ödemeleri, yeniden
/// eskiye.
final memberPaymentsProvider = StreamProvider.autoDispose
    .family<List<Payment>, String>((ref, memberId) {
      final (isKnown, gymId) = ref.watch(
        currentUserProvider.select(
          (user) => (user.hasValue, user.value?.gymId),
        ),
      );
      if (!isKnown) return _pending();
      if (gymId == null) return Stream.value(const []);
      return ref
          .watch(paymentRepositoryProvider)
          .watchMemberPayments(memberId: memberId, gymId: gymId);
    });

final paymentsControllerProvider =
    AsyncNotifierProvider<PaymentsController, void>(PaymentsController.new);

class PaymentsController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> add({
    required AppUser member,
    required PaymentType type,
    required double amount,
    required PaymentMethod method,
    String? note,
  }) {
    return runAsActor(
      (actor) => ref
          .read(paymentRepositoryProvider)
          .addPayment(
            actor: actor,
            member: member,
            type: type,
            amount: amount,
            method: method,
            note: note,
            now: DateTime.now(),
          ),
    );
  }

  Future<bool> voidPayment(Payment payment, String reason) {
    return runAsActor(
      (actor) => ref
          .read(paymentRepositoryProvider)
          .voidPayment(
            actor: actor,
            payment: payment,
            reason: reason,
            now: DateTime.now(),
          ),
    );
  }
}
