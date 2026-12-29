// P-3.5 – Kimlik doğrulama denetleyicisinin testi (AC-3.1)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/providers/auth/auth_controller.dart';
import 'package:yenifit/services/firebase_providers.dart';

void main() {
  test('AC-3.1 oturum var ama users kaydı yoksa kayıt hesap bilgileriyle '
      'yeniden oluşturulur', () async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(
        uid: 'uye9',
        email: 'ali.veli@ornek.com',
        displayName: 'Ali Veli',
      ),
    );
    final container = ProviderContainer(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(firestore),
      ],
    );
    addTearDown(container.dispose);
    container.listen(authControllerProvider, (_, _) {});

    final ok = await container
        .read(authControllerProvider.notifier)
        .recreateMissingUserRecord();

    expect(ok, isTrue);
    final record = (await firestore.collection('users').doc('uye9').get())
        .data()!;
    expect(record['email'], 'ali.veli@ornek.com');
    expect(record['fullName'], 'Ali Veli');
    expect(record['role'], 'member');
    expect(record['isActive'], isTrue);
    expect(record.containsKey('gymId'), isFalse);
  });

  test('AC-3.1 görünen ad yoksa yeniden oluşturulan kayıtta e-postanın baş '
      'kısmı kullanılır; oturum yoksa kayıt oluşturulmaz', () async {
    final firestore = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'uye10', email: 'adsiz@ornek.com'),
    );
    final container = ProviderContainer(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(firestore),
      ],
    );
    addTearDown(container.dispose);
    container.listen(authControllerProvider, (_, _) {});
    final controller = container.read(authControllerProvider.notifier);

    await controller.recreateMissingUserRecord();
    expect((await firestore.collection('users').get()).docs, isEmpty);

    await controller.signIn(email: 'adsiz@ornek.com', password: 'abcd1234');
    await controller.recreateMissingUserRecord();
    final record = (await firestore.collection('users').doc('uye10').get())
        .data()!;
    expect(record['fullName'], 'adsiz');
    expect(record['role'], 'member');
  });
}
