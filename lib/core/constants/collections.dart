// P-1.2 – Firestore koleksiyon adları (docs/04, Bölüm 3)

/// Koleksiyon adları yalnızca burada yazılır; repository'ler bu sabitleri
/// kullanır (docs/03, Bölüm 2). Adlar docs/04 ile harfi harfine aynıdır.
abstract final class Collections {
  // Kullanıcı ve rol (AUTH, USR)
  static const String users = 'users';
  static const String roles = 'roles';
  static const String auditLogs = 'audit_logs';

  // Salon (GYM)
  static const String gyms = 'gyms';
  static const String gymApplications = 'gym_applications';

  // Üyelik ve ödeme (MBR)
  static const String membershipPackages = 'membership_packages';
  static const String memberships = 'memberships';
  static const String payments = 'payments';

  // Giriş-çıkış (VIS)
  static const String gymVisits = 'gym_visits';

  // Antrenör ve randevu (APT)
  static const String trainerProfiles = 'trainer_profiles';
  static const String trainerAvailability = 'trainer_availability';
  static const String trainerClients = 'trainer_clients';
  static const String appointments = 'appointments';
  static const String appointmentSlots = 'appointment_slots';
  static const String trainerReviews = 'trainer_reviews';

  // Antrenman (WRK)
  static const String exercises = 'exercises';
  static const String workoutPrograms = 'workout_programs';
  static const String programExercises = 'program_exercises';
  static const String workoutLogs = 'workout_logs';

  // Takviye (SUP)
  static const String supplements = 'supplements';
  static const String supplementPlans = 'supplement_plans';

  // Vücut ölçümü (MSR)
  static const String bodyMeasurements = 'body_measurements';

  // Bildirim ve duyuru (NTF)
  static const String notifications = 'notifications';
  static const String announcements = 'announcements';

  /// Tüm koleksiyon adları, docs/04 Bölüm 3'teki sırayla.
  static const List<String> all = [
    users,
    roles,
    auditLogs,
    gyms,
    gymApplications,
    membershipPackages,
    memberships,
    payments,
    gymVisits,
    trainerProfiles,
    trainerAvailability,
    trainerClients,
    appointments,
    appointmentSlots,
    trainerReviews,
    exercises,
    workoutPrograms,
    programExercises,
    workoutLogs,
    supplements,
    supplementPlans,
    bodyMeasurements,
    notifications,
    announcements,
  ];
}
