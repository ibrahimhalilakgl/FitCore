// P-3.6 – İlk kurulum: varsayılan rollerin yüklenmesi
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure_mapper.dart';
import '../../repositories/role_repository.dart';

final setupControllerProvider = AsyncNotifierProvider<SetupController, void>(
  SetupController.new,
);

class SetupController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Dört rolü varsayılan yetkileriyle yükler. Security Rules buna yalnızca
  /// platform yöneticisi için izin verir.
  // BR-AUTH-07
  Future<bool> seedDefaultRoles() async {
    state = const AsyncLoading();
    try {
      await ref.read(roleRepositoryProvider).seedDefaultRoles();
      if (ref.mounted) state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      if (ref.mounted) state = AsyncError(mapFailure(error), stackTrace);
      return false;
    }
  }
}
