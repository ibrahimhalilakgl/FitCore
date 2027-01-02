// P-12.2 – S06 Bildirimler ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../models/app_notification.dart';
import '../../models/enums.dart';
import '../../providers/notification/notification_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/secondary_button.dart';

/// Bildirim türünün simgesi.
IconData notificationIcon(NotificationType type) {
  return switch (type) {
    NotificationType.gymApplicationResult => Icons.storefront_outlined,
    NotificationType.membershipGranted => Icons.card_membership,
    NotificationType.membershipFrozen => Icons.pause_circle_outline,
    NotificationType.membershipCancelled => Icons.cancel_outlined,
    NotificationType.membershipExpiring => Icons.hourglass_bottom,
    NotificationType.trainerAssigned => Icons.sports,
    NotificationType.appointmentRequested => Icons.event_outlined,
    NotificationType.appointmentApproved => Icons.event_available,
    NotificationType.appointmentRejected => Icons.event_busy,
    NotificationType.appointmentCancelled => Icons.event_busy,
    NotificationType.programAssigned => Icons.fitness_center,
    NotificationType.supplementPlanAssigned => Icons.medication_outlined,
    NotificationType.reviewReceived => Icons.star_outline,
    NotificationType.system => Icons.notifications_outlined,
  };
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  static const String markAllLabel = 'Tümünü okundu yap';

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _limit = AppConstants.pageSize;

  /// Yana kaydırılarak silinen bildirimler. Silme isteği sürerken satır
  /// listeden hemen kalkar; canlı veri ardından aynı sonucu getirir.
  final Set<String> _removed = {};

  Future<void> _delete(AppNotification notification) async {
    setState(() => _removed.add(notification.id));
    final ok = await ref
        .read(notificationControllerProvider.notifier)
        .delete(notification.id);
    // Silinemediyse satır geri gelir; hata aşağıdaki dinleyicide gösterilir.
    if (!ok && mounted) setState(() => _removed.remove(notification.id));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(notificationControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final controller = ref.read(notificationControllerProvider.notifier);
    final unread = ref.watch(unreadNotificationCountProvider).value ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(Routes.notifications.title),
        actions: [
          TextButton(
            // Okunmamış bildirim yokken etkin değildir.
            onPressed: unread == 0 ? null : controller.markAllRead,
            child: const Text(NotificationsScreen.markAllLabel),
          ),
        ],
      ),
      body: SafeArea(
        child: AsyncValueView<List<AppNotification>>(
          value: ref.watch(myNotificationsProvider(_limit)),
          onRetry: () => ref.invalidate(myNotificationsProvider(_limit)),
          isEmpty: (items) => items.every((n) => _removed.contains(n.id)),
          empty: const EmptyState(
            icon: Icons.notifications_none,
            title: 'Bildiriminiz yok',
          ),
          builder: (items) => ListView(
            children: [
              for (final notification in items)
                if (!_removed.contains(notification.id))
                  Dismissible(
                    key: ValueKey(notification.id),
                    background: const _DeleteBackground(
                      alignment: Alignment.centerLeft,
                    ),
                    secondaryBackground: const _DeleteBackground(
                      alignment: Alignment.centerRight,
                    ),
                    onDismissed: (_) => _delete(notification),
                    child: NotificationTile(
                      notification: notification,
                      // Dokununca okundu olur (BR-NTF-04).
                      onTap: () => controller.markRead(notification),
                    ),
                  ),
              // Sınır kadar kayıt geldiyse devamı olabilir.
              if (items.length >= _limit)
                Padding(
                  padding: const EdgeInsets.all(Spacing.screen),
                  child: SecondaryButton(
                    label: 'Daha fazla göster',
                    onPressed: () =>
                        setState(() => _limit += AppConstants.pageSize),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satır yana kaydırılırken arkasında görünen silme alanı.
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      color: colors.errorContainer,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.xl),
      child: Icon(
        Icons.delete_outline,
        color: colors.onErrorContainer,
        semanticLabel: 'Sil',
      ),
    );
  }
}

/// Bildirim satırı: türe özgü simge, başlık, metin ve göreli zaman. Okunmamış
/// bildirim kalın yazıyla ve nokta işaretiyle gösterilir.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isUnread = !notification.isRead;
    final createdAt = notification.createdAt;
    return ListTile(
      onTap: onTap,
      leading: Icon(
        notificationIcon(notification.type),
        color: isUnread ? colors.primary : colors.onSurfaceVariant,
      ),
      title: Text(
        notification.title,
        style: TextStyle(
          fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(notification.body),
          if (createdAt != null)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Text(
                AppDateUtils.relative(createdAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
      // Durum yalnızca renkle verilmez: nokta ekran okuyucuya "Okunmamış"
      // olarak okunur, başlık da kalındır (docs/05, Bölüm 11).
      trailing: isUnread
          ? Semantics(
              label: 'Okunmamış',
              child: Container(
                key: const ValueKey('unread-dot'),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}
