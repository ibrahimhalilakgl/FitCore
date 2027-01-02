// P-12.2 – Bildirimler: listeleme, okunmamış sayısı ve işlemler
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_notification.dart';
import '../../repositories/notification_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Kullanıcı kaydı gelene kadar bekleyen (yükleniyor) akış.
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının bildirimleri, yeniden eskiye; en fazla verilen
/// sayıda kayıt. Ekran "daha fazla" istendikçe sayıyı büyütür.
final myNotificationsProvider = StreamProvider.autoDispose
    .family<List<AppNotification>, int>((ref, limit) {
      final (isKnown, userId) = ref.watch(
        currentUserProvider.select((user) => (user.hasValue, user.value?.id)),
      );
      if (!isKnown) return _pending();
      if (userId == null) return Stream.value(const []);
      return ref
          .watch(notificationRepositoryProvider)
          .watchNotifications(userId: userId, limit: limit);
    });

/// Oturumdaki kullanıcının okunmamış bildirim sayısı; canlı.
// BR-NTF-06
final unreadNotificationCountProvider = StreamProvider.autoDispose<int>((ref) {
  final (isKnown, userId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.id)),
  );
  if (!isKnown) return _pending();
  if (userId == null) return Stream.value(0);
  return ref.watch(notificationRepositoryProvider).watchUnreadCount(userId);
});

final notificationControllerProvider =
    AsyncNotifierProvider<NotificationController, void>(
      NotificationController.new,
    );

class NotificationController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  NotificationRepository get _repository =>
      ref.read(notificationRepositoryProvider);

  /// Bildirimi okundu yapar; zaten okunmuşsa yazma yapılmaz.
  Future<bool> markRead(AppNotification notification) async {
    if (notification.isRead) return true;
    return runAsActor((_) => _repository.markRead(notification.id));
  }

  // BR-NTF-05
  Future<bool> markAllRead() =>
      runAsActor((actor) => _repository.markAllRead(actor.id));

  Future<bool> delete(String notificationId) =>
      runAsActor((_) => _repository.delete(notificationId));
}
