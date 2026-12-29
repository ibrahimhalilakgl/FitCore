// P-3.3 – Yönlendirme kararı (docs/03, Bölüm 5)
import '../../models/app_user.dart';
import 'route_names.dart';

/// Yönlendirme kararının dayandığı durum. Firebase'e ya da arayüze bağlı
/// değildir; bu yüzden karar işlevi tek başına test edilebilir.
class GuardState {
  const GuardState({
    required this.isLoading,
    required this.isSignedIn,
    this.user,
    this.permissions = const {},
  });

  /// Oturum durumu ya da kullanıcı kaydı henüz yüklenmedi.
  final bool isLoading;

  /// Authentication oturumu var mı.
  final bool isSignedIn;

  /// Oturumdaki kullanıcının `users` kaydı.
  final AppUser? user;

  /// Kullanıcının etkin yetki kodları.
  final Set<String> permissions;

  @override
  bool operator ==(Object other) =>
      other is GuardState &&
      other.isLoading == isLoading &&
      other.isSignedIn == isSignedIn &&
      other.user?.id == user?.id &&
      other.user?.role == user?.role &&
      other.user?.isActive == user?.isActive &&
      other.permissions.length == permissions.length &&
      other.permissions.containsAll(permissions);

  @override
  int get hashCode => Object.hash(
    isLoading,
    isSignedIn,
    user?.id,
    user?.role,
    user?.isActive,
    permissions.length,
  );
}

/// Giriş ekranına "hesap pasif" nedeniyle dönüldüğünü belirten adres.
final String inactiveLoginLocation = '${Routes.login.path}?inactive=1';

/// [location] adresine gitmek isteyen kullanıcı için yönlendirilecek adresi,
/// yönlendirme gerekmiyorsa null döndürür. docs/03 Bölüm 5'teki tablonun
/// satırları sırayla uygulanır.
String? guardRedirect({required GuardState state, required String location}) {
  final route = Routes.match(location);

  // 1. Oturum durumu ya da kullanıcı kaydı yükleniyor → açılış ekranı.
  if (state.isLoading) {
    return route == Routes.splash ? null : Routes.splash.path;
  }

  // 2. Oturum yok: yalnızca misafir ekranları açılır; diğerleri girişe gider.
  final user = state.user;
  if (!state.isSignedIn || user == null) {
    final isGuestRoute = route?.access.type == RouteAccessType.guest;
    return isGuestRoute ? null : Routes.login.path;
  }

  // 4. Kullanıcı kaydı pasif → giriş ekranı; nedeni orada gösterilir. Oturumu
  // kapatmak bu işlevin işi değildir (BR-AUTH-03, P-3.6).
  if (!user.isActive) {
    return location == inactiveLoginLocation ? null : inactiveLoginLocation;
  }

  final home = Routes.homeFor(user.role).path;

  // 3. Oturum var ve rota giriş/kayıt ekranı (ya da açılış, ya da tanımsız
  // bir adres) → rolün ana sayfası.
  if (route == null ||
      route.access.type == RouteAccessType.guest ||
      route.access.type == RouteAccessType.open) {
    return home;
  }

  switch (route.access.type) {
    case RouteAccessType.role:
      // Başka rolün ana sayfası istenirse kullanıcı kendi ana sayfasına gider.
      return route.access.role == user.role ? null : home;
    case RouteAccessType.permission:
      // 5. Rota bir yetki gerektiriyor ve kullanıcıda yok → ana sayfa ve
      // "Bu sayfaya erişim yetkiniz yok" mesajı.
      final allowed = route.access.permissions.any(state.permissions.contains);
      return allowed ? null : '$home?denied=1';
    case RouteAccessType.session:
    case RouteAccessType.guest:
    case RouteAccessType.open:
      // 6. Diğer → istenen ekran.
      return null;
  }
}
