// P-1.2 – Yetki kodları ve açıklamaları (docs/06, Bölüm 4.1)

/// Yetki kodları `<kaynak>.<işlem>` biçimindedir ve docs/06 ile harfi harfine
/// aynıdır. Aynı kodları `roles` kayıtları ve Security Rules da kullanır;
/// arayüzde rol değil bu kodlar karşılaştırılır.
abstract final class Permissions {
  // Platform yetkileri: yalnızca super_admin rolünde bulunur.
  static const String gymReview = 'gym.review';
  static const String userManageAll = 'user.manage_all';
  static const String roleManage = 'role.manage';
  static const String catalogManageGlobal = 'catalog.manage_global';
  static const String announcementManageGlobal = 'announcement.manage_global';
  static const String auditRead = 'audit.read';

  // Salon yetkileri
  static const String gymManageOwn = 'gym.manage_own';
  static const String packageManage = 'package.manage';
  static const String userReadGym = 'user.read_gym';
  static const String trainerAssign = 'trainer.assign';
  static const String membershipManage = 'membership.manage';
  static const String paymentManage = 'payment.manage';
  static const String visitManage = 'visit.manage';
  static const String clientManageGym = 'client.manage_gym';
  static const String appointmentManageGym = 'appointment.manage_gym';
  static const String announcementManageGym = 'announcement.manage_gym';
  static const String catalogManageGym = 'catalog.manage_gym';
  static const String reportViewGym = 'report.view_gym';

  // Antrenör yetkileri
  static const String trainerProfileManageOwn = 'trainer_profile.manage_own';
  static const String availabilityManageOwn = 'availability.manage_own';
  static const String appointmentRespond = 'appointment.respond';
  static const String clientManageOwn = 'client.manage_own';
  static const String programManage = 'program.manage';
  static const String supplementPlanManage = 'supplement_plan.manage';
  static const String measurementManageClients = 'measurement.manage_clients';
  static const String workoutLogReadClients = 'workout_log.read_clients';

  // Üye yetkileri
  static const String gymApply = 'gym.apply';
  static const String gymJoin = 'gym.join';
  static const String membershipReadOwn = 'membership.read_own';
  static const String paymentReadOwn = 'payment.read_own';
  static const String visitReadOwn = 'visit.read_own';
  static const String appointmentCreate = 'appointment.create';
  static const String reviewCreate = 'review.create';
  static const String programReadOwn = 'program.read_own';
  static const String supplementPlanReadOwn = 'supplement_plan.read_own';
  static const String workoutLogManageOwn = 'workout_log.manage_own';
  static const String measurementManageOwn = 'measurement.manage_own';

  /// Altı platform yetkisi. Başka bir role verilemez (docs/06, Bölüm 4.1).
  static const List<String> platform = [
    gymReview,
    userManageAll,
    roleManage,
    catalogManageGlobal,
    announcementManageGlobal,
    auditRead,
  ];

  static const List<String> gym = [
    gymManageOwn,
    packageManage,
    userReadGym,
    trainerAssign,
    membershipManage,
    paymentManage,
    visitManage,
    clientManageGym,
    appointmentManageGym,
    announcementManageGym,
    catalogManageGym,
    reportViewGym,
  ];

  static const List<String> trainer = [
    trainerProfileManageOwn,
    availabilityManageOwn,
    appointmentRespond,
    clientManageOwn,
    programManage,
    supplementPlanManage,
    measurementManageClients,
    workoutLogReadClients,
  ];

  static const List<String> member = [
    gymApply,
    gymJoin,
    membershipReadOwn,
    paymentReadOwn,
    visitReadOwn,
    appointmentCreate,
    reviewCreate,
    programReadOwn,
    supplementPlanReadOwn,
    workoutLogManageOwn,
    measurementManageOwn,
  ];

  /// 37 yetki kodunun tamamı.
  static const List<String> all = [...platform, ...gym, ...trainer, ...member];

  /// Grup başlığı → o gruptaki yetkiler. Yetki düzenleme ekranı bu sırayla
  /// listeler.
  static const Map<String, List<String>> groups = {
    'Platform yetkileri': platform,
    'Salon yetkileri': gym,
    'Antrenör yetkileri': trainer,
    'Üye yetkileri': member,
  };

  /// Yetki kodu → arayüzde gösterilen Türkçe açıklama.
  static const Map<String, String> descriptions = {
    gymReview:
        'Salon başvurularını görme, onaylama, reddetme; salon oluşturma; '
        'salonu askıya alma ve açma',
    userManageAll:
        'Tüm kullanıcıları görme; rol, etkinlik ve salon bağlantısını '
        'değiştirme',
    roleManage: 'Rollerin yetkilerini düzenleme',
    catalogManageGlobal: 'Ortak egzersiz ve takviye kataloğunu yönetme',
    announcementManageGlobal: 'Sistem duyurusu yayınlama',
    auditRead: 'İşlem kayıtlarını görme',
    gymManageOwn:
        'Kendi salonunun profilini, temasını, kurallarını ve modüllerini '
        'düzenleme',
    packageManage: 'Üyelik paketlerini yönetme',
    userReadGym: 'Kendi salonundaki kullanıcıların kayıtlarını görme',
    trainerAssign:
        'Kendi salonundaki kullanıcıyı antrenör yapma ve antrenörlükten '
        'çıkarma',
    membershipManage:
        'Üyelik verme, yenileme, dondurma, iptal etme; salonun üyeliklerini '
        'görme',
    paymentManage: 'Ödeme kaydetme ve iptal etme; salonun ödemelerini görme',
    visitManage: 'Giriş ve çıkış kaydı yapma; salonun giriş kayıtlarını görme',
    clientManageGym:
        'Antrenöre öğrenci atama, ilişkiyi sonlandırma; salondaki ilişkileri '
        'görme',
    appointmentManageGym: 'Salondaki randevuları görme ve iptal etme',
    announcementManageGym: 'Salon duyurusu yayınlama',
    catalogManageGym: 'Salona özel egzersiz ve takviye kaydı yönetme',
    reportViewGym: 'Salon raporları ekranını açma',
    trainerProfileManageOwn: 'Kendi antrenör profilini düzenleme',
    availabilityManageOwn: 'Kendi müsaitlik saatlerini yönetme',
    appointmentRespond:
        'Kendisine gelen randevuyu onaylama, reddetme, iptal etme, '
        'tamamlandı ya da gelmedi işaretleme',
    clientManageOwn:
        'Öğrencilerini görme; randevu onayıyla öğrenci ilişkisi kurma ve '
        'sonlandırma',
    programManage: 'Öğrencilerine antrenman programı hazırlama',
    supplementPlanManage: 'Öğrencilerine takviye planı hazırlama',
    measurementManageClients:
        'Öğrencilerinin ölçümlerini görme ve ölçüm ekleme',
    workoutLogReadClients: 'Öğrencilerinin antrenman kayıtlarını görme',
    gymApply: 'Salon başvurusu yapma',
    gymJoin: 'Salon listesini görme, salona katılma ve ayrılma',
    membershipReadOwn: 'Kendi üyeliklerini görme',
    paymentReadOwn: 'Kendi ödemelerini görme',
    visitReadOwn: 'Kendi QR kodunu ve giriş geçmişini görme',
    appointmentCreate:
        'Antrenörleri görme, randevu isteme, kendi randevusunu iptal etme',
    reviewCreate: 'Tamamlanan randevusu için antrenörü değerlendirme',
    programReadOwn: 'Kendi antrenman programını görme',
    supplementPlanReadOwn: 'Kendi takviye planını görme',
    workoutLogManageOwn: 'Kendi antrenman kaydını ekleme, düzenleme, silme',
    measurementManageOwn: 'Kendi ölçümünü ekleme, düzenleme, silme, görme',
  };

  /// Kod bir platform yetkisi mi? Platform yetkileri başka role verilemez.
  static bool isPlatform(String code) => platform.contains(code);
}
