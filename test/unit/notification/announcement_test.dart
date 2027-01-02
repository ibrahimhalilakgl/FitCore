// P-12.3 – Duyuru kuralları ve repository'si testi (AC-12.2, AC-12.3)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/announcement_utils.dart';
import 'package:yenifit/models/announcement.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/announcement_repository.dart';

import '../appointment/appointment_test_data.dart';

Announcement announcement(
  String id, {
  String gymId = 'g1',
  Audience audience = Audience.all,
  bool isPinned = false,
  DateTime? publishedAt,
}) => Announcement(
  id: id,
  gymId: gymId,
  title: 'Duyuru $id',
  body: 'Duyurunun metni burada yazar.',
  audience: audience,
  isPinned: isPinned,
  publishedAt: publishedAt ?? DateTime(2027, 1, 10),
  createdBy: 'sahip1',
  createdByName: 'Salon Sahibi',
);

void main() {
  final all = [
    announcement('herkes'),
    announcement('uyeler', audience: Audience.members),
    announcement('antrenorler', audience: Audience.trainers),
  ];

  List<String> idsFor(UserRole? role, Iterable<String> permissions) => [
    for (final item in AnnouncementUtils.visibleTo(
      all,
      role: role,
      permissions: permissions.toSet(),
    ))
      item.id,
  ];

  test('AC-12.2 üye "Antrenörler" duyurusunu, antrenör "Üyeler" duyurusunu '
      'görmez; salon yöneticisi hepsini görür', () {
    expect(idsFor(UserRole.member, Permissions.member), ['herkes', 'uyeler']);
    expect(idsFor(UserRole.trainer, trainerRolePermissions), [
      'herkes',
      'antrenorler',
    ]);
    expect(idsFor(UserRole.gymOwner, Permissions.gym), [
      'herkes',
      'uyeler',
      'antrenorler',
    ]);
    // Sistem duyurusu yazabilen platform yöneticisi de hepsini görür.
    expect(
      idsFor(UserRole.superAdmin, [Permissions.announcementManageGlobal]),
      hasLength(3),
    );
    // Duyuru yazamayan başka bir rol yalnızca herkese açık olanı görür.
    expect(idsFor(UserRole.gymOwner, const []), ['herkes']);
    expect(idsFor(null, const []), ['herkes']);
  });

  test('AC-12.3 üç sabit duyuru varken canPin false döner', () {
    final two = [
      announcement('a', isPinned: true),
      announcement('b', isPinned: true),
      announcement('c'),
    ];
    final three = [...two, announcement('d', isPinned: true)];

    expect(AnnouncementUtils.canPin(two, gymId: 'g1'), isTrue);
    expect(AnnouncementUtils.canPin(three, gymId: 'g1'), isFalse);
    // Zaten sabit olan duyuru düzenlenirken sayıya katılmaz.
    expect(AnnouncementUtils.canPin(three, gymId: 'g1', exceptId: 'd'), isTrue);
    // Sınır salon bazındadır: başka salonun ve sistemin sabitleri sayılmaz.
    final mixed = [
      ...two,
      announcement('x', gymId: 'g2', isPinned: true),
      announcement('y', gymId: 'global', isPinned: true),
    ];
    expect(AnnouncementUtils.canPin(mixed, gymId: 'g1'), isTrue);
  });

  test('AC-12.3 sabitlenenler üstte, sonra yeniden eskiye sıralanır', () {
    final sorted = AnnouncementUtils.sort([
      announcement('eski', publishedAt: DateTime(2027, 1, 1)),
      announcement(
        'sabitEski',
        isPinned: true,
        publishedAt: DateTime(2026, 12, 1),
      ),
      announcement('yeni', publishedAt: DateTime(2027, 1, 20)),
      announcement(
        'sabitYeni',
        isPinned: true,
        publishedAt: DateTime(2027, 1, 5),
      ),
    ]);

    expect(sorted.map((a) => a.id).toList(), [
      'sabitYeni',
      'sabitEski',
      'yeni',
      'eski',
    ]);
  });

  test(
    'AC-12.2 duyuruyu yalnızca kendi salonunun yetkili kullanıcısı yönetir',
    () {
      final gym = {Permissions.announcementManageGym};

      expect(
        AnnouncementUtils.canManage(
          announcement('a'),
          permissions: gym,
          gymId: 'g1',
        ),
        isTrue,
      );
      expect(
        AnnouncementUtils.canManage(
          announcement('a', gymId: 'g2'),
          permissions: gym,
          gymId: 'g1',
        ),
        isFalse,
      );
      final system = announcement('s', gymId: 'global');
      expect(AnnouncementUtils.isSystem(system), isTrue);
      expect(
        AnnouncementUtils.canManage(system, permissions: gym, gymId: 'g1'),
        isFalse,
      );
      expect(
        AnnouncementUtils.canManage(
          announcement('a'),
          permissions: Permissions.member.toSet(),
          gymId: 'g1',
        ),
        isFalse,
      );
    },
  );

  test('AC-12.2 duyuru formu doğrulayıcıları', () {
    expect(AnnouncementValidators.title(''), 'Bu alan zorunludur.');
    expect(
      AnnouncementValidators.title('ab'),
      'Başlık 3 ile 80 karakter arasında olmalıdır.',
    );
    expect(AnnouncementValidators.title('a' * 81), isNotNull);
    expect(AnnouncementValidators.title('Bayram tatili'), isNull);
    expect(AnnouncementValidators.body('   '), 'Bu alan zorunludur.');
    expect(
      AnnouncementValidators.body('kısa'),
      'Metin 10 ile 1000 karakter arasında olmalıdır.',
    );
    expect(AnnouncementValidators.body('a' * 1001), isNotNull);
    expect(AnnouncementValidators.body('Salon bayramda kapalıdır.'), isNull);
    expect(AnnouncementValidators.audience(null), 'Bu alan zorunludur.');
    expect(AnnouncementValidators.audience(Audience.members), isNull);
  });

  group('repository', () {
    late FakeFirebaseFirestore firestore;
    late AnnouncementRepository repository;
    final now = DateTime(2027, 1, 20, 10);

    Future<void> seed(
      String id, {
      String gymId = 'g1',
      bool isPinned = false,
      DateTime? publishedAt,
    }) {
      return firestore
          .collection('announcements')
          .doc(id)
          .set(
            announcement(
              id,
              gymId: gymId,
              isPinned: isPinned,
              publishedAt: publishedAt,
            ).toMap(),
          );
    }

    Future<void> add({bool isPinned = false, String title = 'Bayram tatili'}) {
      return repository.addAnnouncement(
        actor: owner,
        title: '  $title ',
        body: 'Salon bayramda kapalıdır.',
        audience: Audience.members,
        isPinned: isPinned,
        now: now,
      );
    }

    Matcher validation(String message) => throwsA(
      isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
    );

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repository = AnnouncementRepository(firestore);
      await seedTrainerGym(firestore);
    });

    test('AC-12.2 duyuru yayınlayanın salonuna, adıyla ve yayın zamanıyla '
        'yazılır; bildirim oluşturulmaz', () async {
      await add();

      final data = (await firestore.collection('announcements').get())
          .docs
          .single
          .data();
      expect(data['gymId'], 'g1');
      expect(data['title'], 'Bayram tatili');
      expect(data['body'], 'Salon bayramda kapalıdır.');
      expect(data['audience'], 'members');
      expect(data['isPinned'], isFalse);
      expect(data['publishedAt'], Timestamp.fromDate(now));
      expect(data['createdBy'], 'sahip1');
      expect(data['createdByName'], 'Salon Sahibi');
      // BR-NTF-11
      expect((await firestore.collection('notifications').get()).docs, isEmpty);
    });

    test('AC-12.3 dördüncü duyuru sabitlenemez: "En fazla 3 duyuru '
        'sabitleyebilirsiniz."', () async {
      for (final id in ['a', 'b', 'c']) {
        await seed(id, isPinned: true);
      }
      await seed('d');
      // Başka salonun sabit duyurusu sınırı etkilemez.
      await seed('x', gymId: 'g2', isPinned: true);

      await expectLater(
        add(isPinned: true),
        validation('En fazla 3 duyuru sabitleyebilirsiniz.'),
      );
      final existing = Announcement.fromMap(
        'd',
        (await firestore.collection('announcements').doc('d').get()).data()!,
      );
      await expectLater(
        repository.updateAnnouncement(
          announcement: existing,
          title: existing.title,
          body: existing.body,
          audience: existing.audience,
          isPinned: true,
        ),
        validation('En fazla 3 duyuru sabitleyebilirsiniz.'),
      );
      expect(
        (await firestore.collection('announcements').get()).docs,
        hasLength(5),
      );
      // Sabitlenmeden yayınlanabilir.
      await add();
      expect(
        (await firestore.collection('announcements').get()).docs,
        hasLength(6),
      );
    });

    test(
      'AC-12.2 duyuru güncellenir: salonu, yayın zamanı ve yayınlayanı '
      'değişmez; sabit duyuru yeniden kaydedilebilir; duyuru silinir',
      () async {
        for (final id in ['a', 'b', 'c']) {
          await seed(id, isPinned: true);
        }
        final existing = Announcement.fromMap(
          'a',
          (await firestore.collection('announcements').doc('a').get()).data()!,
        );

        await repository.updateAnnouncement(
          announcement: existing,
          title: 'Yeni başlık',
          body: 'Yeni metin burada yazar.',
          audience: Audience.trainers,
          isPinned: true,
        );

        final data =
            (await firestore.collection('announcements').doc('a').get())
                .data()!;
        expect(data['title'], 'Yeni başlık');
        expect(data['audience'], 'trainers');
        expect(data['isPinned'], isTrue);
        expect(data['gymId'], 'g1');
        expect(data['publishedAt'], Timestamp.fromDate(DateTime(2027, 1, 10)));
        expect(data['createdBy'], 'sahip1');

        await repository.deleteAnnouncement('a');
        expect(
          (await firestore.collection('announcements').doc('a').get()).exists,
          isFalse,
        );
      },
    );

    test('AC-12.2 salonun ve sistemin duyuruları birlikte gelir: sabitlenenler '
        'üstte, sonra yeniden eskiye; başka salonunki gelmez', () async {
      await seed('eski', publishedAt: DateTime(2027, 1, 1));
      await seed('sabit', isPinned: true, publishedAt: DateTime(2026, 12, 1));
      await seed('sistem', gymId: 'global', publishedAt: DateTime(2027, 1, 15));
      await seed('baskaSalon', gymId: 'g2', publishedAt: DateTime(2027, 1, 18));

      final own = await repository.watchAnnouncements(gymId: 'g1').first;
      final noGym = await repository.watchAnnouncements().first;

      expect(own.map((a) => a.id).toList(), ['sabit', 'sistem', 'eski']);
      // Salonu olmayan kullanıcı yalnızca sistem duyurusunu görür.
      expect(noGym.map((a) => a.id).toList(), ['sistem']);
    });
  });
}
