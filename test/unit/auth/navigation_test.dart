// P-3.4 – Rol kabuklarının gezinme testleri (AC-3.12)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/router/route_guard.dart';
import 'package:yenifit/core/router/route_names.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/gym.dart';
import 'package:yenifit/screens/admin/admin_shell.dart';
import 'package:yenifit/screens/common/role_navigation.dart';
import 'package:yenifit/screens/gym/gym_shell.dart';
import 'package:yenifit/screens/member/member_shell.dart';
import 'package:yenifit/screens/trainer/trainer_shell.dart';

const _navigations = {
  'Üye': memberNavigation,
  'Antrenör': trainerNavigation,
  'Salon yöneticisi': gymNavigation,
  'Platform yöneticisi': adminNavigation,
};

Gym _gym({bool pt = true, bool supplements = true}) => Gym(
  id: 'salon1',
  name: 'Güç Spor',
  nameLower: 'güç spor',
  ownerId: 'sahip1',
  applicationId: 'sahip1',
  city: 'Gaziantep',
  address: 'Adres',
  phone: '3421234567',
  themeColor: '#F4511E',
  workingHours: const {},
  settings: GymSettings.defaults().copyWith(
    modules: GymModules(ptAppointments: pt, supplements: supplements),
  ),
  currentOccupancy: 0,
  status: GymStatus.active,
);

List<String> _labels(
  List<NavItem> items, {
  required Set<String> permissions,
  bool hasGym = true,
  Gym? gym,
}) => [
  for (final item in visibleNavItems(
    items,
    permissions: permissions,
    hasGym: hasGym,
    gym: gym,
  ))
    item.label,
];

void main() {
  test('AC-3.12 dört rolün sekmeleri ve menü öğeleri docs/05 teki tabloyla aynıdır', () {
    // docs/05 Bölüm 3: | Üye | Ana Sayfa, Program, ... | Üyeliğim, ... |
    final documented = <String, List<List<String>>>{};
    for (final line in File('docs/05-ui-ux-guidelines.md').readAsLinesSync()) {
      final cells = line.split('|').map((cell) => cell.trim()).toList();
      if (cells.length == 5 && _navigations.containsKey(cells[1])) {
        documented[cells[1]] = [cells[2].split(', '), cells[3].split(', ')];
      }
    }

    expect(documented.keys.toSet(), _navigations.keys.toSet());
    for (final entry in _navigations.entries) {
      final navigation = entry.value;
      expect(
        navigation.tabs.map((item) => item.label).toList(),
        documented[entry.key]![0],
        reason: '${entry.key} sekmeleri',
      );
      expect(
        navigation.menuItems.map((item) => item.label).toList(),
        documented[entry.key]![1],
        reason: '${entry.key} menüsü',
      );
      expect(navigation.homeRoute, Routes.homeFor(navigation.role));
      expect(navigation.menuRoute.path, '${navigation.homeRoute.path}/menu');
    }
  });

  test(
    'AC-3.12 varsayılan yetkilerle her rol kendi sekmelerinin tamamını görür',
    () {
      final defaults = {
        memberNavigation: Permissions.member,
        trainerNavigation: [
          ...Permissions.trainer,
          Permissions.userReadGym,
          Permissions.catalogManageGym,
        ],
        gymNavigation: Permissions.gym,
        adminNavigation: Permissions.all,
      };
      for (final entry in defaults.entries) {
        final navigation = entry.key;
        final permissions = entry.value.toSet();
        expect(
          _labels(navigation.tabs, permissions: permissions, gym: _gym()),
          navigation.tabs.map((item) => item.label).toList(),
          reason: '${navigation.role} sekmeleri',
        );
        expect(
          _labels(navigation.menuItems, permissions: permissions, gym: _gym()),
          navigation.menuItems.map((item) => item.label).toList(),
          reason: '${navigation.role} menüsü',
        );
      }
    },
  );

  test(
    'AC-3.12 salonu olmayan üye yalnızca Ana Sayfa ve Menü sekmelerini görür',
    () {
      final permissions = Permissions.member.toSet();

      expect(
        _labels(memberNavigation.tabs, permissions: permissions, hasGym: false),
        ['Ana Sayfa', 'Menü'],
      );
      expect(
        _labels(
          memberNavigation.menuItems,
          permissions: permissions,
          hasGym: false,
        ),
        [
          'Ölçümlerim',
          'Duyurular',
          'Salonlar',
          'Salon Başvurusu',
          'Profil',
          'Ayarlar',
        ],
      );
    },
  );

  test('AC-3.12 yetkisi olmayan öğe gösterilmez', () {
    final withoutQr = Permissions.member.toSet()
      ..remove(Permissions.visitReadOwn)
      ..remove(Permissions.gymApply);

    expect(
      _labels(memberNavigation.tabs, permissions: withoutQr, gym: _gym()),
      ['Ana Sayfa', 'Program', 'Randevular', 'Menü'],
    );
    expect(
      _labels(memberNavigation.menuItems, permissions: withoutQr, gym: _gym()),
      isNot(contains('Salon Başvurusu')),
    );
    // Hiç yetkisi olmayan kullanıcı (rol kaydı yok) yalnızca oturumun
    // yettiği öğeleri görür.
    expect(_labels(gymNavigation.tabs, permissions: const {}, gym: _gym()), [
      'Ana Sayfa',
      'Menü',
    ]);
    expect(
      _labels(gymNavigation.menuItems, permissions: const {}, gym: _gym()),
      ['Duyurular', 'Profil', 'Ayarlar'],
    );
  });

  test('AC-3.12 salonun kapattığı modülün öğeleri gösterilmez', () {
    final permissions = Permissions.member.toSet();
    final gym = _gym(pt: false, supplements: false);

    expect(_labels(memberNavigation.tabs, permissions: permissions, gym: gym), [
      'Ana Sayfa',
      'Program',
      'QR Kodum',
      'Menü',
    ]);
    final menu = _labels(
      memberNavigation.menuItems,
      permissions: permissions,
      gym: gym,
    );
    expect(menu, isNot(contains('Antrenörler')));
    expect(menu, isNot(contains('Takviye Planım')));
    expect(menu, contains('Üyeliğim'));
  });

  test('AC-3.12 menü sekmesi yalnızca kendi rolüne açıktır', () {
    GuardState state(UserRole role) => GuardState(
      isLoading: false,
      isSignedIn: true,
      user: AppUser(
        id: 'k1',
        email: 'k@ornek.com',
        fullName: 'Kullanıcı',
        fullNameLower: 'kullanıcı',
        role: role,
        isActive: true,
      ),
    );

    expect(Routes.menus, hasLength(4));
    expect(
      guardRedirect(state: state(UserRole.member), location: '/member/menu'),
      isNull,
    );
    expect(
      guardRedirect(state: state(UserRole.member), location: '/gym/menu'),
      '/member',
    );
    expect(
      guardRedirect(state: state(UserRole.gymOwner), location: '/gym/menu'),
      isNull,
    );
    expect(
      guardRedirect(
        state: const GuardState(isLoading: false, isSignedIn: false),
        location: '/admin/menu',
      ),
      '/login',
    );
  });
}
