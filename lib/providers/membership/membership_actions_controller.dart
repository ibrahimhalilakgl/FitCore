// P-6.4 – Üyelik işlemleri
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/membership_package.dart';
import '../../repositories/membership_repository.dart';
import '../user/actor_mixin.dart';

final membershipActionsControllerProvider =
    AsyncNotifierProvider<MembershipActionsController, void>(
      MembershipActionsController.new,
    );

class MembershipActionsController extends AsyncNotifier<void>
    with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  /// Üyelik verir ya da yeniler.
  Future<bool> grant({
    required AppUser member,
    required MembershipPackage package,
    required DateTime startDate,
    required bool isRenewal,
    double? paymentAmount,
    PaymentMethod? paymentMethod,
    String? paymentNote,
  }) {
    // "Ödeme al" kapalıysa tutar verilmez; ödeme kaydı oluşmaz (BR-MBR-15).
    final PaymentInput? payment = paymentAmount == null || paymentMethod == null
        ? null
        : (amount: paymentAmount, method: paymentMethod, note: paymentNote);
    return runAsActor(
      (actor) => ref
          .read(membershipRepositoryProvider)
          .grantMembership(
            actor: actor,
            member: member,
            package: package,
            startDate: startDate,
            now: DateTime.now(),
            isRenewal: isRenewal,
            payment: payment,
          ),
    );
  }
}
