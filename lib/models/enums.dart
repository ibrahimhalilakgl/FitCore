// P-2.1 – Enum'lar (docs/04, Bölüm 5)
//
// Her enum değerinin iki özelliği vardır: `value` Firestore'a yazılan metin,
// `label` arayüzde gösterilen Türkçe addır. `fromValue`, tanınmayan ya da boş
// değerde hata fırlatmaz; belirlenmiş varsayılan değere döner. Böylece
// veritabanındaki beklenmeyen bir değer uygulamayı çökertmez.

/// Rol (`users.role`). Kullanıcının rolü. Rol kodu arayüzde yalnızca ana sayfayı seçmek için kullanılır; yetki kararları yetki koduyla verilir.
enum UserRole {
  superAdmin('super_admin', 'Platform Yöneticisi'),
  gymOwner('gym_owner', 'Salon Yöneticisi'),
  trainer('trainer', 'Antrenör'),
  member('member', 'Üye');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static UserRole fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => member);
}

/// Cinsiyet (`users.gender`).
enum Gender {
  male('male', 'Erkek'),
  female('female', 'Kadın'),
  other('other', 'Diğer');

  const Gender(this.value, this.label);

  final String value;
  final String label;

  static Gender fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => other);
}

/// Salon durumu (`gyms.status`). Tanınmayan değer askıda sayılır; askıdaki salonda yeni kayıt açılamaz.
enum GymStatus {
  active('active', 'Etkin'),
  suspended('suspended', 'Askıda');

  const GymStatus(this.value, this.label);

  final String value;
  final String label;

  static GymStatus fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => suspended);
}

/// Başvuru durumu (`gym_applications.status`).
enum ApplicationStatus {
  pending('pending', 'Bekliyor'),
  approved('approved', 'Onaylandı'),
  rejected('rejected', 'Reddedildi');

  const ApplicationStatus(this.value, this.label);

  final String value;
  final String label;

  static ApplicationStatus fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => pending);
}

/// Üyelik durumu (`memberships.status`). Tanınmayan değer geçersiz üyelik sayılır.
enum MembershipStatus {
  active('active', 'Etkin'),
  frozen('frozen', 'Donduruldu'),
  expired('expired', 'Süresi doldu'),
  cancelled('cancelled', 'İptal edildi');

  const MembershipStatus(this.value, this.label);

  final String value;
  final String label;

  static MembershipStatus fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => expired);
}

/// Ödeme türü (`payments.type`).
enum PaymentType {
  membership('membership', 'Üyelik'),
  pt('pt', 'PT dersi'),
  other('other', 'Diğer');

  const PaymentType(this.value, this.label);

  final String value;
  final String label;

  static PaymentType fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => other);
}

/// Ödeme yöntemi (`payments.method`).
enum PaymentMethod {
  cash('cash', 'Nakit'),
  card('card', 'Kart'),
  transfer('transfer', 'Havale/EFT');

  const PaymentMethod(this.value, this.label);

  final String value;
  final String label;

  static PaymentMethod fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => cash);
}

/// Ödeme durumu (`payments.status`).
enum PaymentStatus {
  completed('completed', 'Tamamlandı'),
  voided('voided', 'İptal edildi');

  const PaymentStatus(this.value, this.label);

  final String value;
  final String label;

  static PaymentStatus fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => completed);
}

/// Giriş yöntemi (`gym_visits.method`).
enum VisitMethod {
  qr('qr', 'QR kod'),
  manual('manual', 'Elle');

  const VisitMethod(this.value, this.label);

  final String value;
  final String label;

  static VisitMethod fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => manual);
}

/// Uzmanlık alanı (`trainer_profiles.specialties`).
enum Specialty {
  fatLoss('fat_loss', 'Yağ yakımı'),
  muscleGain('muscle_gain', 'Kas kazanımı'),
  strength('strength', 'Kuvvet'),
  functional('functional', 'Fonksiyonel antrenman'),
  cardio('cardio', 'Kardiyo'),
  mobility('mobility', 'Mobilite'),
  rehabilitation('rehabilitation', 'Rehabilitasyon'),
  sportSpecific('sport_specific', 'Spora özel');

  const Specialty(this.value, this.label);

  final String value;
  final String label;

  static Specialty fromValue(String? value) => values.firstWhere(
    (item) => item.value == value,
    orElse: () => functional,
  );
}

/// İlişki durumu (`trainer_clients.status`). Tanınmayan değer sonlanmış ilişki sayılır.
enum ClientStatus {
  active('active', 'Etkin'),
  ended('ended', 'Sonlandı');

  const ClientStatus(this.value, this.label);

  final String value;
  final String label;

  static ClientStatus fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => ended);
}

/// İlişkinin kaynağı (`trainer_clients.source`).
enum ClientSource {
  appointment('appointment', 'Randevu'),
  assigned('assigned', 'Salon ataması');

  const ClientSource(this.value, this.label);

  final String value;
  final String label;

  static ClientSource fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => assigned);
}

/// Randevu durumu (`appointments.status`). Tanınmayan değer iptal edilmiş sayılır; üzerinde işlem yapılamaz.
enum AppointmentStatus {
  pending('pending', 'Bekliyor'),
  approved('approved', 'Onaylandı'),
  rejected('rejected', 'Reddedildi'),
  cancelled('cancelled', 'İptal edildi'),
  completed('completed', 'Tamamlandı'),
  noShow('no_show', 'Gelmedi');

  const AppointmentStatus(this.value, this.label);

  final String value;
  final String label;

  static AppointmentStatus fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => cancelled);
}

/// Kas grubu (`exercises.muscleGroup`).
enum MuscleGroup {
  chest('chest', 'Göğüs'),
  back('back', 'Sırt'),
  shoulders('shoulders', 'Omuz'),
  arms('arms', 'Kol'),
  legs('legs', 'Bacak'),
  core('core', 'Karın ve bel'),
  cardio('cardio', 'Kardiyo'),
  fullBody('full_body', 'Tüm vücut');

  const MuscleGroup(this.value, this.label);

  final String value;
  final String label;

  static MuscleGroup fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => fullBody);
}

/// Ekipman (`exercises.equipment`).
enum Equipment {
  barbell('barbell', 'Halter'),
  dumbbell('dumbbell', 'Dambıl'),
  machine('machine', 'Makine'),
  cable('cable', 'Kablo'),
  bodyweight('bodyweight', 'Vücut ağırlığı'),
  other('other', 'Diğer');

  const Equipment(this.value, this.label);

  final String value;
  final String label;

  static Equipment fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => other);
}

/// Zorluk (`exercises.difficulty`).
enum Difficulty {
  beginner('beginner', 'Başlangıç'),
  intermediate('intermediate', 'Orta'),
  advanced('advanced', 'İleri');

  const Difficulty(this.value, this.label);

  final String value;
  final String label;

  static Difficulty fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => beginner);
}

/// Program hedefi (`workout_programs.goal`).
enum ProgramGoal {
  fatLoss('fat_loss', 'Yağ yakımı'),
  muscleGain('muscle_gain', 'Kas kazanımı'),
  strength('strength', 'Kuvvet'),
  endurance('endurance', 'Dayanıklılık'),
  generalFitness('general_fitness', 'Genel form');

  const ProgramGoal(this.value, this.label);

  final String value;
  final String label;

  static ProgramGoal fromValue(String? value) => values.firstWhere(
    (item) => item.value == value,
    orElse: () => generalFitness,
  );
}

/// Program durumu (`workout_programs.status`). Tanınmayan değer taslak sayılır; taslak program üyeye gösterilmez.
enum ProgramStatus {
  draft('draft', 'Taslak'),
  active('active', 'Etkin'),
  archived('archived', 'Arşivlendi');

  const ProgramStatus(this.value, this.label);

  final String value;
  final String label;

  static ProgramStatus fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => draft);
}

/// Takviye kategorisi (`supplements.category`).
enum SupplementCategory {
  protein('protein', 'Protein'),
  creatine('creatine', 'Kreatin'),
  aminoAcid('amino_acid', 'Amino asit'),
  vitaminMineral('vitamin_mineral', 'Vitamin ve mineral'),
  preWorkout('pre_workout', 'Antrenman öncesi'),
  omega('omega', 'Omega'),
  other('other', 'Diğer');

  const SupplementCategory(this.value, this.label);

  final String value;
  final String label;

  static SupplementCategory fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => other);
}

/// Kullanım zamanı (`supplement_plans.items.timing`).
enum SupplementTiming {
  morning('morning', 'Sabah'),
  preWorkout('pre_workout', 'Antrenman öncesi'),
  postWorkout('post_workout', 'Antrenman sonrası'),
  withMeal('with_meal', 'Yemekle'),
  evening('evening', 'Akşam');

  const SupplementTiming(this.value, this.label);

  final String value;
  final String label;

  static SupplementTiming fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => withMeal);
}

/// Plan durumu (`supplement_plans.status`). Tanınmayan değer arşivlenmiş sayılır.
enum PlanStatus {
  active('active', 'Etkin'),
  archived('archived', 'Arşivlendi');

  const PlanStatus(this.value, this.label);

  final String value;
  final String label;

  static PlanStatus fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => archived);
}

/// Bildirim türü (`notifications.type`).
enum NotificationType {
  gymApplicationResult('gym_application_result', 'Salon başvurusu sonucu'),
  membershipGranted('membership_granted', 'Üyelik verildi'),
  membershipFrozen('membership_frozen', 'Üyelik donduruldu'),
  membershipCancelled('membership_cancelled', 'Üyelik iptal edildi'),
  membershipExpiring('membership_expiring', 'Üyelik bitiyor'),
  trainerAssigned('trainer_assigned', 'Antrenör ataması'),
  appointmentRequested('appointment_requested', 'Randevu talebi'),
  appointmentApproved('appointment_approved', 'Randevu onaylandı'),
  appointmentRejected('appointment_rejected', 'Randevu reddedildi'),
  appointmentCancelled('appointment_cancelled', 'Randevu iptal edildi'),
  programAssigned('program_assigned', 'Antrenman programı'),
  supplementPlanAssigned('supplement_plan_assigned', 'Takviye planı'),
  reviewReceived('review_received', 'Değerlendirme'),
  system('system', 'Sistem');

  const NotificationType(this.value, this.label);

  final String value;
  final String label;

  static NotificationType fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => system);
}

/// Hedef kitle (`announcements.audience`).
enum Audience {
  all('all', 'Herkes'),
  members('members', 'Üyeler'),
  trainers('trainers', 'Antrenörler');

  const Audience(this.value, this.label);

  final String value;
  final String label;

  static Audience fromValue(String? value) =>
      values.firstWhere((item) => item.value == value, orElse: () => all);
}

/// İşlem türü (`audit_logs.action`). Tanınmayan değer ilk değere düşer; kaydın `summary` alanı ne olduğunu her durumda anlatır.
enum AuditAction {
  userRoleChanged('user.role_changed', 'Rol değişikliği'),
  userDeactivated('user.deactivated', 'Hesap pasifleştirme'),
  userActivated('user.activated', 'Hesap etkinleştirme'),
  rolePermissionsUpdated('role.permissions_updated', 'Yetki düzenleme'),
  gymApproved('gym.approved', 'Salon onayı'),
  gymRejected('gym.rejected', 'Salon başvurusu reddi'),
  gymSuspended('gym.suspended', 'Salon askıya alma'),
  gymReactivated('gym.reactivated', 'Salon yeniden açma'),
  trainerAssigned('trainer.assigned', 'Antrenör atama'),
  trainerRemoved('trainer.removed', 'Antrenörlükten çıkarma'),
  membershipCreated('membership.created', 'Üyelik verme'),
  membershipFrozen('membership.frozen', 'Üyelik dondurma'),
  membershipResumed('membership.resumed', 'Üyelik yeniden başlatma'),
  membershipCancelled('membership.cancelled', 'Üyelik iptali'),
  paymentVoided('payment.voided', 'Ödeme iptali');

  const AuditAction(this.value, this.label);

  final String value;
  final String label;

  static AuditAction fromValue(String? value) => values.firstWhere(
    (item) => item.value == value,
    orElse: () => userRoleChanged,
  );
}
