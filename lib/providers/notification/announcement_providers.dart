// P-12.3 – Duyurular: listeleme, hedef kitle süzmesi ve işlemler
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/announcement_utils.dart';
import '../../models/announcement.dart';
import '../../models/enums.dart';
import '../../repositories/announcement_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Kullanıcının salonunun ve sistemin duyuruları; süzülmemiş hâli. Sabitleme
/// sınırı bu listeden hesaplanır.
final announcementsProvider = StreamProvider.autoDispose<List<Announcement>>((
  ref,
) {
  final (isKnown, gymId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
  );
  if (!isKnown) return Stream<List<Announcement>>.multi((_) {});
  return ref
      .watch(announcementRepositoryProvider)
      .watchAnnouncements(gymId: gymId);
});

/// Kullanıcının göreceği duyurular: hedef kitleye göre süzülmüş.
// BR-NTF-09
final visibleAnnouncementsProvider =
    Provider.autoDispose<AsyncValue<List<Announcement>>>((ref) {
      final role = ref.watch(
        currentUserProvider.select((user) => user.value?.role),
      );
      final permissions = ref.watch(permissionsProvider);
      return ref
          .watch(announcementsProvider)
          .whenData(
            (items) => AnnouncementUtils.visibleTo(
              items,
              role: role,
              permissions: permissions,
            ),
          );
    });

final announcementControllerProvider =
    AsyncNotifierProvider<AnnouncementController, void>(
      AnnouncementController.new,
    );

class AnnouncementController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  AnnouncementRepository get _repository =>
      ref.read(announcementRepositoryProvider);

  /// Yeni duyuru yayınlar ([existing] null) ya da var olanı günceller.
  Future<bool> save({
    required Announcement? existing,
    required String title,
    required String body,
    required Audience audience,
    required bool isPinned,
  }) {
    return runAsActor((actor) {
      if (existing == null) {
        return _repository.addAnnouncement(
          actor: actor,
          title: title,
          body: body,
          audience: audience,
          isPinned: isPinned,
          now: DateTime.now(),
        );
      }
      return _repository.updateAnnouncement(
        announcement: existing,
        title: title,
        body: body,
        audience: audience,
        isPinned: isPinned,
      );
    });
  }

  Future<bool> delete(String announcementId) =>
      runAsActor((_) => _repository.deleteAnnouncement(announcementId));
}
