// P-2.2 – Salon ayarları ve baş harf testleri (AC-2.5)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/gym.dart';

void main() {
  test('AC-2.5 GymSettings.defaults docs/04 teki varsayılanlarla aynıdır', () {
    // docs/04 Bölüm 4.4'teki ikinci tablo: | `capacity` | number | 100 | ... |
    final documented = <String, String>{};
    for (final line in File('docs/04-database-design.md').readAsLinesSync()) {
      final row = RegExp(
        r'^\| `([A-Za-z.]+)` \| (?:number|boolean) \| (\d+|true|false) \|',
      ).firstMatch(line);
      if (row != null) documented[row.group(1)!] = row.group(2)!;
    }
    final defaults = GymSettings.defaults();

    expect(documented, {
      'capacity': '${defaults.capacity}',
      'freezeMaxDays': '${defaults.freezeMaxDays}',
      'appointmentCancelHours': '${defaults.appointmentCancelHours}',
      'sessionDurationMinutes': '${defaults.sessionDurationMinutes}',
      'modules.ptAppointments': '${defaults.modules.ptAppointments}',
      'modules.supplements': '${defaults.modules.supplements}',
    });
  });

  test('AC-2.5 eksik ayar alanı varsayılan değerini alır', () {
    final settings = GymSettings.fromMap(const {'capacity': 250});

    expect(settings.capacity, 250);
    expect(settings.freezeMaxDays, 30);
    expect(settings.appointmentCancelHours, 12);
    expect(settings.sessionDurationMinutes, 60);
    expect(settings.modules.ptAppointments, isTrue);
    expect(settings.modules.supplements, isTrue);
  });

  test('AC-2.5 AppUser.initials baş harfleri Türkçe büyük harfle verir', () {
    AppUser user(String fullName) => AppUser(
      id: 'u1',
      email: 'uye@yenifit.com',
      fullName: fullName,
      fullNameLower: fullName.toLowerCase(),
      role: UserRole.member,
      isActive: true,
    );

    expect(user('ibrahim halil akgül').initials, 'İA');
    expect(user('Ayşe Kaya').initials, 'AK');
    expect(user('ışık').initials, 'I');
    expect(user('  ').initials, '?');
  });
}
