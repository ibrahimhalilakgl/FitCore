// P-6.4, P-6.5 – Üyelik işlemleri
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/membership_package.dart';
import '../../repositories/membership_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

final membershipActionsControllerProvider =
    AsyncNotifierProvider<MembershipActionsController, void>(
      MembershipActionsController.new,
    );

class MembershipActionsController extends AsyncNotifier<void>
    with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
    // Dondurma hakkı salon ayarından okunur; işlem anında hazır olması için
    // salon kaydı da dinlenir.
    ref.listen(currentGymProvider, (_, _) {});
  }

  // P-6.5
  /// Salonun dondurma hakkı (gün).
  int _freezeMaxDays() {
    final gym = ref.read(currentGymProvider).value;
    if (gym == null) {
      throw const ValidationFailure('Salon bilgisi alınamadı.');
    }
    return gym.settings.freezeMaxDays;
  }

  Future<bool> freeze(String membershipId) {
    return runAsActor(
      (actor) => ref
          .read(membershipRepositoryProvider)
          .freeze(
            actor: actor,
            membershipId: membershipId,
            freezeMaxDays: _freezeMaxDays(),
            now: DateTime.now(),
          ),
    );
  }

  Future<bool> resume(String membershipId) {
    return runAsActor(
      (actor) => ref
          .read(membershipRepositoryProvider)
          .resume(
            actor: actor,
            membershipId: membershipId,
            freezeMaxDays: _freezeMaxDays(),
            now: DateTime.now(),
          ),
    );
  }

  Future<bool> cancel(String membershipId, String reason) {
    return runAsActor(
      (actor) => ref
          .read(membershipRepositoryProvider)
          .cancel(
            actor: actor,
            membershipId: membershipId,
            reason: reason,
            now: DateTime.now(),
          ),
    );
  }

  Future<bool> sendReminder(String membershipId) {
    return runAsActor(
      (actor) => ref
          .read(membershipRepositoryProvider)
          .sendReminder(
            actor: actor,
            membershipId: membershipId,
            now: DateTime.now(),
          ),
    );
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
