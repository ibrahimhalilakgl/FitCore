// P-3.2 – Çekirdek provider testleri (AC-3.10)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/role.dart';
import 'package:yenifit/providers/auth/auth_providers.dart';
import 'package:yenifit/providers/user/user_providers.dart';
import 'package:yenifit/services/firebase_providers.dart';

AppUser _user(UserRole role, {bool isActive = true, String? gymId}) => AppUser(
  id: 'kullanici1',
  email: 'kullanici@ornek.com',
  fullName: 'Deneme Kullanıcı',
  fullNameLower: 'deneme kullanıcı',
  role: role,
  gymId: gymId,
  isActive: isActive,
);

Role _role(String code, List<String> permissions) => Role(
  id: code,
  name: code,
  description: 'Deneme rolü',
  permissions: permissions,
  isSystem: false,
  sortOrder: 1,
);

Set<String> _permissions({AppUser? user, Role? role}) {
  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWithValue(AsyncData(user)),
      currentRoleProvider.overrideWithValue(AsyncData(role)),
    ],
  );
  addTearDown(container.dispose);
  return container.read(permissionsProvider);
}

void main() {
  test('AC-3.10 super_admin rol kaydı olmadan tüm yetkilere sahiptir', () {
    final permissions = _permissions(user: _user(UserRole.superAdmin));

    expect(permissions, Permissions.all.toSet());
    expect(permissions, hasLength(37));
  });

  test('AC-3.10 diğer roller yalnızca rol kaydındaki yetkilere sahiptir', () {
    final permissions = _permissions(
      user: _user(UserRole.trainer, gymId: 'salon1'),
      role: _role('trainer', [
        Permissions.programManage,
        Permissions.clientManageOwn,
      ]),
    );

    expect(permissions, {
      Permissions.programManage,
      Permissions.clientManageOwn,
    });
  });

  test('AC-3.10 rol kaydı yoksa yetki kümesi boştur', () {
    expect(_permissions(user: _user(UserRole.member)), isEmpty);
    expect(_permissions(user: _user(UserRole.gymOwner)), isEmpty);
  });

  test('AC-3.10 oturum yoksa ya da hesap pasifse yetki kümesi boştur', () {
    expect(_permissions(), isEmpty);
    expect(
      _permissions(
        user: _user(UserRole.member, isActive: false),
        role: _role('member', Permissions.member),
      ),
      isEmpty,
    );
    expect(
      _permissions(user: _user(UserRole.superAdmin, isActive: false)),
      isEmpty,
    );
  });

  test('AC-3.10 rol ve yetki değişikliği yeniden giriş gerekmeden yansır; '
      'çıkışta kullanıcı verisi sıfırlanır', () async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uye1', email: 'uye@ornek.com'),
    );
    await firestore.collection('users').doc('uye1').set({
      'email': 'uye@ornek.com',
      'fullName': 'Üye Bir',
      'fullNameLower': 'üye bir',
      'role': 'member',
      'gymId': 'salon1',
      'isActive': true,
    });
    await firestore.collection('roles').doc('member').set({
      'name': 'Üye',
      'description': 'Üye',
      'permissions': ['gym.join'],
      'isSystem': false,
      'sortOrder': 4,
    });
    await firestore.collection('roles').doc('trainer').set({
      'name': 'Antrenör',
      'description': 'Antrenör',
      'permissions': ['program.manage'],
      'isSystem': false,
      'sortOrder': 3,
    });
    await firestore.collection('gyms').doc('salon1').set({
      'name': 'Güç Spor',
      'themeColor': '#388E3C',
      'status': 'active',
    });
    final container = ProviderContainer(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(firestore),
      ],
    );
    addTearDown(container.dispose);
    // Canlı dinlemenin sürmesi için provider'lar test boyunca dinlenir.
    container.listen(permissionsProvider, (_, _) {});
    container.listen(currentGymProvider, (_, _) {});
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 20));

    expect((await container.read(authStateProvider.future))?.uid, 'uye1');
    expect(
      (await container.read(currentUserProvider.future))?.fullName,
      'Üye Bir',
    );
    expect((await container.read(currentRoleProvider.future))?.id, 'member');
    expect(
      (await container.read(currentGymProvider.future))?.themeColor,
      '#388E3C',
    );
    await settle();
    expect(container.read(permissionsProvider), {'gym.join'});

    // Rol kaydındaki yetki değişir.
    await firestore.collection('roles').doc('member').update({
      'permissions': ['gym.join', 'visit.read_own'],
    });
    await settle();
    expect(container.read(permissionsProvider), {'gym.join', 'visit.read_own'});

    // Kullanıcının rolü değişir.
    await firestore.collection('users').doc('uye1').update({'role': 'trainer'});
    await settle();
    expect(container.read(permissionsProvider), {'program.manage'});

    // Çıkış: kullanıcıya bağlı her şey sıfırlanır (BR-AUTH-06).
    await auth.signOut();
    await settle();
    expect(container.read(currentUserProvider).value, isNull);
    expect(container.read(currentGymProvider).value, isNull);
    expect(container.read(permissionsProvider), isEmpty);
  });
}
