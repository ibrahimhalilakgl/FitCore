// P-4.1 – Profil güncelleme denetleyicisi
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure_mapper.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../repositories/user_repository.dart';

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, void>(ProfileController.new);

class ProfileController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> save({
    required AppUser user,
    required String fullName,
    String? phone,
    DateTime? birthDate,
    Gender? gender,
    double? heightCm,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(userRepositoryProvider)
          .updateProfile(
            user: user,
            fullName: fullName,
            phone: phone,
            birthDate: birthDate,
            gender: gender,
            heightCm: heightCm,
          );
      if (ref.mounted) state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      if (ref.mounted) state = AsyncError(mapFailure(error), stackTrace);
      return false;
    }
  }
}
