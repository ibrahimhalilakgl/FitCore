# 03 – Teknik Mimari

| | |
|---|---|
| **Doküman sürümü** | 0.3 |
| **Son güncelleme** | 2026-12-24 |
| **Dayandığı dokümanlar** | `01-project-overview.md`, `02-functional-requirements.md` |

Bu doküman uygulamanın nasıl kurulacağını tanımlar: katmanlar, klasör yapısı, kodlama standartları ve teknik kararlar. Üretilen her kod bu dokümana uymak zorundadır; uymayan kod reddedilir ya da önce bu doküman güncellenir.

## 1. Genel mimari

```mermaid
flowchart TD
    UI["screens / widgets<br/>(arayüz)"] --> PR["providers<br/>(durum ve iş akışı)"]
    PR --> RE["repositories<br/>(koleksiyon başına veri erişimi)"]
    RE --> SV["services<br/>(Firebase SDK sarmalayıcıları)"]
    SV --> AU[("Firebase Authentication")]
    SV --> FS[("Cloud Firestore")]
    FS --- RU["Security Rules<br/>(backend yetkilendirmesi)"]
    MO["models"] -.-> UI
    MO -.-> PR
    MO -.-> RE
    CO["core<br/>(tema, yönlendirme, sabitler, hatalar)"] -.-> UI
    CO -.-> PR
    CO -.-> RE
```

Backend olarak ayrı bir sunucu yoktur. Mobil uygulama Firebase ile doğrudan konuşur; istemciye güvenilmediği için her okuma ve yazma Security Rules tarafından denetlenir (`06`).

## 2. Katmanlar

| Katman | Klasör | Sorumluluğu | Kullanabileceği katmanlar |
|---|---|---|---|
| Arayüz | `screens/`, `widgets/` | Ekranı çizer, kullanıcı girdisini alır, provider'ları dinler | `providers`, `models`, `core` |
| Durum | `providers/` | Ekranın ihtiyaç duyduğu veriyi sunar; kullanıcı işlemlerini yürütür; iş kurallarını uygular | `repositories`, `models`, `core` |
| Veri erişimi | `repositories/` | Bir koleksiyonun okuma, yazma ve sorgularını içerir; Firestore verisini modele çevirir; hataları `AppFailure`'a çevirir | `services`, `models`, `core` |
| Servis | `services/` | Firebase SDK'sını sarmalar | Firebase paketleri |
| Model | `models/` | Koleksiyonların Dart karşılığı; `fromMap`, `toMap`, `copyWith` | Yalnızca `core` |
| Çekirdek | `core/` | Tema, yönlendirme, sabitler, hata türleri, yardımcı işlevler | — |

Bağımlılık kuralları:

1. Bağımlılık yalnızca yukarıdan aşağıya akar. Bir repository bir provider'ı ya da ekranı kullanamaz.
2. `screens/` ve `widgets/` içinde Firebase paketleri içe aktarılmaz.
3. Firestore'a yalnızca repository'ler erişir; koleksiyon adları yalnızca `core/constants/collections.dart` içinde yazılır.
4. İş kuralı ekranda yazılmaz; provider'da ya da `core/utils/` içindeki saf işlevlerde yazılır.
5. `core/utils/` içindeki iş kuralı işlevleri (`user_rules.dart`, `membership_utils.dart` gibi) üzerinde çalıştıkları modelleri ve enum'ları kullanır; Firebase'e, provider'lara ve arayüze bağlı değildir.
6. İstisna: `core/router/` yönlendiriciyi kurar; bu yüzden ekranları kayıt eder (`screens`), oturum ve yetki durumunu okur (`providers`) ve kullanıcı kaydını tanır (`models`). Çekirdeğin geri kalanı hiçbir katmanı kullanmaz. Yönlendirme kararının kendisi (`route_guard.dart`) Firebase'e ve arayüze bağlı olmayan saf bir işlevdir.

## 3. Klasör yapısı

```
yenifit/                              depo kökü = Flutter projesi
├── docs/                             PDD dokümanları
├── lib/
│   ├── main.dart                     Firebase başlatma, ProviderScope
│   ├── app.dart                      MaterialApp.router, tema seçimi
│   ├── firebase_options.dart         flutterfire tarafından üretilir
│   ├── core/
│   │   ├── constants/                collections.dart, permissions.dart, app_strings.dart, app_constants.dart, notification_texts.dart
│   │   ├── errors/                   app_failure.dart, failure_mapper.dart
│   │   ├── router/                   app_router.dart, route_names.dart, route_guard.dart
│   │   ├── theme/                    app_theme.dart, theme_colors.dart, spacing.dart
│   │   └── utils/                    date_utils.dart, formatters.dart, validators.dart, user_rules.dart, gym_rules.dart, membership_utils.dart, visit_utils.dart, slot_utils.dart, workout_utils.dart, supplement_utils.dart, measurement_utils.dart, announcement_utils.dart, report_limits.dart
│   ├── models/                       koleksiyon başına bir dosya ve enums.dart
│   ├── services/                     auth_service.dart, firebase_providers.dart, preferences_provider.dart
│   ├── repositories/                 koleksiyon başına bir dosya
│   ├── providers/                    modül başına bir alt klasör
│   │   ├── auth/  user/  gym/  membership/  visit/  appointment/
│   │   └── workout/  supplement/  measurement/  notification/  dashboard/
│   ├── screens/                      rol alanı başına bir alt klasör
│   │   ├── auth/                     S01–S04
│   │   ├── common/                   S05–S09
│   │   ├── member/                   S10–S21
│   │   ├── trainer/                  S22–S28
│   │   ├── gym/                      S29–S37
│   │   └── admin/                    S38–S43
│   └── widgets/                      ortak bileşenler (05, Bölüm 4)
├── test/
│   ├── unit/                         model, yardımcı işlev, yetki testleri
│   ├── repositories/                 sahte Firestore ile repository testleri
│   └── widget/                       form ve durum bileşeni testleri
├── firestore-tests/                  Security Rules testleri (Node)
├── assets/seed/                      örnek katalog ve rol verisi (JSON)
├── firestore.rules
├── firestore.indexes.json
├── firebase.json
└── CLAUDE.md                         yapay zekâ için kalıcı çalışma kuralları
```

## 4. Durum yönetimi

Riverpod (`flutter_riverpod`) kullanılır. Kod üretimi kullanılmaz; provider'lar elle yazılır.

| İhtiyaç | Kullanılacak yapı |
|---|---|
| Repository ya da servis örneği | `Provider` |
| Canlı veri (liste, ana sayfa, bildirim sayısı) | `StreamProvider`; parametre gerekiyorsa `.family` |
| Bir kez okunan veri (rapor, katalog) | `FutureProvider` |
| Kullanıcı işlemi (kaydet, onayla, iptal et) | `AsyncNotifier`; durumu `AsyncValue<void>` |
| Ekrana özgü geçici durum (seçili filtre, arama metni) | `StateProvider` ya da `Notifier` |

Kurallar:

1. Ekranlar `ConsumerWidget` ya da `ConsumerStatefulWidget`'tır.
2. Veri `AsyncValue` olarak taşınır ve ekranda `AsyncValueView` bileşeniyle açılır (`05`, Bölüm 5). Böylece yükleniyor, hata ve boş durumları her ekranda aynı biçimde ele alınır.
3. Kullanıcı işlemleri ekrandan `ref.read(xController.notifier).islem()` biçiminde çağrılır; sonuç `ref.listen` ile dinlenip başarı ya da hata mesajı gösterilir.
4. Provider adları `camelCase` ve `Provider` sonekiyle biter: `activeMembershipProvider`, `gymMembersProvider`.

Tüm uygulamanın dayandığı çekirdek provider'lar (`providers/auth/` ve `providers/user/`):

| Provider | Türü | İçeriği |
|---|---|---|
| `authStateProvider` | `StreamProvider<User?>` | Firebase Authentication oturum durumu |
| `currentUserProvider` | `StreamProvider<AppUser?>` | Oturumdaki kullanıcının `users` kaydı (canlı) |
| `currentRoleProvider` | `StreamProvider<Role?>` | Kullanıcının rolüne ait `roles` kaydı (canlı) |
| `permissionsProvider` | `Provider<Set<String>>` | Kullanıcının etkin yetki kodları |
| `currentGymProvider` | `StreamProvider<Gym?>` | Kullanıcının bağlı olduğu salon (canlı) |

Bu kayıtlar canlı dinlendiği için rol, yetki ya da tema rengi değiştiğinde arayüz yeniden giriş gerektirmeden güncellenir (FR-USR-07).

## 5. Yönlendirme ve ekran erişimi

`go_router` kullanılır. Rota adları ve yolları `core/router/route_names.dart` içinde sabittir; ekran listesi `05`, Bölüm 8'dedir.

Yönlendirme kararı tek yerde, `route_guard.dart` içindeki `redirect` işlevinde verilir:

| Durum | Sonuç |
|---|---|
| Oturum durumu ya da kullanıcı kaydı yükleniyor | Açılış ekranı (S01) |
| Oturum yok ve rota korumalı | Giriş ekranı (S02) |
| Oturum var ve rota giriş/kayıt ekranı | Rolün ana sayfası |
| Kullanıcı kaydı pasif | Oturum kapatılır, giriş ekranında neden gösterilir |
| Rota bir yetki gerektiriyor ve kullanıcıda yok | Rolün ana sayfası ve "Bu sayfaya erişim yetkiniz yok" mesajı |
| Diğer | İstenen ekran |

Her rota tanımında gerektirdiği yetki kodu yazılır. Her rolün alt menüsü `StatefulShellRoute` ile kurulur; menü öğeleri `permissionsProvider`'a göre süzülür.

## 6. Veri erişimi kuralları

1. **Model:** Her koleksiyonun `models/` altında değişmez (immutable) bir sınıfı vardır. `fromMap(String id, Map<String, dynamic> data)`, `toMap()` ve `copyWith()` içerir. Enum alanları `enums.dart` içindeki Dart enum'larına çevrilir; tanınmayan değer hata fırlatmaz, varsayılan değere düşer.
2. **Repository:** Her koleksiyonun bir repository'si vardır. Yöntem adları ne yaptığını söyler: `watchGymMembers(gymId)`, `createMembership(...)`. Repository dışarıya `Map` ya da `DocumentSnapshot` döndürmez; model döndürür.
3. **Zaman damgaları:** `createdAt` ve `updatedAt` her zaman `FieldValue.serverTimestamp()` ile yazılır.
4. **Salon süzgeci:** Salona ait koleksiyonlardaki her sorgu `gymId` koşulu içerir. Security Rules koşulsuz sorguyu reddeder.
5. **Toplu yazma:** Birden fazla kaydı etkileyen işlem tek `WriteBatch` ile yapılır (NFR-10). Hangi işlemin hangi kayıtları yazdığı modül dokümanında listelenir.
6. **Sayfalama:** Uzun listeler `limit(20)` ve `startAfterDocument` ile sayfalanır (NFR-05).
7. **Arama:** Ada göre arama, küçük harfe çevrilmiş alan (`fullNameLower`, `nameLower`) üzerinde önek aramasıdır.
8. **Canlı ya da tek seferlik:** Başka bir kullanıcının işlemiyle değişebilen veri (liste, durum, sayaç) akış olarak, rapor ve katalog tek seferlik okunur.

## 7. Hata yönetimi

Repository'ler Firebase hatalarını yakalar ve `core/errors/app_failure.dart` içindeki türlere çevirir. Ekranlar Firebase hata kodlarını bilmez.

| Tür | Ne zaman | Kullanıcıya gösterilen mesaj |
|---|---|---|
| `AuthFailure` | Giriş, kayıt, şifre işlemleri | Hata koduna göre (`06`, Bölüm 2.5) |
| `PermissionFailure` | Security Rules isteği reddetti | "Bu işlem için yetkiniz yok." |
| `NetworkFailure` | Bağlantı yok ya da zaman aşımı | "İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip yeniden deneyin." |
| `NotFoundFailure` | Kayıt bulunamadı | "Kayıt bulunamadı." |
| `ConflictFailure` | Kayıt zaten var (dolu randevu saati, yinelenen değerlendirme) | İşleme özgü mesaj |
| `ValidationFailure` | İş kuralı ihlali | Kuralın kendi mesajı |
| `UnknownFailure` | Diğer | "Beklenmeyen bir hata oluştu. Lütfen yeniden deneyin." |

Hata gösterimi: veri yüklenirken oluşan hata ekranın içinde `ErrorState` bileşeniyle ve "Yeniden dene" düğmesiyle; kullanıcı işleminde oluşan hata `SnackBar` ile gösterilir.

## 8. Kodlama standartları

| Konu | Kural |
|---|---|
| Biçim | `dart format`; `flutter analyze` uyarısız geçer (`flutter_lints`) |
| Dosya adı | `snake_case.dart`; ekranlar `_screen.dart`, repository'ler `_repository.dart` ile biter |
| Sınıf adı | `PascalCase`; `LoginScreen`, `MembershipRepository`, `MembershipController` |
| Dil | Tanımlayıcılar İngilizce; arayüz metinleri ve kod açıklamaları Türkçe |
| Sabitler | Koleksiyon adı, yetki kodu ve enum değeri kod içinde düz metin olarak yazılmaz; `core/constants/` kullanılır |
| Metinler | Yinelenen arayüz metinleri ve hata mesajları `app_strings.dart` içindedir |
| Widget | `const` kurucu kullanılır; 300 satırı geçen ekran alt bileşenlere bölünür |
| Material içe aktarımı | Material bileşenleri `package:material_ui/material_ui.dart` ile içe aktarılır; `package:flutter/material.dart` kullanılmaz (K-11) |
| Dosya başlığı | Her kod dosyasının ilk satırı, dosyayı üreten promptun numarası ve kısa açıklamasıdır: `// P-6.1 – Üyelik hesapları`. Birden fazla prompttan beslenen dosyada hepsi yazılır; dosya içindeki bölümler ilgili prompt numarasıyla işaretlenir |
| Açıklama | Yalnızca kodun neden öyle olduğunu anlatan açıklama yazılır; iş kuralı uygulayan satırda kural numarası belirtilir (`// BR-MBR-03`) |
| Test adı | Her testin adı doğruladığı kabul kriterinin koduyla başlar: `test('AC-6.1 30 günlük üyelik 30. günün sonunda biter', ...)`. Kural testlerinin adı `RT` numarasıyla başlar |
| Günlükleme | `print` kullanılmaz; `debugPrint` kullanılır |
| Gizli bilgi | Servis hesabı anahtarı, şifre ve benzeri değerler depoya girmez |

## 9. Paketler

Paketlerin güncel kararlı sürümleri kullanılır; sürümler `pubspec.lock` ile sabitlenir. Bu listede olmayan bir paket eklenecekse önce bu doküman güncellenir.

| Paket | Amaç |
|---|---|
| `material_ui` | Material 3 arayüz bileşenleri ve Türkçe yerelleştirme sınıfları (K-11) |
| `firebase_core`, `firebase_auth`, `cloud_firestore` | Firebase bağlantısı, kimlik doğrulama, veritabanı |
| `flutter_riverpod` | Durum yönetimi |
| `go_router` | Yönlendirme |
| `intl` | Tarih, saat ve para biçimi (tr_TR) |
| `fl_chart` | Ölçüm ve rapor grafikleri |
| `qr_flutter` | Üyenin QR kodunu çizme |
| `mobile_scanner` | Kamerayla QR okuma |
| `shared_preferences` | Açık/koyu tema tercihini cihazda saklama |
| `flutter_lints` (geliştirme) | Kod kalitesi kuralları |
| `fake_cloud_firestore`, `firebase_auth_mocks`, `mocktail` (geliştirme) | Testlerde Firebase yerine sahte nesneler |

Flutter şablonunun eklediği `cupertino_icons` paketi kullanılmadığı için kaldırılır (uygulama yalnızca Material simgelerini kullanır). `flutter` ve `flutter_test`, Flutter SDK'sının kendi parçalarıdır; bu listede ayrıca sayılmaz.

## 10. Firebase yapılandırması

| Konu | Karar |
|---|---|
| Proje | Tek Firebase projesi (geliştirme ve teslim için aynı): "YeniFit", proje kimliği `yenifit-4b11b` |
| Firestore | Standard sürüm, `(default)` veritabanı, konum `europe-west3` (Frankfurt); konum sonradan değiştirilemez |
| Plan | Spark (ücretsiz) |
| Kullanılan ürünler | Authentication (e-posta/şifre), Cloud Firestore |
| Android uygulama kimliği | `com.yenifit.app` |
| Uygulama bağlantısı | `flutterfire configure` ile `firebase_options.dart` üretilir |
| Kurallar ve dizinler | `firestore.rules` ve `firestore.indexes.json` depoda tutulur; `firebase deploy --only firestore` ile yüklenir. Firebase konsolundan elle kural değiştirilmez. |
| Yerel test | Security Rules testleri Firebase Emulator üzerinde çalışır: `cd firestore-tests && npm test`. Emülatör 8721 portunu kullanır (`firebase.json`); proje kimliği `demo-yenifit` olduğu için testler gerçek Firebase projesine hiçbir koşulda bağlanmaz |
| İlk kurulum | İlk platform yöneticisi ve başlangıç verisi: `06`, Bölüm 8 |

Geliştirme ortamı (20 Aralık 2026'da kurulan sürümler):

| Araç | Sürüm | Not |
|---|---|---|
| Flutter | 3.50.3 (stable) | Dart 3.14.3 |
| Android SDK platformu | 36 (Android 16) | Flutter'ın derleme ve hedef sürümü; en düşük desteklenen sürüm 24 (Android 7.0) |
| Android NDK | 28.2.13676358 | Flutter'ın istediği sürüm |
| Ek Android SDK platformları ve CMake | 34, 35; CMake 3.22.1 | Firebase ve kamera paketleri istediği için ilk derlemede Gradle tarafından kendiliğinden kuruldu (24 Aralık 2026) |
| Gradle / Android Gradle Plugin | 9.5.0 / 9.3.1 | Flutter şablonundan gelir |
| JDK | 21 | |
| Sanal cihaz | `YeniFit_Pixel_8`, Android 16 | `flutter emulators --launch YeniFit_Pixel_8` ile açılır |
| Firebase CLI | 15.40.0 | |
| FlutterFire CLI | 1.5.0 | |
| Node.js | 20 | Firebase CLI ve kural testleri için |

Android Studio kullanılmaz; SDK ve sanal cihaz komut satırı araçlarıyla kurulmuştur.

`google-services.json` ve `firebase_options.dart` depoda tutulur; bunlar gizli anahtar değil, proje tanımlayıcısıdır ve erişim Security Rules ile korunur. Servis hesabı anahtarı depoya girmez.

## 11. Test stratejisi

| Tür | Araç | Kapsam |
|---|---|---|
| Birim testi | `flutter_test` | Modellerin `fromMap`/`toMap` dönüşümü; kalan gün, dondurma, boş saat üretimi hesapları; doğrulayıcılar; yetki denetimi |
| Repository testi | `fake_cloud_firestore` | Sorguların doğru süzmesi, toplu yazmaların doğru kayıtları oluşturması |
| Widget testi | `flutter_test` | Form doğrulama mesajları; yükleniyor, hata ve boş durum bileşenleri; role göre menü |
| Security Rules testi | Firebase Emulator, `@firebase/rules-unit-testing` | Her koleksiyon için her rolün izinli ve izinsiz işlemleri (`06`, Bölüm 9) |
| Elle test | Android emülatörü ya da cihaz | Modül dokümanlarındaki `TC` senaryoları, dört rolün hesabıyla |

Her prompt kümesinin kabul kriterleri (`AC-x.y`) nasıl doğrulanacağını belirtir: birim testi, widget testi, kural testi ya da elle. Otomatik doğrulanan her kriterin, adı o kriterin koduyla başlayan bir testi olur. Bir prompt, testleri geçmeden ve "elle" işaretli kriterleri denenmeden tamamlanmış sayılmaz (`prompts/README.md`, Bölüm 7). Test sonuçları prompt günlüğüne işlenir.

## 12. Git kuralları

- Ana dal `main`'dir.
- Commit ve push, öğrencinin talimatıyla (prompt günlüğü G-011, G-012) her prompt bitip doğrulandıktan sonra yapay zekâ aracı tarafından öğrencinin git kimliğiyle yapılır. Zorla push yapılmaz; geçmiş yeniden yazılmaz.
- Commit mesajı biçimi: `<tür>(<modül>): <özet>`. Türler: `feat`, `fix`, `docs`, `test`, `refactor`, `chore`. Örnek: `feat(auth): giriş, kayıt ve şifre sıfırlama ekranları (P-3.5)`.
- Kod üreten her commit mesajının sonunda ilgili promptun numarası yazılır. Her prompt ayrı commit olur. Böylece commit geçmişinden prompta, prompttan gereksinime gidilebilir.
- Doküman değişikliği ile ona bağlı kod değişikliği aynı commit'te ya da doküman önce olacak şekilde gönderilir.

## 13. Mimari kararlar

| No | Karar | Gerekçe | Vazgeçilen seçenek |
|---|---|---|---|
| K-01 | Backend olarak Firebase | Ödevin online backend, kimlik doğrulama ve backend yetkilendirmesi şartlarını sunucu yazmadan karşılar | Kendi REST sunucumuz: süreyi ikiye böler |
| K-02 | Durum yönetimi için Riverpod | `AsyncValue` yükleniyor/hata/veri durumlarını zorunlu kılar; provider'lar sahte nesnelerle kolayca test edilir | `setState`: ekranlar büyüdükçe yönetilemez |
| K-03 | Kod üretimi yok | Derleme adımı ve üretilmiş dosya olmaz; her satır okunup açıklanabilir | `freezed`, `json_serializable`, `riverpod_generator` |
| K-04 | Rol `users` kaydında, yetkiler `roles` kaydında tutulur | Cloud Functions gerekmez; rol ve yetki değişikliği anında yansır; uygulama ve Security Rules aynı kaydı okur | Custom claims: sunucu kodu ister, değişiklik oturum yenilenene kadar yansımaz |
| K-05 | Çok salonlu yapı `gymId` alanıyla kurulur | Sorgular ve kurallar tek desenle yazılır; platform yöneticisi salonlar arası sorgu yapabilir | Salon başına alt koleksiyon: salonlar arası sorgu ve rapor zorlaşır |
| K-06 | Koleksiyonlar üst düzeydedir | Her koleksiyon bağımsız sorgulanır; kurallar daha yalındır | Alt koleksiyonlar |
| K-07 | Görsel yükleme yok | Cloud Storage ücretli plan gerektirir | Görseli Firestore'da metin olarak saklamak: kayıt boyutunu şişirir |
| K-08 | Zamanlanmış işler ilgili kullanıcı uygulamayı açtığında yapılır | Cloud Functions yok; ayrıca hiçbir ekran ve kural güncellenmemiş durum alanına güvenmez, tarihe bakar | Zamanlanmış Cloud Function |
| K-09 | Klasör yapısı katman önceliklidir | Dersin önerdiği yapıyla aynıdır | Modül öncelikli yapı |
| K-10 | Aynı saate çift randevu, kimliği önceden belli bir kilit kaydıyla engellenir (`appointment_slots`) | Security Rules sorgu yapamaz; aynı kimlikle ikinci kayıt oluşturulamayacağı için kural backend'de kesin olarak uygulanır | Yalnızca istemcide kontrol: iki kullanıcı aynı anda bastığında çakışma olur |
| K-11 | Material bileşenleri `material_ui` paketinden alınır | Kurulu Flutter sürümünde (3.50) Material bileşenleri Flutter'ın çekirdeğinden ayrılıp bu pakete taşınmıştır; `flutter create` şablonu bu paketi kullanır ve `package:flutter/material.dart` kullanımdan kaldırılmış olarak işaretlidir. `go_router` ve `flutter_riverpod` da bu pakete geçmiştir. `fl_chart` ve `qr_flutter` eski kitaplığı içe aktarır; ancak kullandığımız çizgi ve sütun grafikleri ile QR bileşeni temaya ya da yerelleştirmeye eski kitaplık üzerinden erişmediği için uyumluluk köprüsü (`MaterialUiCompatibilityBridge`) gerekmez | `package:flutter/material.dart`: analizde kullanımdan kaldırma uyarısı verir ve `go_router` ile iki ayrı Material kitaplığı karışır |
