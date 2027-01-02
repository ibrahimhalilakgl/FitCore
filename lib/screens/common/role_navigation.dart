// P-3.4, P-14.1 – Rol kabuklarının gezinme tanımı ve süzme kuralı (docs/05, Bölüm 3)
import 'package:material_ui/material_ui.dart';

import '../../core/router/route_names.dart';
import '../../models/enums.dart';
import '../../models/gym.dart';

/// Salonun açıp kapatabildiği modüller. Kapalı modüle ait gezinme öğeleri o
/// salonun kullanıcılarına gösterilmez.
enum GymModule { ptAppointments, supplements }

/// Alt menüdeki bir sekme ya da "Menü" sekmesindeki bir öğe.
class NavItem {
  const NavItem(
    this.route,
    this.label,
    this.icon, {
    this.requiresGym = false,
    this.module,
  });

  final AppRoute route;
  final String label;
  final IconData icon;

  /// Kullanıcı bir salona bağlı değilse gösterilmez.
  final bool requiresGym;

  /// Verildiyse, salon bu modülü kapattığında gösterilmez.
  final GymModule? module;
}

/// Bir rolün gezinme yapısı: alt menü sekmeleri ve "Menü" sekmesindeki
/// öğeler. Sekmelerin sonuncusu her zaman "Menü"dür.
class RoleNavigation {
  const RoleNavigation({
    required this.role,
    required this.tabs,
    required this.menuItems,
  });

  final UserRole role;
  final List<NavItem> tabs;
  final List<NavItem> menuItems;

  AppRoute get homeRoute => tabs.first.route;
  AppRoute get menuRoute => tabs.last.route;
}

/// [item] bu kullanıcıya gösterilir mi. Karar rol karşılaştırmasıyla değil
/// yetki koduyla verilir; ayrıca salona ve salonun açık modüllerine bakılır.
/// Salonun kapattığı modülün (PT randevu, takviye) menü öğeleri gizlenir;
/// veriler silinmez.
// BR-GYM-13, BR-APT-17, BR-SUP-09
bool isNavItemVisible(
  NavItem item, {
  required Set<String> permissions,
  required bool hasGym,
  required Gym? gym,
}) {
  if (item.requiresGym && !hasGym) return false;
  final module = item.module;
  if (module != null && gym != null) {
    final modules = gym.settings.modules;
    final isOpen = switch (module) {
      GymModule.ptAppointments => modules.ptAppointments,
      GymModule.supplements => modules.supplements,
    };
    if (!isOpen) return false;
  }
  final access = item.route.access;
  if (access.type == RouteAccessType.permission) {
    return access.permissions.any(permissions.contains);
  }
  return true;
}

/// [items] içinden bu kullanıcıya gösterilecek olanlar; sıra korunur.
List<NavItem> visibleNavItems(
  List<NavItem> items, {
  required Set<String> permissions,
  required bool hasGym,
  required Gym? gym,
}) {
  return [
    for (final item in items)
      if (isNavItemVisible(
        item,
        permissions: permissions,
        hasGym: hasGym,
        gym: gym,
      ))
        item,
  ];
}
