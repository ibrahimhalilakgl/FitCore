// P-12.1 – Bildirim başlık ve metin şablonları
// (docs/modules/notification.md, Bölüm 5)
import '../utils/date_utils.dart';

/// Bir bildirimin başlığı ve metni.
typedef NotificationText = ({String title, String body});

/// Bildirim metinlerinin tek kaynağı. Bildirim oluşturan her işlem başlığı ve
/// metni buradan alır; metin bildirim oluşturulurken yazılır ve sonradan
/// değişmez.
// BR-NTF-02
abstract final class NotificationTexts {
  // --- Salon başvurusu (gym_application_result)

  static NotificationText gymApproved(String gymName) => (
    title: 'Salon başvurunuz onaylandı',
    body: "$gymName artık YeniFit'te. Salon ayarlarınızı tamamlayın.",
  );

  static NotificationText gymRejected(String reason) =>
      (title: 'Salon başvurunuz reddedildi', body: 'Neden: $reason');

  // --- Üyelik

  /// Üyelik verildi ya da yenilendi (membership_granted).
  static NotificationText membershipGranted(
    String packageName,
    DateTime endDate,
  ) => (
    title: 'Üyeliğiniz başladı',
    body:
        '$packageName üyeliğiniz ${AppDateUtils.date(endDate)} tarihine kadar '
        'geçerli.',
  );

  static NotificationText membershipFrozen() => (
    title: 'Üyeliğiniz donduruldu',
    body: 'Üyeliğiniz yeniden başlatılana kadar salona giriş yapamazsınız.',
  );

  /// Dondurulan üyelik yeniden başlatıldı (membership_granted).
  static NotificationText membershipResumed(DateTime newEndDate) => (
    title: 'Üyeliğiniz yeniden başladı',
    body: 'Yeni bitiş tarihiniz: ${AppDateUtils.date(newEndDate)}.',
  );

  static NotificationText membershipCancelled(String reason) =>
      (title: 'Üyeliğiniz iptal edildi', body: 'Neden: $reason');

  static NotificationText membershipExpiring(int remainingDays) => (
    title: 'Üyeliğiniz bitmek üzere',
    body: 'Üyeliğinizin bitmesine $remainingDays gün kaldı.',
  );

  // --- Antrenör ataması (trainer_assigned)

  static NotificationText trainerAssigned() => (
    title: 'Antrenör olarak atandınız',
    body: 'Profilinizi ve müsaitlik saatlerinizi tanımlayın.',
  );

  // --- Randevu. Gün ve saat "20 Ocak Çar, 10:00" biçiminde yazılır
  // (docs/05, Bölüm 10).

  static NotificationText appointmentRequested(
    String memberName,
    DateTime startAt,
  ) => (
    title: 'Yeni randevu talebi',
    body: '$memberName, ${AppDateUtils.dayTime(startAt)} için randevu istedi.',
  );

  static NotificationText appointmentApproved(
    String trainerName,
    DateTime startAt,
  ) => (
    title: 'Randevunuz onaylandı',
    body:
        '$trainerName ile ${AppDateUtils.dayTime(startAt)} randevunuz '
        'onaylandı.',
  );

  static NotificationText appointmentRejected(
    String trainerName,
    DateTime startAt,
  ) => (
    title: 'Randevu talebiniz reddedildi',
    body: '$trainerName, ${AppDateUtils.dayTime(startAt)} talebinizi reddetti.',
  );

  /// Randevu iptal edildi; neden girildiyse metnin sonuna eklenir.
  static NotificationText appointmentCancelled(
    DateTime startAt, {
    String reason = '',
  }) {
    final base = '${AppDateUtils.dayTime(startAt)} randevusu iptal edildi.';
    final text = reason.trim();
    return (
      title: 'Randevu iptal edildi',
      body: text.isEmpty ? base : '$base Neden: $text',
    );
  }

  // --- Program ve takviye planı

  static NotificationText programAssigned(
    String trainerName,
    String programTitle,
  ) => (
    title: 'Yeni antrenman programınız hazır',
    body: '$trainerName sizin için "$programTitle" programını hazırladı.',
  );

  static NotificationText supplementPlanAssigned(String trainerName) => (
    title: 'Yeni takviye planınız hazır',
    body: '$trainerName sizin için bir takviye planı hazırladı.',
  );
}
