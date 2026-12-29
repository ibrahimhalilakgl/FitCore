// P-1.5, P-3.2 – Yetkiye göre içerik gösteren bileşen
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/user/user_providers.dart';

/// İçeriğini yalnızca kullanıcıda [permission] yetkisi varsa gösterir; yoksa
/// hiçbir şey göstermez. İşlem düğmeleri bununla sarılır. Aynı kural
/// `firestore.rules` içinde de uygulanır; bu bileşen yalnızca arayüzü
/// sadeleştirir, güvenliği sağlamaz.
class PermissionGate extends ConsumerWidget {
  const PermissionGate({
    super.key,
    required this.permission,
    required this.child,
  });

  /// `Permissions` sınıfındaki yetki kodlarından biri.
  final String permission;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // P-3.2: yetkiler kullanıcının rol kaydından canlı okunur.
    final permissions = ref.watch(permissionsProvider);
    return permissions.contains(permission) ? child : const SizedBox.shrink();
  }
}
