// P-3.3 – Rota tablosunun ve yönlendirici kaydının testi (AC-3.13)
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yenifit/core/router/app_router.dart';
import 'package:yenifit/core/router/route_names.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/providers/user/user_providers.dart';
import 'package:yenifit/services/firebase_providers.dart';

/// docs/05 Bölüm 8'deki tablolar: ekran no → (ad, yol, yetki sütunu).
Map<String, List<String>> _documentedScreens() {
  final screens = <String, List<String>>{};
  for (final line in File('docs/05-ui-ux-guidelines.md').readAsLinesSync()) {
    final row = RegExp(r'^\| (S\d\d) \| ([^|]+) \| `([^`]+)` \| ([^|]+) \|')
        .firstMatch(line);
    if (row != null) {
      screens[row.group(1)!] = [
        row.group(2)!.trim(),
        row.group(3)!,
        row.group(4)!.trim(),
      ];
    }
  }
  return screens;
}

/// Erişim koşulunu dokümandaki "Yetki" sütununun yazımıyla ifade eder.
String _accessText(RouteAccess access) {
  switch (access.type) {
    case RouteAccessType.open:
      return '—';
    case RouteAccessType.guest:
      return 'Misafir';
    case RouteAccessType.session:
      return 'Oturum';
    case RouteAccessType.role:
      return 'Rol: `${access.role!.value}`';
    case RouteAccessType.permission:
      return access.permissions.map((code) => '`$code`').join(' ya da ');
  }
}

/// Yönlendiricide kayıtlı bütün yolları (iç içe olanlar dahil) toplar.
Set<String> _registeredPaths(List<RouteBase> routes, [String parent = '']) {
  final paths = <String>{};
  for (final route in routes) {
    var current = parent;
    if (route is GoRoute) {
      current = route.path.startsWith('/')
          ? route.path
          : '$parent/${route.path}';
      paths.add(current);
    }
    paths.addAll(_registeredPaths(route.routes, current));
  }
  return paths;
}

void main() {
  test('AC-3.13 rota tablosu docs/05 teki 43 ekranla aynıdır', () {
    final documented = _documentedScreens();

    expect(documented, hasLength(43));
    expect(Routes.all, hasLength(43));
    for (final route in Routes.all) {
      expect(
        [route.title, route.path, _accessText(route.access)],
        documented[route.screen],
        reason: route.screen,
      );
    }
    expect(Routes.all.map((r) => r.screen).toSet(), documented.keys.toSet());
    expect(Routes.all.map((r) => r.name).toSet(), hasLength(43));
    expect(Routes.all.map((r) => r.path).toSet(), hasLength(43));
  });

  test('AC-3.13 43 ekranın tamamı yönlendiricide kayıtlıdır', () async {
    final container = ProviderContainer(
      overrides: [
        firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
      ],
    );
    addTearDown(container.dispose);

    // Uygulamada yönlendiriciyi kök bileşen izler. Testte de dinlenmesi gerekir;
    // Riverpod, dinleyeni olmayan provider'ın akışlarını duraklatır.
    final router = container.listen(appRouterProvider, (_, _) {}).read();
    final registered = _registeredPaths(router.configuration.routes);
    // Oturum ve kullanıcı akışları ilk değerini verene kadar beklenir; yoksa
    // kapsayıcı, yüklenmekte olan provider'ları yarıda keser.
    container.listen(currentGymProvider, (_, _) {});
    expect(await container.read(currentRoleProvider.future), isNull);
    expect(await container.read(currentGymProvider.future), isNull);
    expect(container.read(guardStateProvider).isLoading, isFalse);
    expect(container.read(guardStateProvider).isSignedIn, isFalse);

    expect(registered, containsAll(Routes.all.map((route) => route.path)));
  });

  test('AC-3.13 adres eşleştirme ve parametre doldurma', () {
    expect(Routes.match('/gym/members'), Routes.gymMembers);
    expect(Routes.match('/gym/members/uye1'), Routes.gymMemberDetail);
    expect(Routes.match('/gym/members/uye1/membership'), Routes.membershipForm);
    expect(Routes.match('/member?denied=1'), Routes.memberHome);
    expect(Routes.match('/olmayan'), isNull);
    expect(
      Routes.gymMemberDetail.location({'memberId': 'uye1'}),
      '/gym/members/uye1',
    );
    expect(
      Routes.programEditor.location({'memberId': 'u1', 'programId': 'p1'}),
      '/trainer/clients/u1/programs/p1',
    );
    expect(Routes.homeFor(UserRole.gymOwner), Routes.gymHome);
  });
}
