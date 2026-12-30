// P-4.3 – İşlemi yapan kullanıcıya güvenli erişim
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../core/errors/failure_mapper.dart';
import '../../models/app_user.dart';
import 'user_providers.dart';

/// İşlem denetleyicilerinin ortak davranışı: işlemi yapan kullanıcıyı
/// (işlem kaydına ve bildirimlere yazılır) bulur, işlemi çalıştırır ve sonucu
/// `AsyncValue<void>` olarak yayar.
///
/// Riverpod, dinleyeni olmayan provider'ın akışını duraklatır. Bu yüzden
/// denetleyici, kullanıcı kaydını kendisi dinler; böylece ekran kullanıcı
/// kaydını izlemese bile işlem anında kayıt hazırdır.
mixin ActorActions on AsyncNotifier<void> {
  /// Denetleyicinin `build` metodunda çağrılır.
  void keepActorAlive() {
    ref.listen(currentUserProvider, (_, _) {});
  }

  /// [action] işlemini oturumdaki kullanıcıyla çalıştırır. Başarılıysa true
  /// döner; değilse durum hatayı (bir [AppFailure]) taşır ve false döner.
  Future<bool> runAsActor(Future<void> Function(AppUser actor) action) async {
    state = const AsyncLoading();
    try {
      final actor = ref.read(currentUserProvider).value;
      if (actor == null) {
        // Sessizce vazgeçilmez; kullanıcı neden olmadığını görmelidir.
        throw const AuthFailure(
          'Oturum bilgisi alınamadı. Yeniden giriş yapın.',
        );
      }
      await action(actor);
      if (ref.mounted) state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      if (ref.mounted) state = AsyncError(mapFailure(error), stackTrace);
      return false;
    }
  }
}
