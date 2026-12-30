// P-5.4 – Çalışma saati kuralı ve salon ayarlarının kaydı (AC-5.8, AC-5.9)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/gym_rules.dart';
import 'package:yenifit/models/gym.dart';
import 'package:yenifit/repositories/gym_repository.dart';

void main() {
  DayHours day(String open, String close, {bool closed = false}) =>
      DayHours(open: open, close: close, closed: closed);

  test('AC-5.8 "HH:mm" metni dakikaya çevrilerek karşılaştırılır', () {
    expect(GymSettingsRules.minutesOf('00:00'), 0);
    expect(GymSettingsRules.minutesOf('07:30'), 450);
    expect(GymSettingsRules.minutesOf('23:59'), 1439);
    expect(GymSettingsRules.minutesOf('24:00'), isNull);
    expect(GymSettingsRules.minutesOf('7:30'), isNull);
    expect(GymSettingsRules.minutesOf('ab:cd'), isNull);
    expect(GymSettingsRules.timeText(7, 5), '07:05');
  });

  test('AC-5.8 kapanış açılıştan önce ya da açılışa eşitse hata', () {
    expect(GymSettingsRules.isValidDay(day('07:00', '23:00')), isTrue);
    expect(GymSettingsRules.isValidDay(day('09:00', '08:59')), isFalse);
    expect(GymSettingsRules.isValidDay(day('09:00', '09:00')), isFalse);
    // Metin karşılaştırması yanıltıcı olurdu; dakikaya çevrildiği için doğru.
    expect(GymSettingsRules.isValidDay(day('09:30', '10:00')), isTrue);
  });

  test('AC-5.8 "kapalı" günde saat denetlenmez', () {
    expect(
      GymSettingsRules.isValidDay(day('23:00', '07:00', closed: true)),
      isTrue,
    );
    expect(
      GymSettingsRules.workingHoursError({
        'mon': day('07:00', '23:00'),
        'sun': day('18:00', '09:00', closed: true),
      }),
      isNull,
    );
    expect(
      GymSettingsRules.workingHoursError({
        'mon': day('07:00', '23:00'),
        'tue': day('18:00', '09:00'),
      }),
      'Kapanış saati açılış saatinden sonra olmalıdır.',
    );
  });

  test('AC-5.9 ayar kaydı sahip, durum ve doluluk alanlarına dokunmaz; ad '
      'değişince arama alanı da güncellenir', () async {
    final firestore = FakeFirebaseFirestore();
    await firestore.collection('gyms').doc('g1').set({
      'name': 'Güç Spor',
      'nameLower': 'güç spor',
      'ownerId': 'sahip1',
      'applicationId': 'sahip1',
      'description': 'Eski açıklama',
      'city': 'Gaziantep',
      'address': 'Eski adres bilgisi',
      'phone': '3421234567',
      'themeColor': '#F4511E',
      'currentOccupancy': 12,
      'status': 'active',
      'settings': GymSettings.defaults().toMap(),
    });
    final repository = GymRepository(firestore);
    final gym = (await repository.watchGym('g1').first)!;

    await repository.updateSettings(
      Gym(
        id: gym.id,
        name: ' IŞIK Spor ',
        nameLower: 'eski',
        ownerId: 'baskasi',
        applicationId: 'baskasi',
        city: 'İzmir',
        address: 'Yeni adres bilgisi',
        phone: '2321234567',
        themeColor: '#1976D2',
        workingHours: {'mon': day('08:00', '22:00')},
        settings: gym.settings.copyWith(capacity: 250, freezeMaxDays: 15),
        currentOccupancy: 0,
        status: gym.status,
      ),
    );

    final data = (await firestore.collection('gyms').doc('g1').get()).data()!;
    expect(data['name'], 'IŞIK Spor');
    expect(data['nameLower'], 'ışık spor');
    expect(data['city'], 'İzmir');
    expect(data['themeColor'], '#1976D2');
    expect(data.containsKey('description'), isFalse);
    expect((data['settings'] as Map)['capacity'], 250);
    expect((data['settings'] as Map)['freezeMaxDays'], 15);
    expect(((data['workingHours'] as Map)['mon'] as Map)['open'], '08:00');
    // Korunan alanlar:
    expect(data['ownerId'], 'sahip1');
    expect(data['applicationId'], 'sahip1');
    expect(data['status'], 'active');
    expect(data['currentOccupancy'], 12);
  });
}
