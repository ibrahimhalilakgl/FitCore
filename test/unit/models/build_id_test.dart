// P-2.4 – Anlamlı kayıt kimliklerinin testi (AC-2.6)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/appointment_slot.dart';
import 'package:yenifit/models/trainer_client.dart';

void main() {
  test('AC-2.6 TrainerClient.buildId "{trainerId}_{memberId}" üretir', () {
    expect(TrainerClient.buildId('antrenor1', 'uye7'), 'antrenor1_uye7');
  });

  test('AC-2.6 AppointmentSlot.buildId "{trainerId}_{slotKey}" üretir', () {
    expect(
      AppointmentSlot.buildId('antrenor1', '202612091130'),
      'antrenor1_202612091130',
    );
  });

  test('AC-2.6 aynı antrenör ve saat her zaman aynı kimliği verir', () {
    expect(
      AppointmentSlot.buildId('antrenor1', '202612091130'),
      AppointmentSlot.buildId('antrenor1', '202612091130'),
    );
    expect(
      AppointmentSlot.buildId('antrenor1', '202612091130'),
      isNot(AppointmentSlot.buildId('antrenor2', '202612091130')),
    );
  });
}
