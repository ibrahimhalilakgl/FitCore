// P-3.1 – Kullanıcı, rol ve salon repository testleri (AC-3.1, AC-3.11)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/collections.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/gym_repository.dart';
import 'package:yenifit/repositories/role_repository.dart';
import 'package:yenifit/repositories/user_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeFirebaseFirestore firestore;

  setUp(() {
    firestore = FakeFirebaseFirestore();
  });

  test(
    'AC-3.1 createUser kaydı üye, salonsuz ve etkin olarak oluşturur',
    () async {
      final repository = UserRepository(firestore);

      await repository.createUser(
        uid: 'uye1',
        email: 'ayse@ornek.com',
        fullName: 'Ayşe Kaya',
      );

      final data = (await firestore.collection('users').doc('uye1').get())
          .data()!;
      expect(data['role'], 'member');
      expect(data.containsKey('gymId'), isFalse);
      expect(data['isActive'], isTrue);
      expect(data['fullName'], 'Ayşe Kaya');
      expect(data['createdAt'], isNotNull);

      final user = await repository.watchUser('uye1').first;
      expect(user!.role, UserRole.member);
      expect(user.gymId, isNull);
      expect(user.isActive, isTrue);
    },
  );

  test('AC-3.11 createUser e-postayı düzeltir, arama adını Türkçe küçük harfle yazar', () async {
    final repository = UserRepository(firestore);

    await repository.createUser(
      uid: 'uye2',
      email: '  Isik.IRMAK@Ornek.COM ',
      fullName: ' IŞIK İrmak ',
    );

    final user = await repository.watchUser('uye2').first;
    expect(user!.email, 'isik.irmak@ornek.com');
    expect(user.fullName, 'IŞIK İrmak');
    expect(user.fullNameLower, 'ışık irmak');
  });

  test(
    'AC-3.1 watchUser kayıt yokken null, değişince yeni değeri yayar',
    () async {
      final repository = UserRepository(firestore);
      expect(await repository.watchUser('yok').first, isNull);

      await repository.createUser(
        uid: 'uye3',
        email: 'a@b.com',
        fullName: 'Ali Veli',
      );
      final values = <UserRole?>[];
      final subscription = repository
          .watchUser('uye3')
          .listen((user) => values.add(user?.role));
      await firestore.collection('users').doc('uye3').update({
        'role': 'trainer',
      });
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      expect(values, [UserRole.member, UserRole.trainer]);
    },
  );

  test(
    'AC-3.1 seedDefaultRoles dört rolü dosyadaki yetkilerle tek seferde yükler',
    () async {
      final repository = RoleRepository(firestore);
      expect(await repository.rolesExist(), isFalse);

      await repository.seedDefaultRoles();

      expect(await repository.rolesExist(), isTrue);
      final snapshot = await firestore.collection(Collections.roles).get();
      expect(snapshot.docs.map((doc) => doc.id).toSet(), {
        'super_admin',
        'gym_owner',
        'trainer',
        'member',
      });
      final member = await repository.watchRole('member').first;
      expect(member!.permissions, Permissions.member);
      expect(member.isSystem, isFalse);
      final admin = await repository.watchRole('super_admin').first;
      expect(admin!.isSystem, isTrue);
      expect(await repository.watchRole('olmayan_rol').first, isNull);
    },
  );

  test(
    'AC-3.1 watchGym salon kaydını modele çevirir; kayıt yoksa null yayar',
    () async {
      final repository = GymRepository(firestore);
      expect(await repository.watchGym('yok').first, isNull);

      await firestore.collection(Collections.gyms).doc('salon1').set({
        'name': 'Güç Spor',
        'themeColor': '#1976D2',
        'status': 'active',
        'settings': {'capacity': 80},
      });

      final gym = await repository.watchGym('salon1').first;
      expect(gym!.name, 'Güç Spor');
      expect(gym.themeColor, '#1976D2');
      expect(gym.status, GymStatus.active);
      expect(gym.settings.capacity, 80);
      expect(gym.settings.freezeMaxDays, 30);
    },
  );
}
