// P-12.2 – Bildirim repository'si testi (AC-12.4)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/repositories/notification_repository.dart';

/// Kaç toplu yazma açıldığını sayan sahte Firestore.
class CountingFirestore extends FakeFirebaseFirestore {
  int batchCount = 0;

  @override
  WriteBatch batch() {
    batchCount++;
    return super.batch();
  }
}

void main() {
  late CountingFirestore firestore;
  late NotificationRepository repository;

  Future<void> addNotification(
    String id, {
    String userId = 'u1',
    bool isRead = false,
    DateTime? createdAt,
    String title = 'Başlık',
  }) {
    return firestore.collection('notifications').doc(id).set({
      'userId': userId,
      'gymId': 'g1',
      'type': 'membership_granted',
      'title': title,
      'body': 'Metin',
      'isRead': isRead,
      'createdBy': 'sahip1',
      'createdAt': Timestamp.fromDate(createdAt ?? DateTime(2027, 1, 10)),
    });
  }

  Future<Map<String, dynamic>> dataOf(String id) async =>
      (await firestore.collection('notifications').doc(id).get()).data()!;

  setUp(() {
    firestore = CountingFirestore();
    repository = NotificationRepository(firestore);
  });

  test('AC-12.4 markAllRead okunmamış bildirimleri tek toplu yazmada '
      'günceller; yalnızca isRead alanını yazar', () async {
    await addNotification('n1');
    await addNotification('n2');
    await addNotification('n3', isRead: true);
    await addNotification('baskasi', userId: 'u2');
    final before = await dataOf('n1');

    final updated = await repository.markAllRead('u1');

    expect(updated, 2);
    expect(firestore.batchCount, 1);
    expect((await dataOf('n1'))['isRead'], isTrue);
    expect((await dataOf('n2'))['isRead'], isTrue);
    // Başkasının bildirimine dokunulmaz.
    expect((await dataOf('baskasi'))['isRead'], isFalse);
    // BR-NTF-04: isRead dışında alan değişmez ve eklenmez.
    final after = await dataOf('n1');
    expect(after.keys.toSet(), before.keys.toSet());
    expect({...after}..remove('isRead'), {...before}..remove('isRead'));
  });

  test(
    'AC-12.4 okunmamış bildirim yoksa markAllRead toplu yazma açmaz',
    () async {
      await addNotification('n1', isRead: true);

      expect(await repository.markAllRead('u1'), 0);
      expect(firestore.batchCount, 0);
    },
  );

  test(
    'AC-12.4 okunmamış sayısı sınırı aşarsa toplu yazmalara bölünür',
    () async {
      const total = NotificationRepository.maxBatchWrites + 5;
      for (var index = 0; index < total; index++) {
        await addNotification('n$index');
      }

      expect(await repository.markAllRead('u1'), total);
      expect(firestore.batchCount, 2);
      final unread = await firestore
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();
      expect(unread.docs, isEmpty);
    },
  );

  test('AC-12.4 markRead yalnızca isRead alanını değiştirir; delete bildirimi '
      'siler', () async {
    await addNotification('n1');
    final before = await dataOf('n1');

    await repository.markRead('n1');

    final after = await dataOf('n1');
    expect(after['isRead'], isTrue);
    expect(after.keys.toSet(), before.keys.toSet());
    expect(after['title'], before['title']);

    await repository.delete('n1');
    expect(
      (await firestore.collection('notifications').doc('n1').get()).exists,
      isFalse,
    );
  });

  test('AC-12.4 bildirimler yeniden eskiye ve istenen sayıda gelir; başkasının '
      'bildirimi gelmez', () async {
    await addNotification(
      'eski',
      createdAt: DateTime(2027, 1, 5),
      title: 'Eski',
    );
    await addNotification(
      'yeni',
      createdAt: DateTime(2027, 1, 20),
      title: 'Yeni',
    );
    await addNotification(
      'orta',
      createdAt: DateTime(2027, 1, 12),
      title: 'Orta',
    );
    await addNotification(
      'baskasi',
      userId: 'u2',
      createdAt: DateTime(2027, 1, 25),
    );

    final all = await repository
        .watchNotifications(userId: 'u1', limit: 20)
        .first;
    final firstTwo = await repository
        .watchNotifications(userId: 'u1', limit: 2)
        .first;

    expect(all.map((n) => n.title).toList(), ['Yeni', 'Orta', 'Eski']);
    expect(firstTwo.map((n) => n.title).toList(), ['Yeni', 'Orta']);
  });

  test('AC-12.4 okunmamış sayısı canlı değişir', () async {
    await addNotification('n1');
    await addNotification('n2', isRead: true);
    final counts = <int>[];
    final subscription = repository.watchUnreadCount('u1').listen(counts.add);
    await Future<void>.delayed(Duration.zero);

    await addNotification('n3');
    await Future<void>.delayed(Duration.zero);
    await repository.markAllRead('u1');
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(counts.first, 1);
    expect(counts, contains(2));
    expect(counts.last, 0);
  });
}
