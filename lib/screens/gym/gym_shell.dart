// P-3.4 – Salon yöneticisi kabuğunun gezinme tanımı (docs/05, Bölüm 3)
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../models/enums.dart';
import '../common/role_navigation.dart';

const RoleNavigation gymNavigation = RoleNavigation(
  role: UserRole.gymOwner,
  tabs: [
    NavItem(Routes.gymHome, 'Ana Sayfa', Icons.home_outlined),
    NavItem(Routes.gymMembers, 'Üyeler', Icons.groups_outlined),
    NavItem(Routes.gymCheckIn, 'Giriş-Çıkış', Icons.qr_code_scanner),
    NavItem(Routes.gymReports, 'Raporlar', Icons.bar_chart_outlined),
    NavItem(Routes.gymMenu, AppStrings.menu, Icons.menu),
  ],
  menuItems: [
    NavItem(Routes.gymPackages, 'Paketler', Icons.sell_outlined),
    NavItem(Routes.gymTrainers, 'Antrenörler', Icons.sports_outlined),
    NavItem(Routes.gymSettings, 'Salon Ayarları', Icons.tune_outlined),
    NavItem(Routes.catalog, 'Katalog', Icons.menu_book_outlined),
    NavItem(Routes.announcements, 'Duyurular', Icons.campaign_outlined),
    NavItem(Routes.profile, 'Profil', Icons.person_outline),
    NavItem(Routes.settings, 'Ayarlar', Icons.settings_outlined),
  ],
);
