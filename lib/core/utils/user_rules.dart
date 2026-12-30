// P-4.2 – Kullanıcı ve rol yönetiminin saf iş kuralları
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
