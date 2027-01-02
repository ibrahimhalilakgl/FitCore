# 03 – Kimlik Doğrulama ve Yönlendirme

**Amaç:** Kullanıcının kayıt olup giriş yapabilmesi, oturumunun sürdürülmesi ve her kullanıcının yalnızca yetkili olduğu ekranlara yönlendirilmesi.

**Bağlam:** P-1.2 `AppFailure` ve sabitler, P-1.4 `Validators`, P-1.5 ortak bileşenler (`PermissionGate`), P-2.2 `AppUser`, `Role`, `Gym` modelleri, P-2.6 Firebase provider'ları, P-2.7 `users` ve `roles` kuralları, P-2.11 `roles.json`. Dayanılan dokümanlar: `modules/auth.md` (tamamı), `docs/06` Bölüm 1–5 ve 8, `docs/03` Bölüm 4, 5 ve 7, `docs/05` Bölüm 3 ve 8.

**Karşılanan gereksinimler:** FR-AUTH-01 – FR-AUTH-08, FR-USR-07. **Ekranlar:** S01, S02, S03, S04, S07.

## Promptlar

### P-3.1 – Kimlik doğrulama servisi ve repository'ler
```text
lib/services/auth_service.dart: AuthService — kayıt (hesabı oluşturur, görünen adı yazar),
giriş, çıkış, şifre sıfırlama e-postası, oturum akışı (authStateChanges). Firebase hataları
failure_mapper ile AuthFailure'a çevrilir. Şifre hiçbir yerde saklanmaz ve günlüğe yazılmaz.

lib/repositories/ altında:
- UserRepository: createUser(uid, email, fullName) — kaydı her zaman role "member",
  gymId null, isActive true ile oluşturur (BR-AUTH-01); watchUser(uid).
  watchUser, yeni oluşturulan kaydı sunucu onaylamadan yaymaz (BR-AUTH-09).
- RoleRepository: watchRole(roleCode); rolesExist(); seedDefaultRoles() —
  assets/seed/roles.json dosyasındaki dört rolü tek toplu yazmayla yükler.
- GymRepository: watchGym(gymId).
E-posta kaydedilmeden ve girişte kullanılmadan önce kırpılır ve küçük harfe çevrilir
(BR-AUTH-02).
```

### P-3.2 – Çekirdek provider'lar
```text
lib/providers/auth/ ve lib/providers/user/ altında docs/03 Bölüm 4'teki beş provider'ı yaz:
authStateProvider, currentUserProvider, currentRoleProvider, permissionsProvider,
currentGymProvider.
- permissionsProvider: rol "super_admin" ise permissions.dart'taki tüm yetkileri, değilse
  rol kaydındaki yetkileri döndürür; kullanıcı ya da rol kaydı yoksa boş küme.
- Kullanıcı, rol ve salon kayıtları canlı dinlenir; rol ya da yetki değiştiğinde arayüz
  yeniden giriş gerektirmeden güncellenir (FR-USR-07).
- Çıkışta kullanıcıya bağlı provider'lar sıfırlanır (BR-AUTH-06).
PermissionGate'i P-1.5'teki geçici provider yerine permissionsProvider'a bağla.
```

### P-3.3 – Yönlendirme ve erişim denetimi
```text
lib/core/router/ altında:
- route_names.dart: docs/05 Bölüm 8'deki 43 ekranın her biri için rota adı, yolu ve
  gerektirdiği yetki kodu (ya da "misafir", "oturum", belirli rol).
- route_guard.dart: yönlendirme kararını veren saf işlev. Girdi: oturum durumu, kullanıcı
  kaydı, yetkiler, hedef rota. Çıktı: yönlendirilecek yol ya da null. docs/03 Bölüm 5'teki
  tablonun her satırını uygula. Firebase'e bağımlı olmasın.
- app_router.dart: go_router; 43 rotanın tamamı kayıtlı. Henüz yazılmamış ekranlar için ekran
  adını ve "Bu ekran henüz hazırlanmadı" metnini gösteren tek bir PlaceholderScreen kullan.
  Oturum, kullanıcı ya da yetki değiştiğinde yönlendirme yeniden değerlendirilsin.
test/unit/auth/route_guard_test.dart dosyasını yaz.
```

### P-3.4 – Rol kabukları ve menü
```text
lib/screens/ altında her rol için alt menülü kabuk (StatefulShellRoute) yaz; sekmeler ve
"Menü" sekmesindeki öğeler docs/05 Bölüm 3'teki tabloyla aynı olsun.
- Menü öğeleri permissionsProvider'a göre süzülür; yetkisi olmayan öğe gösterilmez.
- Salonu olmayan üyenin alt menüsünde yalnızca "Ana Sayfa" ve "Menü" bulunur.
- Ana sayfanın seçimi rol koduna göre yapılır (docs/06 Bölüm 3; BR-DSH-01); bunun dışında
  rol karşılaştırması yazma.
- Ana sayfalar şimdilik PlaceholderScreen'dir (küme 13'te yazılır).
```

### P-3.5 – Giriş, kayıt ve şifre sıfırlama ekranları
```text
modules/auth.md Bölüm 4'e göre S01 (açılış), S02 (giriş), S03 (kayıt) ve S04 (şifre
sıfırlama) ekranlarını yaz; doğrulama kuralları aynı dokümanın Bölüm 6'sındaki tablodur.
- İşlemler bir AsyncNotifier denetleyicisi üzerinden yapılır; düğme işlem sürerken
  ilerleme göstergesi gösterir.
- Kayıt başarılıysa kullanıcı üye ana sayfasına yönlendirilir.
- Şifre sıfırlama, adres kayıtlı olsun ya da olmasın aynı bilgi mesajını gösterir
  (BR-AUTH-04).
- Oturum var ama users kaydı yoksa kayıt Authentication hesabındaki bilgilerle yeniden
  oluşturulur (BR-AUTH-05).
- S01: kullanıcı kaydı 10 saniye içinde yüklenemezse hata mesajı ve "Yeniden dene".
test/widget/auth/ altında giriş ve kayıt formu testlerini yaz.
```

### P-3.6 – Ayarlar, pasif hesap ve ilk kurulum
```text
- S07 Ayarlar: tema seçimi (sistem, açık, koyu; shared_preferences ile saklanır), "Çıkış yap"
  (onay penceresiyle), uygulama adı ve sürümü.
- Pasif hesap (BR-AUTH-03): users.isActive false ise oturum kapatılır ve S02'nin üstünde
  "Hesabınız devre dışı bırakılmış. Lütfen yönetimle iletişime geçin." bandı gösterilir.
  Oturum açıkken pasifleştirilen kullanıcı için de geçerlidir.
- İlk kurulum (BR-AUTH-07): kullanıcının rolüne ait roles kaydı yoksa platform yöneticisine
  "Varsayılan rolleri yükle" düğmesi olan bir kurulum ekranı, diğer kullanıcılara "Sistem
  kurulumu henüz tamamlanmadı." mesajı gösterilir.
```

### P-3.7 – Şifre değiştirme (Ö2)
```text
S07'ye "Şifre değiştir" ekle: mevcut şifre, yeni şifre, yeni şifre tekrar. Kullanıcı önce
mevcut şifresiyle yeniden doğrulanır, sonra şifre güncellenir (BR-AUTH-08). Yanlış mevcut
şifrede "E-posta ya da şifre hatalı." yerine "Mevcut şifreniz hatalı." gösterilir.
```

## Kabul Kriterleri

- **AC-3.1** Geçerli bilgilerle kayıt olunca `users` kaydı `role: member`, `gymId: null`, `isActive: true` ile oluşur ve üye ana sayfası açılır (TC-AUTH-01). — birim testi, elle
- **AC-3.2** Kayıtlı bir e-postayla kayıt "Bu e-posta adresiyle zaten bir hesap var." mesajını verir (TC-AUTH-02). — elle
- **AC-3.3** Kayıt formu boş, hatalı e-posta, kısa şifre ve eşleşmeyen şifreyle gönderilince her alanın altında kendi mesajı görünür ve istek gönderilmez (TC-AUTH-03). Giriş formu da boş ya da hatalı e-postayla gönderilince alanların altında mesaj gösterir ve istek göndermez (TC-AUTH-14). — widget testi
- **AC-3.4** Yanlış şifreyle giriş "E-posta ya da şifre hatalı." mesajını verir (TC-AUTH-05). — elle
- **AC-3.5** Uygulama kapatılıp açılınca giriş istenmeden ana sayfa açılır (TC-AUTH-06). — elle
- **AC-3.6** Çıkıştan sonra geri tuşuyla korumalı ekrana dönülemez (TC-AUTH-07). — elle
- **AC-3.7** Şifre sıfırlama, kayıtlı ve kayıtsız e-postada aynı bilgi mesajını gösterir (TC-AUTH-08). — elle
- **AC-3.8** Oturumu açık bir kullanıcı pasifleştirilince oturumu kapanır ve giriş ekranında neden görünür (TC-AUTH-09). — widget testi, elle
- **AC-3.9** Yönlendirme karar işlevi `docs/03` Bölüm 5'teki tablonun her satırı için doğru sonucu verir. — birim testi
- **AC-3.10** `permissionsProvider`: `super_admin` tüm yetkilere, diğer roller yalnızca rol kaydındaki yetkilere sahiptir; rol kaydı yoksa küme boştur. — birim testi
- **AC-3.11** E-posta, baştaki ve sondaki boşluklar atılarak ve küçük harfe çevrilerek kullanılır (BR-AUTH-02). — birim testi
- **AC-3.12** Dört rolün her biri `docs/05` Bölüm 3'teki alt menüyü görür (TC-AUTH-11); sekme ve menü öğeleri yetkiye, salona ve salonun açık modüllerine göre süzülür. — birim testi, elle
- **AC-3.13** 43 ekranın tamamı yönlendiricide kayıtlıdır; yollar `docs/05` Bölüm 8 ile aynıdır. — birim testi
- **AC-3.14** `roles` boşken platform yöneticisi rolleri yükleyebilir; diğer kullanıcılar kurulum mesajını görür (BR-AUTH-07). — widget testi, elle
- **AC-3.15** İnternet kapalıyken giriş denemesi bağlantı hatası mesajı gösterir; uygulama çökmez (TC-AUTH-12). — elle
- **AC-3.16** S07'de seçilen tema (sistem, açık, koyu) anında uygulanır, cihazda saklanır ve uygulama yeniden açıldığında korunur; "Çıkış yap" onay ister. — birim testi, widget testi
- **AC-3.17** Yeni kayıtta `users` kaydı sunucuya ulaşmadan (yerel yazma beklerken) `watchUser` kullanıcıyı yaymaz; sunucu onayladığında yayar. Sunucuda kaydı olmayan oturumun rol kaydı okuması kurallarca reddedilir, kayıt yazılınca kabul edilir (BR-AUTH-09, TC-AUTH-15). — birim testi, kural testi, elle
- **AC-3.18** Rol kaydı okunamadığında kurulum ekranı gösterilmez; kurulum ekranı yalnızca rol kaydı gerçekten yokken görünür (BR-AUTH-09). — widget testi

## Kapsam Dışı

- Google, Apple ya da telefonla giriş; e-posta doğrulaması; hesap silme.
- Profil ekranı ve kullanıcı yönetimi (küme 04); ana sayfaların içeriği (küme 13).

## Çıktılar

`lib/services/auth_service.dart`, `lib/repositories/user_repository.dart`, `lib/repositories/role_repository.dart`, `lib/repositories/gym_repository.dart`, `lib/providers/auth/*`, `lib/providers/user/*`, `lib/core/router/*`, `lib/screens/auth/*` (S01–S04, kurulum ekranı), `lib/screens/common/settings_screen.dart`, `lib/screens/common/placeholder_screen.dart`, dört rol kabuğu, `test/unit/auth/*`, `test/widget/auth/*`
