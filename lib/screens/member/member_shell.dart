// P-3.4, P-5.3 – Üye kabuğunun gezinme tanımı (docs/05, Bölüm 3)
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../models/enums.dart';
import '../common/role_navigation.dart';

/// Salonu olmayan üyenin alt menüsünde yalnızca "Ana Sayfa" ve "Menü"
/// bulunur; diğer sekmeler salona bağlıdır.
const RoleNavigation memberNavigation = RoleNavigation(
  role: UserRole.member,
  tabs: [
    NavItem(Routes.memberHome, 'Ana Sayfa', Icons.home_outlined),
    NavItem(
      Routes.memberProgram,
      'Program',
      Icons.fitness_center,
      requiresGym: true,
    ),
    NavItem(Routes.memberQr, 'QR Kodum', Icons.qr_code_2, requiresGym: true),
    NavItem(
      Routes.memberAppointments,
      'Randevular',
      Icons.event_outlined,
      requiresGym: true,
      module: GymModule.ptAppointments,
    ),
    NavItem(Routes.memberMenu, AppStrings.menu, Icons.menu),
  ],
  menuItems: [
    NavItem(
      Routes.membership,
      'Üyeliğim',
      Icons.card_membership_outlined,
      requiresGym: true,
    ),
    NavItem(
      Routes.trainerList,
      'Antrenörler',
      Icons.sports_outlined,
      requiresGym: true,
      module: GymModule.ptAppointments,
    ),
    NavItem(
      Routes.memberSupplements,
      'Takviye Planım',
      Icons.medication_outlined,
      requiresGym: true,
      module: GymModule.supplements,
    ),
    NavItem(
      Routes.memberMeasurements,
      'Ölçümlerim',
      Icons.monitor_weight_outlined,
    ),
    NavItem(Routes.announcements, 'Duyurular', Icons.campaign_outlined),
    // P-5.3
    NavItem(Routes.gymList, 'Salonlar', Icons.store_outlined),
    NavItem(
      Routes.gymApplication,
      'Salon Başvurusu',
      Icons.add_business_outlined,
    ),
    NavItem(Routes.profile, 'Profil', Icons.person_outline),
    NavItem(Routes.settings, 'Ayarlar', Icons.settings_outlined),
  ],
);
