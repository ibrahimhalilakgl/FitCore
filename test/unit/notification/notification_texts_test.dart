// P-12.1 – Bildirim metin şablonları testi (AC-12.1)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yenifit/core/constants/notification_texts.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  // 20 Ocak 2027 Çarşamba, 10:00
  final start = DateTime(2027, 1, 20, 10);

  test('AC-12.1 salon başvurusu sonucu metinleri', () {
    final approved = NotificationTexts.gymApproved('Güç Spor');
    expect(approved.title, 'Salon başvurunuz onaylandı');
    expect(
      approved.body,
      "Güç Spor artık YeniFit'te. Salon ayarlarınızı tamamlayın.",
    );

    final rejected = NotificationTexts.gymRejected('Adres bilgisi eksik');
    expect(rejected.title, 'Salon başvurunuz reddedildi');
    expect(rejected.body, 'Neden: Adres bilgisi eksik');
  });

  test('AC-12.1 üyelik metinleri: paket adı, tarih, gün sayısı ve neden '
      'yerine yerleşir', () {
    final granted = NotificationTexts.membershipGranted(
      '3 Aylık',
      DateTime(2027, 4, 9),
    );
    expect(granted.title, 'Üyeliğiniz başladı');
    expect(
      granted.body,
      '3 Aylık üyeliğiniz 9 Nisan 2027 tarihine kadar geçerli.',
    );

    final frozen = NotificationTexts.membershipFrozen();
    expect(frozen.title, 'Üyeliğiniz donduruldu');
    expect(
      frozen.body,
      'Üyeliğiniz yeniden başlatılana kadar salona giriş yapamazsınız.',
    );

    final resumed = NotificationTexts.membershipResumed(DateTime(2027, 2, 14));
    expect(resumed.title, 'Üyeliğiniz yeniden başladı');
    expect(resumed.body, 'Yeni bitiş tarihiniz: 14 Şubat 2027.');

    final cancelled = NotificationTexts.membershipCancelled('Ödeme alınamadı');
    expect(cancelled.title, 'Üyeliğiniz iptal edildi');
    expect(cancelled.body, 'Neden: Ödeme alınamadı');

    final expiring = NotificationTexts.membershipExpiring(5);
    expect(expiring.title, 'Üyeliğiniz bitmek üzere');
    expect(expiring.body, 'Üyeliğinizin bitmesine 5 gün kaldı.');
  });

  test('AC-12.1 antrenör ataması metni', () {
    final assigned = NotificationTexts.trainerAssigned();
    expect(assigned.title, 'Antrenör olarak atandınız');
    expect(assigned.body, 'Profilinizi ve müsaitlik saatlerinizi tanımlayın.');
  });

  test('AC-12.1 randevu metinleri: ad, gün ve saat yerine yerleşir', () {
    final requested = NotificationTexts.appointmentRequested('Ali Kaya', start);
    expect(requested.title, 'Yeni randevu talebi');
    expect(requested.body, 'Ali Kaya, 20 Ocak Çar, 10:00 için randevu istedi.');

    final approved = NotificationTexts.appointmentApproved(
      'Deniz Antrenör',
      start,
    );
    expect(approved.title, 'Randevunuz onaylandı');
    expect(
      approved.body,
      'Deniz Antrenör ile 20 Ocak Çar, 10:00 randevunuz onaylandı.',
    );

    final rejected = NotificationTexts.appointmentRejected(
      'Deniz Antrenör',
      start,
    );
    expect(rejected.title, 'Randevu talebiniz reddedildi');
    expect(
      rejected.body,
      'Deniz Antrenör, 20 Ocak Çar, 10:00 talebinizi reddetti.',
    );
  });

  test('AC-12.1 randevu iptali: neden girildiyse metnin sonuna eklenir', () {
    final plain = NotificationTexts.appointmentCancelled(start);
    expect(plain.title, 'Randevu iptal edildi');
    expect(plain.body, '20 Ocak Çar, 10:00 randevusu iptal edildi.');

    final withReason = NotificationTexts.appointmentCancelled(
      start,
      reason: ' Hastayım ',
    );
    expect(
      withReason.body,
      '20 Ocak Çar, 10:00 randevusu iptal edildi. Neden: Hastayım',
    );
    expect(
      NotificationTexts.appointmentCancelled(start, reason: '   ').body,
      plain.body,
    );
  });

  test('AC-12.1 program ve takviye planı metinleri', () {
    final program = NotificationTexts.programAssigned(
      'Deniz Antrenör',
      'Kas Kazanım',
    );
    expect(program.title, 'Yeni antrenman programınız hazır');
    expect(
      program.body,
      'Deniz Antrenör sizin için "Kas Kazanım" programını hazırladı.',
    );

    final plan = NotificationTexts.supplementPlanAssigned('Deniz Antrenör');
    expect(plan.title, 'Yeni takviye planınız hazır');
    expect(plan.body, 'Deniz Antrenör sizin için bir takviye planı hazırladı.');
  });

  test('AC-12.1 bildirim başlıkları yalnızca notification_texts.dart içinde '
      'yazılıdır (BR-NTF-02)', () {
    // Şablonların ürettiği başlıklar, bildirim oluşturan kodda düz metin
    // olarak geçmemelidir; böylece metinler tek yerde kalır.
    final titles = [
      NotificationTexts.gymApproved('x').title,
      NotificationTexts.gymRejected('x').title,
      NotificationTexts.membershipGranted('x', start).title,
      NotificationTexts.membershipFrozen().title,
      NotificationTexts.membershipResumed(start).title,
      NotificationTexts.membershipCancelled('x').title,
      NotificationTexts.membershipExpiring(1).title,
      NotificationTexts.trainerAssigned().title,
      NotificationTexts.appointmentRequested('x', start).title,
      NotificationTexts.appointmentApproved('x', start).title,
      NotificationTexts.appointmentRejected('x', start).title,
      NotificationTexts.appointmentCancelled(start).title,
      NotificationTexts.programAssigned('x', 'y').title,
      NotificationTexts.supplementPlanAssigned('x').title,
    ];
    expect(titles.toSet(), hasLength(14));

    final offenders = <String>[];
    // Bildirimi oluşturan katmanlar taranır. (Modeldeki bildirim türü
    // etiketleri başlık değildir; taramaya girmez.)
    final files = [
      for (final folder in const ['repositories', 'providers', 'services'])
        ...Directory('lib/$folder')
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart')),
    ];
    expect(files, isNotEmpty);
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final title in titles) {
        if (source.contains("'$title'")) offenders.add('${file.path}: $title');
      }
    }
    expect(offenders, isEmpty);
  });
}
