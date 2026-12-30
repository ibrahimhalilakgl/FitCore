// P-4.3 – Yetki farkı özeti ve rol repository testleri (AC-4.7, AC-4.10)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/user_rules.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/role.dart';
import 'package:yenifit/repositories/role_repository.dart';
import 'package:yenifit/repositories/user_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const admin = AppUser(
    id: 'admin1',
    email: 'admin@ornek.com',
    fullName: 'Platform Yöneticisi',
    fullNameLower: 'platform yöneticisi',
    role: UserRole.superAdmin,
    isActive: true,
  );

  test(
    'AC-4.7 yetki farkı özeti eklenenleri "+", kaldırılanları "−" ile listeler',
    () {
      expect(
        permissionDiffSummary(
          'Antrenör',
          ['program.manage', 'supplement_plan.manage'],
          ['program.manage', 'catalog.manage_gym'],
        ),
        'Antrenör rolü: +catalog.manage_gym, −supplement_plan.manage',
      );
      expect(
        permissionDiffSummary('Üye', ['gym.join'], ['gym.join', 'gym.apply']),
        'Üye rolü: +gym.apply',
      );
      expect(
        permissionDiffSummary('Üye', ['gym.join', 'gym.apply'], ['gym.join']),
        'Üye rolü: −gym.apply',
      );
      expect(
        permissionDiffSummary('Üye', ['gym.join'], ['gym.join']),
        'Üye rolü: değişiklik yok',
      );
    },
  );

  group('rol repository', () {
    late FakeFirebaseFirestore firestore;
    late RoleRepository repository;

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repository = RoleRepository(firestore);
      await repository.seedDefaultRoles();
    });

    Future<Role> role(String code) async =>
        (await repository.watchRole(code).first)!;

    test(
      'AC-4.7 yetki değişikliği özetli işlem kaydıyla aynı yazmada yapılır',
      () async {
        final trainer = await role('trainer');
        final next = [...trainer.permissions]
          ..remove(Permissions.supplementPlanManage)
          ..add(Permissions.announcementManageGym);

        await repository.updatePermissions(
          actor: admin,
          role: trainer,
          permissions: next,
        );

        final updated = await role('trainer');
        expect(
          updated.permissions,
          isNot(contains(Permissions.supplementPlanManage)),
        );
        expect(
          updated.permissions,
          contains(Permissions.announcementManageGym),
        );
        expect(updated.updatedBy, 'admin1');
        final logs = await firestore.collection('audit_logs').get();
        expect(logs.docs, hasLength(1));
        expect(logs.docs.single.data()['action'], 'role.permissions_updated');
        expect(
          logs.docs.single.data()['summary'],
          'Antrenör rolü: +announcement.manage_gym, −supplement_plan.manage',
        );
      },
    );

    test(
      'AC-4.10 "Varsayılana dön" yetkileri docs/06 daki listeye döndürür',
      () async {
        final member = await role('member');
        await repository.updatePermissions(
          actor: admin,
          role: member,
          permissions: [Permissions.gymJoin],
        );
        expect((await role('member')).permissions, [Permissions.gymJoin]);

        await repository.resetToDefault(
          actor: admin,
          role: await role('member'),
        );

        expect((await role('member')).permissions, Permissions.member);
      },
    );

    test('AC-4.10 platform yöneticisi rolü düzenlenemez ve platform yetkisi '
        'başka role verilemez', () async {
      await expectLater(
        repository.updatePermissions(
          actor: admin,
          role: await role('super_admin'),
          permissions: [Permissions.gymReview],
        ),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repository.updatePermissions(
          actor: admin,
          role: await role('gym_owner'),
          permissions: [Permissions.gymManageOwn, Permissions.userManageAll],
        ),
        throwsA(isA<ValidationFailure>()),
      );
      expect((await firestore.collection('audit_logs').get()).docs, isEmpty);
      expect((await role('gym_owner')).permissions, Permissions.gym);
    });

    test(
      'AC-4.10 roller listeleme sırasıyla gelir; roldeki kullanıcılar sayılır',
      () async {
        final roles = await repository.watchRoles().first;
        expect(roles.map((r) => r.id).toList(), [
          'super_admin',
          'gym_owner',
          'trainer',
          'member',
        ]);

        for (final id in ['u1', 'u2', 'u3']) {
          await firestore.collection('users').doc(id).set({
            'role': id == 'u3' ? 'trainer' : 'member',
            'isActive': true,
          });
        }
        final users = UserRepository(firestore);
        expect(await users.countByRole(UserRole.member), 2);
        expect(await users.countByRole(UserRole.trainer), 1);
        expect(await users.countByRole(UserRole.gymOwner), 0);
      },
    );
  });
}
