// P-12.2 – Okunmamış bildirim sayısını gösteren zil düğmesi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/router/route_names.dart';
import '../providers/notification/notification_providers.dart';

/// Üst çubuktaki zil. Okunmamış bildirim sayısını rozet olarak gösterir ve
/// Bildirimler ekranını (S06) açar. Sayı canlı dinlenir (BR-NTF-06).
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  /// Rozette yazan metin: 99'dan büyük sayı "99+" olarak gösterilir.
  static String badgeText(int count) => count > 99 ? '99+' : '$count';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sayı okunamazsa rozet gösterilmez; zil yine çalışır.
    final count = ref.watch(unreadNotificationCountProvider).value ?? 0;
    return IconButton(
      tooltip: count == 0 ? 'Bildirimler' : 'Bildirimler: $count okunmamış',
      onPressed: () => context.push(Routes.notifications.location()),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(badgeText(count)),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
