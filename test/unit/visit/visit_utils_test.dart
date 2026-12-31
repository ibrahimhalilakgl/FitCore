// P-7.1 – Giriş-çıkış saf işlevlerinin testleri (AC-7.1 – AC-7.6)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/visit_utils.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/gym_visit.dart';
import 'package:yenifit/models/membership.dart';

void main() {
  final now = DateTime(2027, 1, 20, 10);
  const member = AppUser(
    id: 'u1',
    email: 'u1@ornek.com',
    fullName: 'Ali Kaya',
    fullNameLower: 'ali kaya',
    role: UserRole.member,
    gymId: 'g1',
    isActive: true,
  );
  Membership membership({
    required DateTime start,
    required DateTime end,
    MembershipStatus status = MembershipStatus.active,
    String id = 'm1',
  }) => Membership(
    id: id,
    gymId: 'g1',
    memberId: 'u1',
    memberName: 'Ali Kaya',
    packageId: 'p1',
    packageName: 'Aylık',
    durationDays: 30,
    price: 1500,
    startDate: start,
    endDate: end,
    status: status,
    frozenDaysUsed: 0,
    createdBy: 'sahip1',
    freezeStartDate: status == MembershipStatus.frozen ? start : null,
  );
  final valid = membership(
    start: DateTime(2027, 1, 1),
    end: DateTime(2027, 1, 30, 23, 59, 59, 999),
  );
  final openVisit = GymVisit(
    id: 'v1',
    gymId: 'g1',
    memberId: 'u1',
    memberName: 'Ali Kaya',
    membershipId: 'm1',
    checkInAt: DateTime(2027, 1, 20, 9),
    method: VisitMethod.qr,
    autoClosed: false,
    createdBy: 'sahip1',
  );
  VisitDecision evaluate({
    AppUser who = member,
    List<Membership> memberships = const [],
    GymVisit? open,
  }) => VisitUtils.evaluateVisit(
    member: who,
    staffGymId: 'g1',
    memberships: memberships,
    openVisit: open,
    now: now,
  );
  String reasonOf(VisitDecision decision) => (decision as VisitRejected).reason;

  test('AC-7.1 QR içeriği geçerli biçimde uid döndürür', () {
    expect(VisitUtils.buildQrContent('abc123XYZ'), 'yenifit:member:abc123XYZ');
    expect(VisitUtils.parseQrContent('yenifit:member:abc123XYZ'), 'abc123XYZ');
    // Üretilen içerik geri okunabilir.
    expect(VisitUtils.parseQrContent(VisitUtils.buildQrContent('u1')), 'u1');
    // Baştaki ve sondaki boşluk okuma hatası sayılmaz.
    expect(VisitUtils.parseQrContent(' yenifit:member:u1\n'), 'u1');
  });

  test('AC-7.1 farklı biçimdeki içerik null döndürür', () {
    for (final text in [
      null,
      '',
      'u1',
      'yenifit:member:',
      'yenifit:trainer:u1',
      'YENIFIT:MEMBER:u1',
      'https://ornek.com/yenifit:member:u1',
      'yenifit:member:u1/başka',
      'yenifit:member:u 1',
    ]) {
      expect(VisitUtils.parseQrContent(text), isNull, reason: '$text');
    }
  });

  test('AC-7.2 doluluk etiketi sınır değerlerde doğrudur', () {
    expect(VisitUtils.occupancyLevel(0, 100), OccupancyLevel.calm);
    expect(VisitUtils.occupancyLevel(59, 100), OccupancyLevel.calm);
    expect(VisitUtils.occupancyLevel(60, 100), OccupancyLevel.normal);
    expect(VisitUtils.occupancyLevel(85, 100), OccupancyLevel.normal);
    expect(VisitUtils.occupancyLevel(86, 100), OccupancyLevel.busy);
    expect(VisitUtils.occupancyLevel(130, 100), OccupancyLevel.busy);
    // Kapasitesi 100 olmayan salonda da oran doğru hesaplanır.
    expect(VisitUtils.occupancyLevel(29, 50), OccupancyLevel.calm);
    expect(VisitUtils.occupancyLevel(30, 50), OccupancyLevel.normal);
    expect(VisitUtils.occupancyLevel(43, 50), OccupancyLevel.busy);
    expect(OccupancyLevel.calm.label, 'Sakin');
    expect(OccupancyLevel.normal.label, 'Normal');
    expect(OccupancyLevel.busy.label, 'Yoğun');
  });

  test('AC-7.3 geçerli üyeliği olan ve içeride olmayan üye için sonuç '
      'giriştir', () {
    final expired = membership(
      id: 'eski',
      start: DateTime(2026, 11, 1),
      end: DateTime(2026, 11, 30, 23, 59, 59, 999),
      status: MembershipStatus.expired,
    );

    final decision = evaluate(memberships: [expired, valid]);

    expect(decision, isA<VisitCheckIn>());
    expect((decision as VisitCheckIn).membership.id, 'm1');
  });

  test('AC-7.4 açık kaydı olan üye için sonuç çıkıştır; çıkışta üyelik '
      'aranmaz', () {
    final withMembership = evaluate(memberships: [valid], open: openVisit);
    // Üyeliği bu arada bitmiş olsa bile içerideki üye çıkış yapabilir.
    final withoutMembership = evaluate(open: openVisit);

    expect((withMembership as VisitCheckOut).visit.id, 'v1');
    expect(withoutMembership, isA<VisitCheckOut>());
  });

  test('AC-7.5 geçerli üyelik yokken ret doğru nedenle döner', () {
    final expired = membership(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 30, 23, 59, 59, 999),
      status: MembershipStatus.expired,
    );
    // Durumu hâlâ active ama bitişi dün geçmiş.
    final endedYesterday = membership(
      start: DateTime(2026, 12, 21),
      end: DateTime(2027, 1, 19, 23, 59, 59, 999),
    );
    final frozen = membership(
      start: DateTime(2027, 1, 1),
      end: DateTime(2027, 1, 30, 23, 59, 59, 999),
      status: MembershipStatus.frozen,
    );
    final future = membership(
      start: DateTime(2027, 1, 21),
      end: DateTime(2027, 2, 19, 23, 59, 59, 999),
    );
    final cancelled = membership(
      start: DateTime(2027, 1, 1),
      end: DateTime(2027, 1, 30, 23, 59, 59, 999),
      status: MembershipStatus.cancelled,
    );

    expect(reasonOf(evaluate()), 'Üyeliği yok');
    expect(reasonOf(evaluate(memberships: [cancelled])), 'Üyeliği yok');
    expect(
      reasonOf(evaluate(memberships: [expired])),
      'Üyeliğinin süresi dolmuş',
    );
    expect(
      reasonOf(evaluate(memberships: [endedYesterday])),
      'Üyeliğinin süresi dolmuş',
    );
    expect(reasonOf(evaluate(memberships: [frozen])), 'Üyeliği dondurulmuş');
    expect(
      reasonOf(evaluate(memberships: [future])),
      'Üyeliği henüz başlamamış',
    );
    // Eski üyeliği bitmiş, yenisi yarın başlayacak üye.
    expect(
      reasonOf(evaluate(memberships: [expired, future])),
      'Üyeliği henüz başlamamış',
    );
  });

  test('AC-7.6 başka salonun üyesi ve salonsuz kullanıcı reddedilir', () {
    const message = 'Bu kullanıcı salonunuzun üyesi değil.';
    const noGym = AppUser(
      id: 'u9',
      email: 'u9@ornek.com',
      fullName: 'Salonsuz',
      fullNameLower: 'salonsuz',
      role: UserRole.member,
      isActive: true,
    );

    expect(
      reasonOf(
        evaluate(
          who: member.copyWith(gymId: 'g2'),
          memberships: [valid],
        ),
      ),
      message,
    );
    expect(reasonOf(evaluate(who: noGym)), message);
    // Başka salonun üyesi içeride görünse bile çıkış yaptırılmaz.
    expect(
      reasonOf(
        evaluate(
          who: member.copyWith(gymId: 'g2'),
          open: openVisit,
        ),
      ),
      message,
    );
  });

  test('AC-7.4 kalış süresi saat ve dakika olarak yazılır', () {
    expect(VisitUtils.stayText(const Duration(minutes: 45)), '45 dk');
    expect(
      VisitUtils.stayText(const Duration(hours: 1, minutes: 25)),
      '1 sa 25 dk',
    );
    expect(VisitUtils.stayText(const Duration(hours: 2)), '2 sa 0 dk');
    expect(VisitUtils.stayText(const Duration(seconds: 30)), '0 dk');
    expect(VisitUtils.stayText(const Duration(minutes: -5)), '0 dk');
  });
}
