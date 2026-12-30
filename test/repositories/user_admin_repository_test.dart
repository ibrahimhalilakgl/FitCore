// P-4.2 – Kullanıcı yönetimi repository testleri (AC-4.4, AC-4.14)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/user_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late UserRepository repository;
  const admin = AppUser(
    id: 'admin1',
    email: 'admin@ornek.com',
    fullName: 'Platform Yöneticisi',
    fullNameLower: 'platform yöneticisi',
    role: UserRole.superAdmin,
    isActive: true,
  );

  Future<void> addUser(String id, String name, String role, {String? gymId}) {
    return firestore.collection('users').doc(id).set({
      'email': '$id@ornek.com',
      'fullName': name,
      'fullNameLower': name.toLowerCase(),
      'role': role,
      'gymId': ?gymId,
      'isActive': true,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = UserRepository(firestore);
    await addUser('u1', 'ali veli', 'member', gymId: 'salon1');
    await addUser('u2', 'alihan kaya', 'trainer', gymId: 'salon1');
    await addUser('u3', 'ayşe demir', 'member');
    await addUser('u4', 'burak öz', 'gym_owner', gymId: 'salon1');
    await addUser('u5', 'canan ak', 'member');
  });

  Future<AppUser> user(String id) async =>
      (await repository.watchUser(id).first)!;

  test('AC-4.14 kullanıcılar ada göre sıralı gelir', () async {
    final page = await repository.fetchUsers();

    expect(page.users.map((u) => u.id).toList(), [
      'u1',
      'u2',
      'u3',
      'u4',
      'u5',
    ]);
    expect(page.hasMore, isFalse);
  });

  test('AC-4.14 ada göre arama yalnızca önekle eşleşenleri getirir', () async {
    final ali = await repository.fetchUsers(search: 'Ali');
    expect(ali.users.map((u) => u.id).toList(), ['u1', 'u2']);

    final alih = await repository.fetchUsers(search: ' ALİH ');
    expect(alih.users.map((u) => u.id).toList(), ['u2']);

    expect((await repository.fetchUsers(search: 'zeynep')).users, isEmpty);
  });

  test('AC-4.14 role göre süzme ve arama birlikte çalışır', () async {
    final members = await repository.fetchUsers(role: UserRole.member);
    expect(members.users.map((u) => u.id).toList(), ['u1', 'u3', 'u5']);

    final aMembers = await repository.fetchUsers(
      search: 'a',
      role: UserRole.member,
    );
    expect(aMembers.users.map((u) => u.id).toList(), ['u1', 'u3']);

    final owners = await repository.fetchUsers(role: UserRole.gymOwner);
    expect(owners.users.single.id, 'u4');
  });

  test(
    'AC-4.14 liste sayfa sayfa gelir ve sonraki sayfa kaldığı yerden sürer',
    () async {
      final first = await repository.fetchUsers(limit: 2);
      expect(first.users.map((u) => u.id).toList(), ['u1', 'u2']);
      expect(first.hasMore, isTrue);

      final second = await repository.fetchUsers(
        limit: 2,
        startAfter: first.cursor,
      );
      expect(second.users.map((u) => u.id).toList(), ['u3', 'u4']);

      final third = await repository.fetchUsers(
        limit: 2,
        startAfter: second.cursor,
      );
      expect(third.users.map((u) => u.id).toList(), ['u5']);
      expect(third.hasMore, isFalse);
    },
  );

  test(
    'AC-4.4 rol değişikliği işlem kaydıyla aynı toplu yazmada yapılır',
    () async {
      await repository.changeRole(
        actor: admin,
        target: await user('u1'),
        newRole: UserRole.superAdmin,
      );

      final changed = (await firestore.collection('users').doc('u1').get())
          .data()!;
      expect(changed['role'], 'super_admin');
      // Platform yöneticisi bir salona bağlı değildir.
      expect(changed.containsKey('gymId'), isFalse);
      final logs = await firestore.collection('audit_logs').get();
      expect(logs.docs, hasLength(1));
      final log = logs.docs.single.data();
      expect(log['action'], 'user.role_changed');
      expect(log['actorId'], 'admin1');
      expect(log['actorRole'], 'super_admin');
      expect(log['targetId'], 'u1');
      expect(log['summary'], 'ali veli: Üye → Platform Yöneticisi');
    },
  );

  test(
    'AC-4.4 izinli olmayan rol geçişi reddedilir ve hiçbir kayıt yazılmaz',
    () async {
      await expectLater(
        repository.changeRole(
          actor: admin,
          target: await user('u4'),
          newRole: UserRole.member,
        ),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repository.changeRole(
          actor: admin,
          target: await user('u3'),
          newRole: UserRole.trainer,
        ),
        throwsA(isA<ValidationFailure>()),
      );

      expect(
        (await firestore.collection('users').doc('u4').get()).data()!['role'],
        'gym_owner',
      );
      expect((await firestore.collection('audit_logs').get()).docs, isEmpty);
    },
  );

  test('AC-4.4 pasifleştirme ve etkinleştirme işlem kaydına yazılır', () async {
    await repository.setActive(
      actor: admin,
      target: await user('u3'),
      isActive: false,
    );
    expect((await user('u3')).isActive, isFalse);

    await repository.setActive(
      actor: admin,
      target: await user('u3'),
      isActive: true,
    );
    expect((await user('u3')).isActive, isTrue);

    final logs = await firestore.collection('audit_logs').get();
    expect(logs.docs.map((d) => d.data()['action']).toSet(), {
      'user.deactivated',
      'user.activated',
    });
  });
}
