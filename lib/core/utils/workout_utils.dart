// P-9.1, P-9.2 – Katalog ve antrenman: arayüzden ve Firebase'den bağımsız saf
// işlevler
import '../../models/enums.dart';
import '../../models/exercise.dart';
import '../../models/program_exercise.dart';
import '../../models/workout_program.dart';
import '../constants/app_constants.dart';
import '../constants/app_strings.dart';
import '../constants/permissions.dart';
import 'formatters.dart';
import 'validators.dart';

/// Egzersiz ve takviye kataloglarının ortak kuralları.
abstract final class CatalogRules {
  /// Kayıt ortak katalogda mı (`gymId == "global"`).
  static bool isGlobal(String recordGymId) =>
      recordGymId == AppConstants.globalGymId;

  /// Kullanıcı bu katalog kaydını düzenleyebilir mi: ortak kaydı yalnızca
  /// `catalog.manage_global`; salona özel kaydı, o salonda
  /// `catalog.manage_gym` yetkisi olan düzenler.
  // BR-WRK-03
  static bool canEdit({
    required String recordGymId,
    required Set<String> permissions,
    required String? userGymId,
  }) {
    if (isGlobal(recordGymId)) {
      return permissions.contains(Permissions.catalogManageGlobal);
    }
    return permissions.contains(Permissions.catalogManageGym) &&
        userGymId != null &&
        recordGymId == userGymId;
  }

  /// Kullanıcının yeni kayıt ekleyeceği katalog: salonu varsa ve
  /// `catalog.manage_gym` yetkisi varsa kendi salonu; yoksa
  /// `catalog.manage_global` yetkisiyle ortak katalog; hiçbiri yoksa null.
  static String? gymIdForNewRecord({
    required Set<String> permissions,
    required String? userGymId,
  }) {
    if (userGymId != null &&
        permissions.contains(Permissions.catalogManageGym)) {
      return userGymId;
    }
    if (permissions.contains(Permissions.catalogManageGlobal)) {
      return AppConstants.globalGymId;
    }
    return null;
  }
}

/// Antrenman modülünün saf işlevleri.
abstract final class WorkoutUtils {
  /// Kullanıcı bu egzersizi düzenleyebilir mi.
  // BR-WRK-03
  static bool canEdit(
    Exercise exercise,
    Set<String> permissions,
    String? userGymId,
  ) => CatalogRules.canEdit(
    recordGymId: exercise.gymId,
    permissions: permissions,
    userGymId: userGymId,
  );

  /// Egzersizleri ada (içinde geçen metin) ve kas grubuna göre süzer; ada
  /// göre sıralar. [activeOnly] true ise pasif egzersizler çıkarılır (program
  /// satırı için egzersiz seçerken).
  // BR-WRK-02
  static List<Exercise> filterExercises(
    Iterable<Exercise> exercises, {
    String search = '',
    MuscleGroup? muscleGroup,
    bool activeOnly = false,
  }) {
    final key = Formatters.searchKey(search);
    return [
      for (final exercise in exercises)
        if ((key.isEmpty || exercise.nameLower.contains(key)) &&
            (muscleGroup == null || exercise.muscleGroup == muscleGroup) &&
            (!activeOnly || exercise.isActive))
          exercise,
    ]..sort((a, b) => a.nameLower.compareTo(b.nameLower));
  }

  // P-9.2
  static const String publishBlockedMessage =
      'Yayınlamadan önce her güne en az bir egzersiz ekleyin.';

  /// Bir günün satırları, sırasına göre.
  static List<ProgramExercise> rowsOfDay(
    Iterable<ProgramExercise> rows,
    int dayNumber,
  ) => [
    for (final row in rows)
      if (row.dayNumber == dayNumber) row,
  ]..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

  /// Günün başlığı: o günün satırlarında yazan başlık; satır yoksa null.
  /// Gün başlığı satırlarda tutulur; satırı olmayan günün başlığı da yoktur.
  static String? dayTitleOf(Iterable<ProgramExercise> rows, int dayNumber) {
    for (final row in rows) {
      if (row.dayNumber == dayNumber && row.dayTitle.trim().isNotEmpty) {
        return row.dayTitle;
      }
    }
    return null;
  }

  /// Program yayınlanabilir mi: her günün başlığı dolu ve her günde en az bir
  /// egzersiz satırı olmalıdır.
  // BR-WRK-06
  static bool canPublish(
    WorkoutProgram program,
    Iterable<ProgramExercise> rows,
  ) {
    for (var day = 1; day <= program.daysPerWeek; day++) {
      final dayRows = rowsOfDay(rows, day);
      if (dayRows.isEmpty ||
          dayRows.any((row) => row.dayTitle.trim().isEmpty)) {
        return false;
      }
    }
    return program.daysPerWeek >= 1;
  }

  /// Bugünün antrenman günü: son kaydedilen günden sonraki gün; son günden
  /// sonra yeniden 1; kayıt yoksa 1.
  // BR-WRK-12
  static int todaysDayNumber(int daysPerWeek, int? lastLoggedDay) {
    if (lastLoggedDay == null || lastLoggedDay < 1) return 1;
    return lastLoggedDay >= daysPerWeek ? 1 : lastLoggedDay + 1;
  }

  /// Programın geçebileceği durumlar: taslak yayınlanır ya da arşivlenir;
  /// etkin program arşivlenir; arşivlenmiş program değişmez.
  // BR-WRK-05
  static Set<ProgramStatus> allowedTransitions(ProgramStatus status) {
    return switch (status) {
      ProgramStatus.draft => const {
        ProgramStatus.active,
        ProgramStatus.archived,
      },
      ProgramStatus.active => const {ProgramStatus.archived},
      ProgramStatus.archived => const {},
    };
  }

  /// Programları listeleme sırasına dizer: etkin olan üstte, sonra taslaklar,
  /// sonra arşivlenenler; aynı durumdakiler başlangıcı yeni olandan eskiye.
  static List<WorkoutProgram> sortPrograms(Iterable<WorkoutProgram> programs) {
    int rank(ProgramStatus status) => switch (status) {
      ProgramStatus.active => 0,
      ProgramStatus.draft => 1,
      ProgramStatus.archived => 2,
    };
    return programs.toList()..sort((a, b) {
      final byStatus = rank(a.status).compareTo(rank(b.status));
      return byStatus != 0 ? byStatus : b.startDate.compareTo(a.startDate);
    });
  }
}

/// Katalog ve program formlarının doğrulayıcıları
/// (docs/modules/workout.md, Bölüm 6).
abstract final class WorkoutValidators {
  static const String exerciseNameMessage =
      'Egzersiz adı 2 ile 60 karakter arasında olmalıdır.';
  static const String videoUrlMessage = 'Geçerli bir bağlantı girin.';

  static String? exerciseName(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 2 || length > 60 ? exerciseNameMessage : null;
  }

  static String? description(String? value) => Validators.maxLength(value, 500);

  /// Video bağlantısı isteğe bağlıdır; girildiyse `https://` ile başlamalıdır.
  static String? videoUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    return text.startsWith('https://') && uri != null && uri.host.isNotEmpty
        ? null
        : videoUrlMessage;
  }

  /// Listeden seçilen zorunlu alanlar (kas grubu, ekipman, zorluk).
  static String? requiredChoice(Object? value) =>
      value == null ? AppStrings.validationRequired : null;

  // P-9.2
  static const String programTitleMessage =
      'Başlık 3 ile 60 karakter arasında olmalıdır.';
  static const String dayTitleMessage =
      'Gün başlığı 2 ile 40 karakter arasında olmalıdır.';
  static const String repsMessage = 'Tekrar sayısını girin.';
  static const String endBeforeStartMessage =
      'Bitiş, başlangıçtan sonra olmalıdır.';

  static String? programTitle(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 3 || length > 60 ? programTitleMessage : null;
  }

  static String? dayTitle(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 2 || length > 40 ? dayTitleMessage : null;
  }

  /// Bitiş tarihi isteğe bağlıdır; girildiyse başlangıçtan sonra olmalıdır.
  static String? endDate(DateTime? end, DateTime start) =>
      end != null && !end.isAfter(start) ? endBeforeStartMessage : null;

  /// Tam sayı aralığı (set, dinlenme, haftalık gün sayısı).
  static String? _intRange(String? value, int min, int max) {
    final error = Validators.numberRange(value, min, max);
    if (error != null) return error;
    return int.tryParse(value!.trim()) == null
        ? AppStrings.validationNumberRange('$min', '$max')
        : null;
  }

  static String? daysPerWeek(String? value) => _intRange(value, 1, 7);

  static String? sets(String? value) => _intRange(value, 1, 10);

  static String? restSeconds(String? value) => _intRange(value, 0, 600);

  /// Tekrar: zorunlu, en fazla 10 karakter ("12", "8-12").
  static String? reps(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 1 || length > 10 ? repsMessage : null;
  }

  /// Ağırlık isteğe bağlıdır; 0–500 kg.
  static String? weightKg(String? value) =>
      Validators.numberRange(value, 0, 500, isRequired: false);

  static String? rowNote(String? value) => Validators.maxLength(value, 200);
}
