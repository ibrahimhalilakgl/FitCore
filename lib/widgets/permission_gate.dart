// P-1.5 – Yetkiye göre içerik gösteren bileşen
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Geçici yetki kaynağı: oturum ve rol kayıtları henüz yazılmadığı için boş
/// küme döndürür. Gerçek `permissionsProvider` P-3.2'de bağlanır.
final temporaryPermissionsProvider = Provider<Set<String>>(
  (ref) => const <String>{},
);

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
    final permissions = ref.watch(temporaryPermissionsProvider);
    return permissions.contains(permission) ? child : const SizedBox.shrink();
  }
}
