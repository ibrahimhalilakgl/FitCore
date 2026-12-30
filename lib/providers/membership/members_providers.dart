// P-6.3, P-6.4 – Üyeler listesi, üye ve üyelik formu verisi
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/permissions.dart';
import '../../core/utils/membership_utils.dart';
import '../../models/app_user.dart';
import '../../models/membership.dart';
import '../../models/membership_package.dart';
import '../../repositories/membership_repository.dart';
import '../../repositories/user_repository.dart';
import '../user/user_providers.dart';
import 'package_providers.dart';

/// Hiç değer yaymayan akış; salon bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının salon kimliği: (bilgi geldi mi, kimlik).
(bool, String?) _watchGymId(Ref ref) => ref.watch(
  currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
);

/// Salonun `active`, `frozen` ve `expired` üyelikleri; canlı dinlenir.
final gymMembershipsProvider = StreamProvider.autoDispose<List<Membership>>((
  ref,
) {
  final (isKnown, gymId) = _watchGymId(ref);
  if (!isKnown) return _pending();
  if (gymId == null) return Stream.value(const []);
  return ref.watch(membershipRepositoryProvider).watchGymMemberships(gymId);
});

/// Salonun üyeleri; ada göre aranır, canlı dinlenir.
final gymMembersProvider = StreamProvider.autoDispose
    .family<List<AppUser>, String>((ref, search) {
      final (isKnown, gymId) = _watchGymId(ref);
      if (!isKnown) return _pending();
      if (gymId == null) return Stream.value(const []);
      return ref
          .watch(userRepositoryProvider)
          .watchGymMembers(gymId: gymId, search: search);
    });

/// Üyeler listesinin satırları: üyeler, salonun üyelik kayıtlarıyla istemcide
/// eşleştirilir ve durumları `displayStatus` ile belirlenir.
final memberRowsProvider = Provider.autoDispose
    .family<AsyncValue<List<MemberRow>>, String>((ref, search) {
      final users = ref.watch(gymMembersProvider(search));
      final memberships = ref.watch(gymMembershipsProvider);
      for (final value in <AsyncValue<Object?>>[users, memberships]) {
        if (value.hasError && !value.isLoading) {
          return AsyncError(value.error!, value.stackTrace ?? StackTrace.empty);
        }
      }
      if (!users.hasValue || !memberships.hasValue) {
        return const AsyncLoading();
      }
      return AsyncData(
        MemberRows.build(
          users.requireValue,
          memberships.requireValue,
          DateTime.now(),
        ),
      );
    });

/// Salon yöneticisi S29 ya da S32'yi açtığında bir kez çalışan iki toplu
/// güncelleme: dondurma hakkı dolan üyelikler devam ettirilir, süresi dolanlar
/// `expired` yapılır. Ekran bu provider'ı yalnızca izler; sonucunu beklemez.
// BR-MBR-11, BR-MBR-13
final membershipMaintenanceProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  if (!ref.watch(permissionsProvider).contains(Permissions.membershipManage)) {
    return;
  }
  final actor = await ref.watch(currentUserProvider.future);
  final gymId = actor?.gymId;
  if (actor == null || gymId == null) return;
  // Dondurma hakkı salon ayarından okunur. Salon kaydının başka alanları
  // (ör. anlık doluluk) değişince bu işlem yeniden çalışmaz.
  final freezeMaxDays = await ref.watch(
    currentGymProvider.selectAsync((gym) => gym?.settings.freezeMaxDays),
  );
  if (freezeMaxDays == null) return;
  final repository = ref.read(membershipRepositoryProvider);
  final now = DateTime.now();
  // Önce devam ettirilir: devam ettirilen üyeliğin yeni bitişi de geçmişse
  // ikinci adım onu `expired` yapar.
  await repository.resumeExhausted(
    actor: actor,
    gymId: gymId,
    freezeMaxDays: freezeMaxDays,
    now: now,
  );
  await repository.expireEnded(gymId: gymId, now: now);
});

// P-6.4
/// Kimliği verilen üyenin kaydı; canlı dinlenir.
final gymMemberProvider = StreamProvider.autoDispose.family<AppUser?, String>(
  (ref, memberId) => ref.watch(userRepositoryProvider).watchUser(memberId),
);

/// Üyenin bu salondaki bütün üyelik kayıtları, yeniden eskiye.
final memberMembershipsProvider = StreamProvider.autoDispose
    .family<List<Membership>, String>((ref, memberId) {
      final (isKnown, gymId) = _watchGymId(ref);
      if (!isKnown) return _pending();
      if (gymId == null) return Stream.value(const []);
      return ref
          .watch(membershipRepositoryProvider)
          .watchMemberHistory(gymId: gymId, memberId: memberId);
    });

/// S34 formunun ihtiyaç duyduğu veriler bir arada.
typedef MembershipFormData = ({
  AppUser? member,
  List<MembershipPackage> activePackages,
  List<Membership> memberships,
});

final membershipFormDataProvider = Provider.autoDispose
    .family<AsyncValue<MembershipFormData>, String>((ref, memberId) {
      final member = ref.watch(gymMemberProvider(memberId));
      final packages = ref.watch(gymPackagesProvider);
      final memberships = ref.watch(memberMembershipsProvider(memberId));
      for (final value in <AsyncValue<Object?>>[
        member,
        packages,
        memberships,
      ]) {
        if (value.hasError && !value.isLoading) {
          return AsyncError(value.error!, value.stackTrace ?? StackTrace.empty);
        }
      }
      if (!member.hasValue || !packages.hasValue || !memberships.hasValue) {
        return const AsyncLoading();
      }
      return AsyncData((
        member: member.requireValue,
        // BR-MBR-01: pasif paket yeni satışta seçilemez.
        activePackages: [
          for (final package in packages.requireValue)
            if (package.isActive) package,
        ],
        memberships: memberships.requireValue,
      ));
    });
