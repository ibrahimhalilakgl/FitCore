// P-6.3 – Üyeler listesinin satırları, süzgeçleri ve üye sorgusu (AC-6.16)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/membership.dart';
import 'package:yenifit/repositories/user_repository.dart';

import 'membership_test_data.dart';

void main() {
  final now = DateTime(2027, 1, 20, 10);
  AppUser user(String id, String name) => AppUser(
    id: id,
    email: '$id@ornek.com',
    fullName: name,
    fullNameLower: name.toLowerCase(),
    role: UserRole.member,
    gymId: 'g1',
    isActive: true,
  );
  Membership membership(
    String memberId,
    DateTime start,
    DateTime end, {
    MembershipStatus status = MembershipStatus.active,
    DateTime? freezeStart,
  }) => Membership(
    id: 'm_$memberId',
    gymId: 'g1',
    memberId: memberId,
    memberName: memberId,
    packageId: 'p1',
    packageName: 'Aylık',
    durationDays: 30,
    price: 1500,
    startDate: start,
    endDate: end,
    status: status,
    frozenDaysUsed: 0,
    createdBy: 'sahip1',
    freezeStartDate: freezeStart,
  );
  DateTime end(int month, int day) =>
      DateTime(2027, month, day, 23, 59, 59, 999);

  final users = [
    user('etkin', 'Ayşe Etkin'),
    user('bitecek', 'Burak Bitecek'),
    user('donuk', 'Deniz Donuk'),
    user('dolmus', 'Emre Dolmuş'),
    user('dolmus2', 'Fatma Eski'),
    user('yok', 'Gül Yok'),
    user('ileri', 'Hakan İleri'),
  ];
  final memberships = [
    membership('etkin', DateTime(2027, 1, 10), end(2, 8)),
    membership('bitecek', DateTime(2026, 12, 25), end(1, 23)),
    membership(
      'donuk',
      DateTime(2027, 1, 1),
      end(1, 30),
      status: MembershipStatus.frozen,
      freezeStart: DateTime(2027, 1, 11),
    ),
    membership(
      'dolmus',
      DateTime(2026, 12, 1),
      end(12 - 12 + 1, 5),
      status: MembershipStatus.expired,
    ),
    // Durumu hâlâ active ama bitişi geçmiş: süresi dolmuş sayılır.
    membership('dolmus2', DateTime(2026, 12, 15), end(1, 13)),
    membership('ileri', DateTime(2027, 1, 25), end(2, 23)),
  ];
  List<MemberRow> rows() => MemberRows.build(users, memberships, now);
  List<String> ids(MemberFilter filter) => [
    for (final row in MemberRows.filter(rows(), filter)) row.user.id,
  ];

  test('AC-6.16 her üyenin durumu üyelik kayıtlarıyla eşleştirilerek '
      'belirlenir', () {
    expect(
      {for (final row in rows()) row.user.id: row.status},
      {
        'etkin': MemberDisplayStatus.active,
        'bitecek': MemberDisplayStatus.expiringSoon,
        'donuk': MemberDisplayStatus.frozen,
        'dolmus': MemberDisplayStatus.expired,
        'dolmus2': MemberDisplayStatus.expired,
        'yok': MemberDisplayStatus.none,
        'ileri': MemberDisplayStatus.active,
      },
    );
  });

  test('AC-6.16 her süzgeç yalnızca eşleşen üyeleri gösterir', () {
    expect(ids(MemberFilter.all), hasLength(7));
    expect(ids(MemberFilter.active), ['etkin', 'bitecek', 'ileri']);
    expect(ids(MemberFilter.expiringSoon), ['bitecek']);
    expect(ids(MemberFilter.frozen), ['donuk']);
    expect(ids(MemberFilter.expired), ['dolmus', 'dolmus2']);
    expect(ids(MemberFilter.none), ['yok']);
  });

  test('AC-6.16 satırın alt metni paket adını ve süre bilgisini taşır', () {
    String? subtitle(String id) => MemberRows.subtitle(
      rows().firstWhere((row) => row.user.id == id),
      now,
      (date) => '${date.day}.${date.month}.${date.year}',
    );

    expect(subtitle('etkin'), 'Aylık • 20 gün kaldı');
    expect(subtitle('bitecek'), 'Aylık • 4 gün kaldı');
    expect(subtitle('donuk'), 'Aylık • 20 gün kaldı');
    expect(subtitle('dolmus2'), 'Aylık • 7 gün önce bitti');
    expect(subtitle('ileri'), 'Aylık • 25.1.2027 tarihinde başlıyor');
    expect(subtitle('yok'), isNull);
  });

  test('AC-6.16 salonun üyeleri ada göre sıralı gelir ve ada göre aranır; '
      'antrenörler ve başka salonun üyeleri gelmez', () async {
    final firestore = FakeFirebaseFirestore();
    await seedMember(firestore, 'u1', 'Zeynep Ak');
    await seedMember(firestore, 'u2', 'Ali Kaya');
    await seedMember(firestore, 'u3', 'Alper Demir');
    await seedMember(firestore, 'u4', 'Antrenör Can', role: 'trainer');
    await seedMember(firestore, 'u5', 'Ali Öteki', gymId: 'g2');
    final repository = UserRepository(firestore);

    final all = await repository.watchGymMembers(gymId: 'g1').first;
    final searched = await repository
        .watchGymMembers(gymId: 'g1', search: 'AL')
        .first;

    expect(all.map((u) => u.id).toList(), ['u2', 'u3', 'u1']);
    expect(searched.map((u) => u.id).toList(), ['u2', 'u3']);
  });
}
