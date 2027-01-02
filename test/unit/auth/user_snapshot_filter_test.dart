// P-14.3 – Kullanıcı kaydının sunucu onayından önce yayılmaması (AC-3.17)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/repositories/user_repository.dart';

void main() {
  test('AC-3.17 yeni kayıt sunucuya ulaşmadan yayılmaz; sunucu onaylayınca '
      'yayılır', () {
    final filter = UserSnapshotFilter();

    // Kayıt anı: oturum açıldı, kayıt henüz yok.
    expect(filter.shouldEmit(exists: false, hasPendingWrites: false), isTrue);
    // Uygulama kaydı yazdı; yazma henüz sunucuya ulaşmadı.
    expect(filter.shouldEmit(exists: true, hasPendingWrites: true), isFalse);
    // Sunucu onayladı.
    expect(filter.shouldEmit(exists: true, hasPendingWrites: false), isTrue);
  });

  test('AC-3.17 sunucuda görülen kaydın sonraki değişiklikleri beklemeden '
      'yayılır', () {
    final filter = UserSnapshotFilter();

    // Uygulama açılışı: kayıt zaten sunucuda.
    expect(filter.shouldEmit(exists: true, hasPendingWrites: false), isTrue);
    // Profil düzenleme: yazma beklerken de yayılır (kayıt sunucuda vardır).
    expect(filter.shouldEmit(exists: true, hasPendingWrites: true), isTrue);
    expect(filter.shouldEmit(exists: true, hasPendingWrites: false), isTrue);
  });

  test('AC-3.17 her dinleme kendi durumunu tutar', () {
    final first = UserSnapshotFilter()
      ..shouldEmit(exists: true, hasPendingWrites: false);
    final second = UserSnapshotFilter();

    expect(first.shouldEmit(exists: true, hasPendingWrites: true), isTrue);
    expect(second.shouldEmit(exists: true, hasPendingWrites: true), isFalse);
  });

  test('AC-3.17 watchUser kayıt yokken null, kayıt yazılınca kullanıcıyı '
      'yayar', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = UserRepository(firestore);
    final seen = <String?>[];
    final subscription = repository
        .watchUser('u1')
        .listen((user) => seen.add(user?.fullName));
    await Future<void>.delayed(Duration.zero);

    await repository.createUser(
      uid: 'u1',
      email: 'Ali@Ornek.com',
      fullName: 'Ali Kaya',
    );
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(seen.first, isNull);
    expect(seen.last, 'Ali Kaya');
  });
}
