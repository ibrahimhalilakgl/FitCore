// P-3.4 – Platform yöneticisi kabuğunun gezinme tanımı (docs/05, Bölüm 3)
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../models/enums.dart';
import '../common/role_navigation.dart';

const RoleNavigation adminNavigation = RoleNavigation(
  role: UserRole.superAdmin,
  tabs: [
    NavItem(Routes.adminHome, 'Ana Sayfa', Icons.home_outlined),
    NavItem(Routes.adminApplications, 'Başvurular', Icons.inbox_outlined),
    NavItem(Routes.adminGyms, 'Salonlar', Icons.store_outlined),
    NavItem(Routes.adminUsers, 'Kullanıcılar', Icons.manage_accounts_outlined),
    NavItem(Routes.adminMenu, AppStrings.menu, Icons.menu),
  ],
  menuItems: [
    NavItem(
      Routes.adminRoles,
      'Roller ve Yetkiler',
      Icons.admin_panel_settings_outlined,
    ),
    NavItem(Routes.catalog, 'Katalog', Icons.menu_book_outlined),
    NavItem(Routes.announcements, 'Duyurular', Icons.campaign_outlined),
    NavItem(Routes.adminAuditLogs, 'İşlem Kayıtları', Icons.history),
    NavItem(Routes.profile, 'Profil', Icons.person_outline),
    NavItem(Routes.settings, 'Ayarlar', Icons.settings_outlined),
  ],
);
