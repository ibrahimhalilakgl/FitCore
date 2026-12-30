// P-4.2, P-4.3 – Kullanıcı ve rol yönetiminin saf iş kuralları
import '../../models/enums.dart';

/// Platform yöneticisinin Kullanıcı yönetimi ekranında yapabileceği rol
/// geçişleri. Üyeyi antrenör yapmak salon yöneticisinin işidir; salon
/// yöneticisi rolü yalnızca başvuru onayıyla verilir ve buradan değiştirilemez.
// BR-USR-02
List<UserRole> allowedRoleTransitions(UserRole from) {
  switch (from) {
    case UserRole.member:
      return const [UserRole.superAdmin];
    case UserRole.superAdmin:
    case UserRole.trainer:
      return const [UserRole.member];
    case UserRole.gymOwner:
      return const [];
  }
}

// P-4.3
/// Bir rolün yetki değişikliğini işlem kaydı için özetler: eklenenler "+",
/// kaldırılanlar "−" ile yazılır.
/// Örnek: "Antrenör rolü: +catalog.manage_gym, −supplement_plan.manage"
// BR-USR-10
String permissionDiffSummary(
  String roleName,
  List<String> before,
  List<String> after,
) {
  final added = [
    for (final code in after)
      if (!before.contains(code)) '+$code',
  ];
  final removed = [
    for (final code in before)
      if (!after.contains(code)) '−$code',
  ];
  final changes = [...added, ...removed];
  if (changes.isEmpty) return '$roleName rolü: değişiklik yok';
  return '$roleName rolü: ${changes.join(', ')}';
}
