// P-9.1 – Katalog ve antrenman: arayüzden ve Firebase'den bağımsız saf işlevler
import '../../models/enums.dart';
import '../../models/exercise.dart';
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
}
