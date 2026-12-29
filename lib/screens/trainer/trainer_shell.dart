// P-3.4 – Antrenör kabuğunun gezinme tanımı (docs/05, Bölüm 3)
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../models/enums.dart';
import '../common/role_navigation.dart';

const RoleNavigation trainerNavigation = RoleNavigation(
  role: UserRole.trainer,
  tabs: [
    NavItem(Routes.trainerHome, 'Ana Sayfa', Icons.home_outlined),
    NavItem(
      Routes.trainerAppointments,
      'Randevular',
      Icons.event_outlined,
      module: GymModule.ptAppointments,
    ),
    NavItem(Routes.trainerClients, 'Öğrenciler', Icons.groups_outlined),
    NavItem(Routes.trainerMenu, AppStrings.menu, Icons.menu),
  ],
  menuItems: [
    NavItem(
      Routes.trainerAvailability,
      'Müsaitlik',
      Icons.schedule_outlined,
      module: GymModule.ptAppointments,
    ),
    NavItem(Routes.catalog, 'Katalog', Icons.menu_book_outlined),
    NavItem(Routes.announcements, 'Duyurular', Icons.campaign_outlined),
    NavItem(Routes.profile, 'Profil', Icons.person_outline),
    NavItem(Routes.settings, 'Ayarlar', Icons.settings_outlined),
  ],
);
