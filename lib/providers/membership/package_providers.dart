// P-6.2 – Paketler
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../models/membership_package.dart';
import '../../repositories/membership_package_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; salon bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının salonunun bütün paketleri; canlı dinlenir.
final gymPackagesProvider = StreamProvider<List<MembershipPackage>>((ref) {
  final (isKnown, gymId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
  );
  if (!isKnown) return _pending();
  if (gymId == null) return Stream.value(const []);
  return ref.watch(membershipPackageRepositoryProvider).watchPackages(gymId);
});

/// Kimliği verilen salonun etkin paketleri (S12 Salon detayı).
final activePackagesOfGymProvider = StreamProvider.autoDispose
    .family<List<MembershipPackage>, String>(
      (ref, gymId) => ref
          .watch(membershipPackageRepositoryProvider)
          .watchActivePackages(gymId),
    );

final packagesControllerProvider =
    AsyncNotifierProvider<PackagesController, void>(PackagesController.new);

class PackagesController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  /// [existing] verilirse paket güncellenir, verilmezse yeni paket eklenir.
  Future<bool> save({
    required String name,
    required int durationDays,
    required double price,
    required bool isActive,
    String? description,
    MembershipPackage? existing,
  }) {
    return runAsActor((actor) {
      final repository = ref.read(membershipPackageRepositoryProvider);
      if (existing != null) {
        return repository.updatePackage(
          MembershipPackage(
            id: existing.id,
            gymId: existing.gymId,
            name: name,
            description: description,
            durationDays: durationDays,
            price: price,
            isActive: isActive,
          ),
        );
      }
      final gymId = actor.gymId;
      if (gymId == null) {
        throw const ValidationFailure('Bir salona bağlı değilsiniz.');
      }
      return repository.addPackage(
        gymId: gymId,
        name: name,
        description: description,
        durationDays: durationDays,
        price: price,
        isActive: isActive,
      );
    });
  }
}
