// P-12.3 – Duyuru: arayüzden ve Firebase'den bağımsız saf işlevler
import '../../models/announcement.dart';
import '../../models/enums.dart';
import '../constants/app_constants.dart';
import '../constants/app_strings.dart';
import '../constants/permissions.dart';

abstract final class AnnouncementUtils {
  /// Bir salonda aynı anda sabitlenebilecek en fazla duyuru sayısı.
  // BR-NTF-10
  static const int maxPinned = 3;

  static const String pinLimitMessage =
      'En fazla 3 duyuru sabitleyebilirsiniz.';

  /// Sistem duyurusu mu (`gymId: "global"`).
  static bool isSystem(Announcement announcement) =>
      announcement.gymId == AppConstants.globalGymId;

  /// Kullanıcının göreceği duyurular. Üye yalnızca "Herkes" ve "Üyeler",
  /// antrenör yalnızca "Herkes" ve "Antrenörler" duyurularını görür; duyuru
  /// yazabilen yöneticiler hepsini görür. Bu bir görünüm kuralıdır; duyurular
  /// gizli bilgi içermez.
  // BR-NTF-09
  static List<Announcement> visibleTo(
    Iterable<Announcement> announcements, {
    required UserRole? role,
    required Set<String> permissions,
  }) {
    final seesAll =
        permissions.contains(Permissions.announcementManageGym) ||
        permissions.contains(Permissions.announcementManageGlobal);
    if (seesAll) return announcements.toList();
    final own = switch (role) {
      UserRole.member => Audience.members,
      UserRole.trainer => Audience.trainers,
      _ => null,
    };
    return [
      for (final announcement in announcements)
        if (announcement.audience == Audience.all ||
            announcement.audience == own)
          announcement,
    ];
  }

  /// [gymId] salonunda bir duyuru daha sabitlenebilir mi. Düzenlenen duyuru
  /// ([exceptId]) sayıya katılmaz.
  // BR-NTF-10
  static bool canPin(
    Iterable<Announcement> announcements, {
    required String gymId,
    String? exceptId,
  }) {
    final pinned = announcements.where(
      (item) => item.gymId == gymId && item.isPinned && item.id != exceptId,
    );
    return pinned.length < maxPinned;
  }

  /// Sabitlenenler üstte, sonra yeniden eskiye.
  static List<Announcement> sort(Iterable<Announcement> announcements) {
    return announcements.toList()..sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.publishedAt.compareTo(a.publishedAt);
    });
  }

  /// Kullanıcı bu duyuruyu düzenleyip silebilir mi: salon duyurusunu yalnızca
  /// o salonun `announcement.manage_gym` yetkili kullanıcısı yönetir.
  // BR-NTF-08
  static bool canManage(
    Announcement announcement, {
    required Set<String> permissions,
    required String? gymId,
  }) {
    return permissions.contains(Permissions.announcementManageGym) &&
        gymId != null &&
        announcement.gymId == gymId;
  }
}

/// Duyuru formunun doğrulayıcıları (docs/modules/notification.md, Bölüm 7).
abstract final class AnnouncementValidators {
  static const String titleMessage =
      'Başlık 3 ile 80 karakter arasında olmalıdır.';
  static const String bodyMessage =
      'Metin 10 ile 1000 karakter arasında olmalıdır.';

  static String? title(String? value) => _length(value, 3, 80, titleMessage);

  static String? body(String? value) => _length(value, 10, 1000, bodyMessage);

  static String? audience(Audience? value) =>
      value == null ? AppStrings.validationRequired : null;

  static String? _length(String? value, int min, int max, String message) {
    final length = value?.trim().length ?? 0;
    if (length == 0) return AppStrings.validationRequired;
    return length < min || length > max ? message : null;
  }
}
