// P-3.3 – Yönlendirme kararının testi (AC-3.9)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/router/route_guard.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';

AppUser _user(UserRole role, {bool isActive = true}) => AppUser(
  id: 'kullanici1',
  email: 'kullanici@ornek.com',
  fullName: 'Deneme Kullanıcı',
  fullNameLower: 'deneme kullanıcı',
  role: role,
  isActive: isActive,
);

GuardState _signedIn(
  UserRole role, {
  Set<String> permissions = const {},
  bool isActive = true,
}) => GuardState(
  isLoading: false,
  isSignedIn: true,
  user: _user(role, isActive: isActive),
  permissions: permissions,
);

const _loading = GuardState(isLoading: true, isSignedIn: false);
const _signedOut = GuardState(isLoading: false, isSignedIn: false);

String? _go(GuardState state, String location) =>
    guardRedirect(state: state, location: location);

void main() {
  test(
    'AC-3.9 oturum ya da kullanıcı kaydı yüklenirken açılış ekranı gösterilir',
    () {
      expect(_go(_loading, '/member'), '/splash');
      expect(_go(_loading, '/login'), '/splash');
      expect(_go(_loading, '/splash'), isNull);
      // Oturum var ama kullanıcı kaydı henüz gelmedi.
      const pending = GuardState(isLoading: true, isSignedIn: true);
      expect(_go(pending, '/gym/members'), '/splash');
    },
  );

  test('AC-3.9 oturum yokken korumalı rota giriş ekranına gider', () {
    for (final location in [
      '/splash',
      '/member',
      '/profile',
      '/settings',
      '/gym/members/uye1',
      '/admin/roles',
      '/tanimsiz-adres',
    ]) {
      expect(_go(_signedOut, location), '/login', reason: location);
    }
  });

  test('AC-3.9 oturum yokken misafir ekranları açılır', () {
    expect(_go(_signedOut, '/login'), isNull);
    expect(_go(_signedOut, '/register'), isNull);
    expect(_go(_signedOut, '/forgot-password'), isNull);
    expect(_go(_signedOut, '/login?inactive=1'), isNull);
  });

  test(
    'AC-3.9 oturum varken giriş ve kayıt ekranı rolün ana sayfasına gider',
    () {
      const homes = {
        UserRole.member: '/member',
        UserRole.trainer: '/trainer',
        UserRole.gymOwner: '/gym',
        UserRole.superAdmin: '/admin',
      };
      for (final entry in homes.entries) {
        final state = _signedIn(entry.key);
        for (final location in [
          '/login',
          '/register',
          '/forgot-password',
          '/splash',
        ]) {
          expect(
            _go(state, location),
            entry.value,
            reason: '$location ${entry.key}',
          );
        }
        expect(_go(state, entry.value), isNull);
        expect(_go(state, '/tanimsiz-adres'), entry.value);
      }
    },
  );

  test(
    'AC-3.9 başka rolün ana sayfası istenirse kendi ana sayfasına gider',
    () {
      expect(_go(_signedIn(UserRole.member), '/admin'), '/member');
      expect(_go(_signedIn(UserRole.member), '/gym'), '/member');
      expect(_go(_signedIn(UserRole.trainer), '/member'), '/trainer');
      expect(_go(_signedIn(UserRole.gymOwner), '/trainer'), '/gym');
    },
  );

  test('AC-3.9 pasif kullanıcı giriş ekranına gider ve neden gösterilir', () {
    final passive = _signedIn(UserRole.member, isActive: false);

    expect(_go(passive, '/member'), '/login?inactive=1');
    expect(_go(passive, '/settings'), '/login?inactive=1');
    expect(_go(passive, '/login'), '/login?inactive=1');
    expect(_go(passive, '/login?inactive=1'), isNull);
    expect(inactiveLoginLocation, '/login?inactive=1');
  });

  test(
    'AC-3.9 yetki gerektiren rota yetki yoksa ana sayfaya ve uyarıya gider',
    () {
      final member = _signedIn(
        UserRole.member,
        permissions: {Permissions.membershipReadOwn},
      );

      expect(_go(member, '/member/membership'), isNull);
      expect(_go(member, '/member/qr'), '/member?denied=1');
      expect(_go(member, '/gym/members'), '/member?denied=1');
      expect(_go(member, '/gym/members/uye1/membership'), '/member?denied=1');
      expect(_go(member, '/admin/roles'), '/member?denied=1');

      final owner = _signedIn(
        UserRole.gymOwner,
        permissions: {
          Permissions.membershipManage,
          Permissions.catalogManageGym,
        },
      );
      expect(_go(owner, '/gym/members'), isNull);
      expect(_go(owner, '/gym/members/uye1'), isNull);
      expect(_go(owner, '/gym/members/uye1/membership'), isNull);
      expect(_go(owner, '/gym/check-in'), '/gym?denied=1');
      // Katalog için iki yetkiden biri yeterlidir.
      expect(_go(owner, '/catalog'), isNull);
      expect(_go(_signedIn(UserRole.member), '/catalog'), '/member?denied=1');
    },
  );

  test('AC-3.9 oturum yeterli olan ekranlar her role açıktır', () {
    for (final role in UserRole.values) {
      final state = _signedIn(role);
      for (final location in [
        '/profile',
        '/notifications',
        '/settings',
        '/announcements',
      ]) {
        expect(_go(state, location), isNull, reason: '$location $role');
      }
    }
  });

  test('AC-3.9 parametreli rotalar doğru eşleşir', () {
    final trainer = _signedIn(
      UserRole.trainer,
      permissions: {Permissions.clientManageOwn, Permissions.programManage},
    );

    expect(_go(trainer, '/trainer/clients'), isNull);
    expect(_go(trainer, '/trainer/clients/uye1'), isNull);
    expect(_go(trainer, '/trainer/clients/uye1/programs/prog1'), isNull);
    expect(
      _go(trainer, '/trainer/clients/uye1/supplement-plans/plan1'),
      '/trainer?denied=1',
    );
  });
}
