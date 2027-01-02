// P-3.3, P-3.4, P-13.2, P-14.1 – Rota adları, yolları ve erişim koşulları (docs/05, Bölüm 3 ve 8)
import '../../models/enums.dart';
import '../constants/permissions.dart';

/// Bir ekranı kimin açabileceği.
enum RouteAccessType {
  /// Koşul yok (açılış ekranı).
  open,

  /// Yalnızca oturum açmamış kullanıcı (giriş, kayıt, şifre sıfırlama).
  guest,

  /// Oturum açmış her kullanıcı.
  session,

  /// Yalnızca belirli rol; o rolün ana sayfasıdır.
  role,

  /// Sayılan yetkilerden en az birine sahip kullanıcı.
  permission,
}

class RouteAccess {
  const RouteAccess.open()
    : type = RouteAccessType.open,
      role = null,
      permissions = const [];

  const RouteAccess.guest()
    : type = RouteAccessType.guest,
      role = null,
      permissions = const [];

  const RouteAccess.session()
    : type = RouteAccessType.session,
      role = null,
      permissions = const [];

  const RouteAccess.role(UserRole this.role)
    : type = RouteAccessType.role,
      permissions = const [];

  const RouteAccess.permission(this.permissions)
    : type = RouteAccessType.permission,
      role = null;

  final RouteAccessType type;
  final UserRole? role;

  /// Bunlardan en az biri yeterlidir.
  final List<String> permissions;
}

/// Ekran kataloğundaki bir ekranın rota tanımı.
class AppRoute {
  const AppRoute(this.screen, this.name, this.path, this.title, this.access);

  /// Ekran numarası: "S14".
  final String screen;

  /// Yönlendiricideki rota adı.
  final String name;

  /// Rota yolu; `:memberId` gibi parametreler içerebilir.
  final String path;

  /// Ekranın Türkçe adı.
  final String title;

  final RouteAccess access;

  /// Parametreleri doldurulmuş yol:
  /// `Routes.gymMemberDetail.location({'memberId': 'u1'})` → "/gym/members/u1".
  String location([Map<String, String> params = const {}]) {
    var result = path;
    for (final entry in params.entries) {
      result = result.replaceAll(':${entry.key}', entry.value);
    }
    return result;
  }

  // P-13.2
  /// [permissions] yetkilerine sahip kullanıcı bu ekranı açabilir mi. Yetki
  /// isteyen ekranda sayılan yetkilerden biri yeterlidir; yetki istemeyen
  /// ekran için true döner. Ana sayfa kartları bununla süzülür (BR-DSH-02).
  bool isOpenTo(Set<String> permissions) =>
      access.type != RouteAccessType.permission ||
      access.permissions.any(permissions.contains);

  /// [location] (sorgu kısmı olmadan) bu rotanın yoluna uyuyor mu.
  bool matches(String location) {
    final pattern = path.replaceAll(RegExp(r':[A-Za-z]+'), '[^/]+');
    return RegExp('^$pattern\$').hasMatch(location);
  }
}

/// 43 ekranın rota tanımları. Ekran adları, yolları ve erişim koşulları
/// docs/05 Bölüm 8'deki tablolarla aynıdır.
abstract final class Routes {
  // Ortak ekranlar
  static const AppRoute splash = AppRoute(
    'S01',
    'splash',
    '/splash',
    'Açılış',
    RouteAccess.open(),
  );
  static const AppRoute login = AppRoute(
    'S02',
    'login',
    '/login',
    'Giriş',
    RouteAccess.guest(),
  );
  static const AppRoute register = AppRoute(
    'S03',
    'register',
    '/register',
    'Kayıt',
    RouteAccess.guest(),
  );
  static const AppRoute forgotPassword = AppRoute(
    'S04',
    'forgotPassword',
    '/forgot-password',
    'Şifre sıfırlama',
    RouteAccess.guest(),
  );
  static const AppRoute profile = AppRoute(
    'S05',
    'profile',
    '/profile',
    'Profil',
    RouteAccess.session(),
  );
  static const AppRoute notifications = AppRoute(
    'S06',
    'notifications',
    '/notifications',
    'Bildirimler',
    RouteAccess.session(),
  );
  static const AppRoute settings = AppRoute(
    'S07',
    'settings',
    '/settings',
    'Ayarlar',
    RouteAccess.session(),
  );
  static const AppRoute announcements = AppRoute(
    'S08',
    'announcements',
    '/announcements',
    'Duyurular',
    RouteAccess.session(),
  );
  static const AppRoute catalog = AppRoute(
    'S09',
    'catalog',
    '/catalog',
    'Katalog (egzersiz ve takviye)',
    RouteAccess.permission([
      Permissions.catalogManageGym,
      Permissions.catalogManageGlobal,
    ]),
  );

  // Üye ekranları
  static const AppRoute memberHome = AppRoute(
    'S10',
    'memberHome',
    '/member',
    'Üye ana sayfası',
    RouteAccess.role(UserRole.member),
  );
  static const AppRoute gymList = AppRoute(
    'S11',
    'gymList',
    '/gyms',
    'Salon listesi',
    RouteAccess.permission([Permissions.gymJoin]),
  );
  static const AppRoute gymDetail = AppRoute(
    'S12',
    'gymDetail',
    '/gyms/:gymId',
    'Salon detayı',
    RouteAccess.permission([Permissions.gymJoin]),
  );
  static const AppRoute gymApplication = AppRoute(
    'S13',
    'gymApplication',
    '/gym-application',
    'Salon başvurusu',
    RouteAccess.permission([Permissions.gymApply]),
  );
  static const AppRoute membership = AppRoute(
    'S14',
    'membership',
    '/member/membership',
    'Üyeliğim',
    RouteAccess.permission([Permissions.membershipReadOwn]),
  );
  static const AppRoute memberQr = AppRoute(
    'S15',
    'memberQr',
    '/member/qr',
    'QR kodum ve giriş geçmişi',
    RouteAccess.permission([Permissions.visitReadOwn]),
  );
  static const AppRoute trainerList = AppRoute(
    'S16',
    'trainerList',
    '/member/trainers',
    'Antrenörler',
    RouteAccess.permission([Permissions.appointmentCreate]),
  );
  static const AppRoute trainerDetail = AppRoute(
    'S17',
    'trainerDetail',
    '/member/trainers/:trainerId',
    'Antrenör detayı ve randevu alma',
    RouteAccess.permission([Permissions.appointmentCreate]),
  );
  static const AppRoute memberAppointments = AppRoute(
    'S18',
    'memberAppointments',
    '/member/appointments',
    'Randevularım',
    RouteAccess.permission([Permissions.appointmentCreate]),
  );
  static const AppRoute memberProgram = AppRoute(
    'S19',
    'memberProgram',
    '/member/program',
    'Antrenman programım',
    RouteAccess.permission([Permissions.programReadOwn]),
  );
  static const AppRoute memberSupplements = AppRoute(
    'S20',
    'memberSupplements',
    '/member/supplements',
    'Takviye planım',
    RouteAccess.permission([Permissions.supplementPlanReadOwn]),
  );
  static const AppRoute memberMeasurements = AppRoute(
    'S21',
    'memberMeasurements',
    '/member/measurements',
    'Ölçümlerim',
    RouteAccess.permission([Permissions.measurementManageOwn]),
  );

  // Antrenör ekranları
  static const AppRoute trainerHome = AppRoute(
    'S22',
    'trainerHome',
    '/trainer',
    'Antrenör ana sayfası',
    RouteAccess.role(UserRole.trainer),
  );
  static const AppRoute trainerAvailability = AppRoute(
    'S23',
    'trainerAvailability',
    '/trainer/availability',
    'Müsaitlik',
    RouteAccess.permission([Permissions.availabilityManageOwn]),
  );
  static const AppRoute trainerAppointments = AppRoute(
    'S24',
    'trainerAppointments',
    '/trainer/appointments',
    'Randevular',
    RouteAccess.permission([Permissions.appointmentRespond]),
  );
  static const AppRoute trainerClients = AppRoute(
    'S25',
    'trainerClients',
    '/trainer/clients',
    'Öğrencilerim',
    RouteAccess.permission([Permissions.clientManageOwn]),
  );
  static const AppRoute trainerClientDetail = AppRoute(
    'S26',
    'trainerClientDetail',
    '/trainer/clients/:memberId',
    'Öğrenci detayı',
    RouteAccess.permission([Permissions.clientManageOwn]),
  );
  static const AppRoute programEditor = AppRoute(
    'S27',
    'programEditor',
    '/trainer/clients/:memberId/programs/:programId',
    'Program düzenleyici',
    RouteAccess.permission([Permissions.programManage]),
  );
  static const AppRoute supplementPlanEditor = AppRoute(
    'S28',
    'supplementPlanEditor',
    '/trainer/clients/:memberId/supplement-plans/:planId',
    'Takviye planı düzenleyici',
    RouteAccess.permission([Permissions.supplementPlanManage]),
  );

  // Salon yöneticisi ekranları
  static const AppRoute gymHome = AppRoute(
    'S29',
    'gymHome',
    '/gym',
    'Salon ana sayfası',
    RouteAccess.role(UserRole.gymOwner),
  );
  static const AppRoute gymSettings = AppRoute(
    'S30',
    'gymSettings',
    '/gym/settings',
    'Salon ayarları',
    RouteAccess.permission([Permissions.gymManageOwn]),
  );
  static const AppRoute gymPackages = AppRoute(
    'S31',
    'gymPackages',
    '/gym/packages',
    'Paketler',
    RouteAccess.permission([Permissions.packageManage]),
  );
  static const AppRoute gymMembers = AppRoute(
    'S32',
    'gymMembers',
    '/gym/members',
    'Üyeler',
    RouteAccess.permission([Permissions.membershipManage]),
  );
  static const AppRoute gymMemberDetail = AppRoute(
    'S33',
    'gymMemberDetail',
    '/gym/members/:memberId',
    'Üye detayı',
    RouteAccess.permission([Permissions.membershipManage]),
  );
  static const AppRoute membershipForm = AppRoute(
    'S34',
    'membershipForm',
    '/gym/members/:memberId/membership',
    'Üyelik ve ödeme formu',
    RouteAccess.permission([Permissions.membershipManage]),
  );
  static const AppRoute gymCheckIn = AppRoute(
    'S35',
    'gymCheckIn',
    '/gym/check-in',
    'Giriş-çıkış',
    RouteAccess.permission([Permissions.visitManage]),
  );
  static const AppRoute gymTrainers = AppRoute(
    'S36',
    'gymTrainers',
    '/gym/trainers',
    'Antrenör yönetimi',
    RouteAccess.permission([Permissions.trainerAssign]),
  );
  static const AppRoute gymReports = AppRoute(
    'S37',
    'gymReports',
    '/gym/reports',
    'Salon raporları',
    RouteAccess.permission([Permissions.reportViewGym]),
  );

  // Platform yöneticisi ekranları
  static const AppRoute adminHome = AppRoute(
    'S38',
    'adminHome',
    '/admin',
    'Yönetici ana sayfası',
    RouteAccess.role(UserRole.superAdmin),
  );
  static const AppRoute adminApplications = AppRoute(
    'S39',
    'adminApplications',
    '/admin/applications',
    'Salon başvuruları',
    RouteAccess.permission([Permissions.gymReview]),
  );
  static const AppRoute adminGyms = AppRoute(
    'S40',
    'adminGyms',
    '/admin/gyms',
    'Salonlar',
    RouteAccess.permission([Permissions.gymReview]),
  );
  static const AppRoute adminUsers = AppRoute(
    'S41',
    'adminUsers',
    '/admin/users',
    'Kullanıcı yönetimi',
    RouteAccess.permission([Permissions.userManageAll]),
  );
  static const AppRoute adminRoles = AppRoute(
    'S42',
    'adminRoles',
    '/admin/roles',
    'Roller ve yetkiler',
    RouteAccess.permission([Permissions.roleManage]),
  );
  static const AppRoute adminAuditLogs = AppRoute(
    'S43',
    'adminAuditLogs',
    '/admin/audit-logs',
    'İşlem kayıtları',
    RouteAccess.permission([Permissions.auditRead]),
  );

  static const List<AppRoute> all = [
    splash,
    login,
    register,
    forgotPassword,
    profile,
    notifications,
    settings,
    announcements,
    catalog,
    memberHome,
    gymList,
    gymDetail,
    gymApplication,
    membership,
    memberQr,
    trainerList,
    trainerDetail,
    memberAppointments,
    memberProgram,
    memberSupplements,
    memberMeasurements,
    trainerHome,
    trainerAvailability,
    trainerAppointments,
    trainerClients,
    trainerClientDetail,
    programEditor,
    supplementPlanEditor,
    gymHome,
    gymSettings,
    gymPackages,
    gymMembers,
    gymMemberDetail,
    membershipForm,
    gymCheckIn,
    gymTrainers,
    gymReports,
    adminHome,
    adminApplications,
    adminGyms,
    adminUsers,
    adminRoles,
    adminAuditLogs,
  ];

  // P-3.4: "Menü" sekmeleri. Ayrı ekran değil gezinme öğesidir; 43 ekrana
  // dahil değildir (docs/05, Bölüm 3).
  static const AppRoute memberMenu = AppRoute(
    'MENU',
    'memberMenu',
    '/member/menu',
    'Menü',
    RouteAccess.role(UserRole.member),
  );
  static const AppRoute trainerMenu = AppRoute(
    'MENU',
    'trainerMenu',
    '/trainer/menu',
    'Menü',
    RouteAccess.role(UserRole.trainer),
  );
  static const AppRoute gymMenu = AppRoute(
    'MENU',
    'gymMenu',
    '/gym/menu',
    'Menü',
    RouteAccess.role(UserRole.gymOwner),
  );
  static const AppRoute adminMenu = AppRoute(
    'MENU',
    'adminMenu',
    '/admin/menu',
    'Menü',
    RouteAccess.role(UserRole.superAdmin),
  );

  static const List<AppRoute> menus = [
    memberMenu,
    trainerMenu,
    gymMenu,
    adminMenu,
  ];

  /// [location] ile eşleşen ekran ya da menü sekmesi; sorgu kısmı (`?x=1`)
  /// dikkate alınmaz. Eşleşme yoksa null.
  static AppRoute? match(String location) {
    final path = location.split('?').first;
    for (final route in [...all, ...menus]) {
      if (route.matches(path)) return route;
    }
    return null;
  }

  /// Rolün ana sayfası. Rol kodu arayüzde yalnızca burada kullanılır
  /// (docs/06, Bölüm 3).
  // BR-DSH-01
  static AppRoute homeFor(UserRole role) {
    switch (role) {
      case UserRole.superAdmin:
        return adminHome;
      case UserRole.gymOwner:
        return gymHome;
      case UserRole.trainer:
        return trainerHome;
      case UserRole.member:
        return memberHome;
    }
  }
}
