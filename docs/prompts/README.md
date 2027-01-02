# Prompt Driven Development (PDD) – YeniFit

| | |
|---|---|
| **Doküman sürümü** | 0.3 |
| **Son güncelleme** | 2026-12-24 |
| **Değişiklik** | 0.2: prompt dokümanları dersin örnek projesindeki biçime getirildi (numaralı promptlar, numaralı kabul kriterleri, çıktılar, izlenebilirlik). Bkz. prompt günlüğü G-006. 0.3: genel kurallara Material içe aktarım kuralı eklendi (G-008). |

Bu klasör, yapay zekâya verilen komutların **tek doğruluk kaynağıdır**. Uygulamadaki her özellik, burada numaralandırılmış bir prompt kümesinden türetilir. Kod değişecekse önce ilgili prompt (ve dayandığı doküman) güncellenir, sonra kod prompttan yeniden üretilir ya da düzenlenir.

## 1. Yöntem

1. **Özelliği tanımla.** Gereksinimler `docs/02`, modülün ekranları ve iş kuralları `docs/modules/` altında yazılır.
2. **Prompt kümesini yaz.** Her küme, sırayla verilecek 1..n adet net prompt içerir. Her prompt tek bir sorumluluğa odaklanır: model, iş kuralı, veri erişimi, ekran, test.
3. **Kabul kriterlerini yaz.** Ölçülebilir, test edilebilir maddeler (`AC-x.y`).
4. **Üret.** Promptlar yapay zekâ asistanına sırasıyla verilir.
5. **Doğrula.** `flutter analyze` ve `flutter test` çalıştırılır; kabul kriterleri tek tek kontrol edilir; öğrenci uygulamayı emülatörde dener.
6. **Kaydet.** Verilen prompt ve sonucu `prompt-log.md` dosyasına işlenir; Bölüm 5'teki izlenebilirlik tablosu güncellenir; commit atılır (`docs/03`, Bölüm 12).

## 2. Prompt şablonu

Her prompt dosyası aynı başlıkları kullanır:

| Başlık | İçerik |
|---|---|
| **Amaç** | Özelliğin tek cümlelik hedefi |
| **Bağlam** | Önceki promptlardan gelen bağımlılıklar ve dayanılan dokümanlar |
| **Promptlar** | Asistana verilecek, kopyala-yapıştır hazır metinler (`P-x.y`) |
| **Kabul Kriterleri** | Doğrulanabilir maddeler (`AC-x.y`); her birinin sonunda nasıl doğrulanacağı yazar |
| **Kapsam Dışı** | Bilinçli olarak yapılmayanlar |
| **Çıktılar** | Üretilen dosyalar ve testler |

Numaralama: `P-6.4`, 06 numaralı kümenin dördüncü promptudur. `AC-6.4`, aynı kümenin dördüncü kabul kriteridir; prompt ile kriter numaraları birbirine karşılık gelmek zorunda değildir.

Başlığında "(Ö2)" yazan promptlar ikinci öncelik gereksinimlerine aittir ve tüm kümelerin Ö1 promptları tamamlandıktan sonra verilir (`docs/01`, Bölüm 10).

## 3. Promptlar nasıl verilir

Asistana bir prompt iki yoldan biriyle verilir; ikisi de aynı sonucu doğurur:

- Prompt metni dosyadan kopyalanıp yapıştırılır.
- Numarasıyla istenir: "`docs/prompts/06-membership.md` dosyasındaki P-6.4'ü uygula."

Kurallar:

- Promptlar numara sırasıyla verilir. Bir kümenin "Bağlam" bölümündeki promptlar tamamlanmadan o kümeye başlanmaz.
- Bir küme, "Bağlam" bölümünde sayılan modül dokümanının tamamına bağlıdır. Prompt metninde numarası geçmeyen iş kuralları (`BR`), doğrulama kuralları ve boş durum metinleri de geçerlidir; prompt metni bunların özeti, modül dokümanı ayrıntısıdır.
- Varsayılan olarak tek seferde tek prompt verilir. Asistan promptu uygular, kabul kriterlerini doğrular, ne yaptığını anlatır ve durur. Öğrenci bir kümenin kalan promptlarını birlikte de isteyebilir; bu durumda promptlar yine sırayla, her biri ayrı doğrulama, ayrı günlük kaydı ve ayrı commit ile uygulanır.
- Sonuç günlüğe işlenir ve promptun commit'i atılır; öğrenci üretilen kodu inceler ve uygulamayı dener. Sonra sıradaki prompt verilir.
- Üretilen kod beklendiği gibi değilse prompt metni değiştirilmeden düzeltme istenir ve bu, günlükte ayrı bir kayıt olur. Eksiklik promptun kendisinden kaynaklanıyorsa önce prompt düzeltilir.

## 4. Genel kurallar (tüm promptlara eklenen sistem bağlamı)

Aşağıdaki metin her promptun başına eklenmiş sayılır. Claude Code kullanılırken bu kurallar depodaki `CLAUDE.md` dosyasından her oturumda kendiliğinden yüklenir; başka bir asistan kullanılırsa metin promptun başına yapıştırılır.

```text
Sen deneyimli bir Flutter ve Firebase geliştiricisisin.
Proje: "YeniFit – Spor Salonu ve Kişisel Antrenör (PT) Yönetim Sistemi".

- Teknoloji: Flutter (Material 3), Dart 3, Firebase Authentication, Cloud Firestore,
  Riverpod, go_router. Paket listesi docs/03 Bölüm 9'dadır; listede olmayan paket ekleme.
- Material bileşenlerini package:material_ui/material_ui.dart ile içe aktar;
  package:flutter/material.dart kullanma (docs/03 Bölüm 13, K-11).
- Arayüz dili Türkçe; kod (sınıf, değişken, koleksiyon ve alan adları) İngilizce.
- Katmanlar: screens/widgets → providers → repositories → services. Ekranlar Firebase'e
  doğrudan erişmez; iş kuralı ekranda yazılmaz.
- Koleksiyon, alan ve enum adları docs/04 ile; yetki kodları docs/06 ile; ekranlar ve
  rotalar docs/05 ile birebir aynıdır. Dokümanda olmayan koleksiyon, alan, yetki, paket,
  ekran ya da rota ekleme; gerekiyorsa kod yazmadan önce bildir.
- İki doküman ya da doküman ile kod çelişiyorsa tahmin yürütme; çelişkiyi bildir.
- Veri gösteren her ekran yükleniyor, hata ve boş durumlarını AsyncValueView ile ele alır.
- Yetki: işlem düğmeleri PermissionGate ile, rotalar yetki koduyla korunur; aynı kural
  firestore.rules içinde de uygulanır. Arayüzde rol karşılaştırması yazma.
- Birden fazla kayıt yazan işlem tek WriteBatch ile yapılır.
- Her kod dosyasının ilk satırına üretildiği promptu yaz:  // P-x.y – kısa açıklama
  Bir dosya birden fazla prompttan besleniyorsa hepsini yaz; dosya içindeki bölümleri
  ilgili prompt numarasıyla işaretle.
- İş kuralı uygulayan satıra kural numarasını yaz:  // BR-MBR-05
- Otomatik doğrulanabilen her kabul kriteri için test yaz; test adının başına kriter
  kodunu koy:  test('AC-6.1 30 günlük üyelik 30. günün sonunda biter', ...)
- flutter analyze uyarısız, flutter test yeşil olmalı.
- Yalnızca istenen dosyaları üret; mevcut davranışı bozma. Öğrenci istemedikçe commit atma
  ve push yapma.
- İşin sonunda ne yaptığını ve neden öyle yaptığını sade bir dille anlat; geçmeyen testi,
  çalıştıramadığın adımı ve dokümandan saptığın yeri açıkça yaz.
```

## 5. Küme sırası ve izlenebilirlik

Gereksinimden prompta, prompttan koda ve teste bu tablodan gidilir. "Üretilen dosyalar" ve "Testler" sütunları planlanan konumları gösterir; her küme tamamlandığında gerçek dosya adlarıyla güncellenir.

| # | Prompt kümesi | Modül dokümanı | Gereksinimler | Üretilen dosyalar | Testler | Durum | Günlük |
|---|---|---|---|---|---|---|---|
| 01 | [Proje kurulumu](01-project-setup.md) | — (`03`, `05`) | NFR-01–03, NFR-06, NFR-07 | `pubspec.yaml`, `analysis_options.yaml`, `lib/main.dart`, `lib/app.dart`, `lib/firebase_options.dart`, `lib/core/constants/*`, `lib/core/errors/*`, `lib/core/theme/*`, `lib/core/utils/validators.dart`, `formatters.dart`, `date_utils.dart`, `lib/widgets/*` (18 bileşen), `firebase.json`, `.firebaserc`, `firestore.rules` (geçici), `firestore.indexes.json` | `test/unit/core/` (5 dosya, 45 test), `test/widget/common/` (5 dosya, 23 test) | Sürüyor (promptlar tamam; elle kriterler öğrencide: AC-1.2, AC-1.3, AC-1.5, AC-1.15) | G-008, G-009, G-013 – G-017 |
| 02 | [Veri katmanı ve güvenlik kuralları](02-database-implementation.md) | — (`04`, `06`) | NFR-04, NFR-10 | `lib/models/*` (`enums.dart`, 24 model, `map_readers.dart`), `lib/services/firebase_providers.dart`, `lib/repositories/notification_repository.dart`, `audit_log_repository.dart`, `firestore.rules` (24 koleksiyon), `firestore.indexes.json` (31 dizin), `assets/seed/*` (3 dosya) | `test/unit/models/` (7 dosya, 104 test), `test/repositories/` (3 test), `test/unit/seed/` (5 test), `firestore-tests/` (4 dosya, 54 kural testi) | Tamamlandı (kurallar ve dizinler yüklendi; öğrencinin göz atacağı: AC-2.12, AC-2.14) | G-018 – G-029 |
| 03 | [Kimlik doğrulama ve yönlendirme](03-authentication.md) | `modules/auth.md` | FR-AUTH-01–08, FR-USR-07 | `lib/services/auth_service.dart`, `preferences_provider.dart`, `lib/repositories/user_repository.dart`, `role_repository.dart`, `gym_repository.dart`, `lib/providers/auth/*`, `lib/providers/user/user_providers.dart`, `lib/core/router/*`, `lib/screens/auth/*` (S01–S04, kurulum ekranı), `lib/screens/common/settings_screen.dart` (S07), `placeholder_screen.dart`, `role_shell.dart`, `role_menu_screen.dart`, `role_navigation.dart`, dört rol kabuğu | `test/unit/auth/` (7 dosya), `test/widget/auth/` (2 dosya), `test/repositories/auth_repositories_test.dart` | Sürüyor (Ö1 promptları tamam; elle kriterler öğrencide; P-3.7 Ö2, bekliyor) | G-030 – G-035 |
| 04 | [Kullanıcı ve rol yönetimi](04-user-role-management.md) | `modules/user-role-management.md` | FR-USR-01–09 | `lib/repositories/user_repository.dart` (ek), `role_repository.dart` (ek), `trainer_profile_repository.dart`, `lib/core/utils/user_rules.dart`, `lib/providers/user/*`, `lib/providers/gym/gym_lookup_provider.dart`, `lib/screens/common/profile_screen.dart` (S05), `lib/screens/admin/users_screen.dart` (S41), `roles_screen.dart` (S42), `lib/screens/gym/trainers_screen.dart` (S36), `lib/widgets/app_feedback.dart` | `test/unit/user/` (2 dosya), `test/widget/user/` (3 dosya), `test/repositories/user_admin_repository_test.dart`, `trainer_profile_repository_test.dart` | Sürüyor (Ö1 promptları tamam; elle kriterler öğrencide; P-4.5 Ö2, bekliyor) | G-036 – G-039 |
| 05 | [Salon yönetimi](05-gym-management.md) | `modules/gym-management.md` | FR-GYM-01–14 | `lib/repositories/gym_application_repository.dart`, `gym_repository.dart` (ek), `user_repository.dart` (ek), `lib/core/utils/gym_rules.dart`, `lib/providers/gym/*`, `lib/screens/member/gym_list_screen.dart` (S11), `gym_detail_screen.dart` (S12), `gym_application_screen.dart` (S13), `lib/screens/gym/gym_settings_screen.dart` (S30), `lib/screens/admin/gym_applications_screen.dart` (S39), `gyms_screen.dart` (S40), `lib/app.dart` (tema bağlantısı) | `test/unit/gym/` (5 dosya), `test/widget/gym/` (4 dosya) | Sürüyor (Ö1 promptları tamam; elle kriterler öğrencide; P-5.6 Ö2, bekliyor) | G-040 – G-044 |
| 06 | [Üyelik ve ödeme](06-membership.md) | `modules/membership.md` | FR-MBR-01–13 | `lib/core/utils/membership_utils.dart`, `lib/repositories/membership_package_repository.dart`, `membership_repository.dart`, `payment_repository.dart`, `user_repository.dart` (ek), `lib/providers/membership/*`, `lib/screens/gym/packages_screen.dart` (S31), `members_screen.dart` (S32), `member_detail_screen.dart` ve `member_payments_section.dart` (S33), `membership_form_screen.dart` (S34), `lib/screens/member/membership_screen.dart` (S14), `gym_detail_screen.dart` (S12, paket bölümü) | `test/unit/membership/` (7 test dosyası), `test/widget/membership/` (6 test dosyası) | Sürüyor (promptlar tamam; kurallar ve dizinler yüklendi; elle kriterler öğrencide: AC-6.10, AC-6.12, AC-6.13, AC-6.17) | G-045 – G-053 |
| 07 | [Giriş-çıkış](07-check-in.md) | `modules/check-in.md` | FR-VIS-01–10 | `lib/core/utils/visit_utils.dart`, `lib/repositories/gym_visit_repository.dart`, `user_repository.dart` ve `membership_repository.dart` (ek), `lib/providers/visit/*`, `lib/screens/member/qr_screen.dart` (S15), `lib/screens/gym/check_in_screen.dart` (S35), `qr_scanner_view.dart`, `visit_tile.dart`, `member_detail_screen.dart` (S33, son girişler) | `test/unit/visit/` (3 dosya), `test/widget/visit/` (3 dosya), `firestore-tests/tests/05-app-flows.test.js` | Sürüyor (Ö1 promptları tamam; elle kriterler öğrencide: AC-7.8, AC-7.10 – AC-7.12; P-7.5 Ö2, bekliyor) | G-054 – G-057 |
| 08 | [Antrenör ve randevu](08-trainer-appointment.md) | `modules/trainer-appointment.md` | FR-APT-01–16 | `lib/core/utils/slot_utils.dart`, `lib/repositories/appointment_repository.dart`, `trainer_availability_repository.dart`, `trainer_client_repository.dart`, `trainer_profile_repository.dart` (ek), `lib/providers/appointment/*`, `lib/screens/member/trainers_screen.dart` (S16), `trainer_detail_screen.dart` (S17), `appointments_screen.dart` (S18), `lib/screens/trainer/availability_screen.dart` (S23), `appointments_screen.dart` (S24), `clients_screen.dart` (S25), `client_detail_screen.dart` (S26), `lib/screens/common/appointment_tile.dart`, `trainer_profile_section.dart` (S05 eki), `lib/screens/gym/trainers_screen.dart` (S36 eki) | `test/unit/appointment/` (7 test dosyası), `test/widget/appointment/` (6 test dosyası), `firestore-tests/tests/05-app-flows.test.js` | Sürüyor (Ö1 promptları tamam; dizin yüklendi; elle kriterler öğrencide: AC-8.9, AC-8.12 – AC-8.15; P-8.8 Ö2, bekliyor) | G-058 – G-066 |
| 09 | [Antrenman](09-workout.md) | `modules/workout.md` | FR-WRK-01–09 | `lib/core/utils/workout_utils.dart`, `lib/repositories/exercise_repository.dart`, `workout_program_repository.dart`, `lib/providers/workout/*`, `lib/screens/common/catalog_screen.dart` ve `catalog_exercises_tab.dart` (S09), `lib/screens/trainer/program_editor_screen.dart` (S27), `client_programs_tab.dart` (S26, Program sekmesi), `lib/screens/member/program_screen.dart` (S19) | `test/unit/workout/` (3 dosya), `test/widget/workout/` (3 dosya), `firestore-tests/tests/05-app-flows.test.js` | Sürüyor (Ö1 promptları tamam; elle kriterler öğrencide: AC-9.6, AC-9.7, AC-9.9, AC-9.11; P-9.5 Ö2, bekliyor) | G-067 – G-070 |
| 10 | [Takviye](10-supplement.md) | `modules/supplement.md` | FR-SUP-01–06 | `lib/core/utils/supplement_utils.dart`, `lib/repositories/supplement_repository.dart`, `supplement_plan_repository.dart`, `lib/providers/supplement/*`, `lib/screens/common/catalog_list.dart` ve `catalog_supplements_tab.dart` (S09), `lib/screens/trainer/supplement_plan_editor_screen.dart` (S28), `client_supplement_plans_tab.dart` (S26, Takviye sekmesi), `lib/screens/member/supplement_plan_screen.dart` (S20) | `test/unit/supplement/` (2 dosya), `test/widget/supplement/` (3 dosya), `firestore-tests/tests/05-app-flows.test.js` | Sürüyor (Ö1 promptları tamam; elle kriterler öğrencide: AC-10.6 – AC-10.8, AC-10.10; P-10.5 Ö2, bekliyor) | G-071 – G-074 |
| 11 | [Vücut ölçümü](11-measurement.md) | `modules/measurement.md` | FR-MSR-01–07 | `lib/core/utils/measurement_utils.dart`, `lib/repositories/body_measurement_repository.dart`, `lib/providers/measurement/measurement_providers.dart`, `lib/widgets/measurement_view.dart`, `lib/widgets/measurement_form_sheet.dart`, `lib/screens/member/measurements_screen.dart` (S21), `lib/screens/trainer/client_detail_screen.dart` (S26, Ölçümler sekmesi) | `test/unit/measurement/` (1 dosya), `test/widget/measurement/` (3 dosya), `firestore-tests/tests/05-app-flows.test.js` | Sürüyor (Ö1 promptları tamam; elle kriterler öğrencide: AC-11.6, AC-11.7, AC-11.9, AC-11.10; P-11.4 Ö2, bekliyor) | G-075 – G-077 |
| 12 | [Bildirim ve duyuru](12-notification.md) | `modules/notification.md` | FR-NTF-01–07 | `lib/core/constants/notification_texts.dart`, `lib/core/utils/announcement_utils.dart`, `lib/repositories/notification_repository.dart`, `announcement_repository.dart`, `lib/providers/notification/*`, `lib/widgets/notification_bell.dart`, `lib/screens/common/notifications_screen.dart` (S06), `announcements_screen.dart` (S08) | `test/unit/notification/` (4 dosya), `test/widget/notification/` (2 dosya), `firestore-tests/tests/05-app-flows.test.js` | Sürüyor (Ö1 promptları tamam; elle kriterler öğrencide: AC-12.5 – AC-12.10; P-12.5 Ö2, bekliyor) | G-078 – G-081 |
| 13 | [Ana sayfa ve raporlama](13-dashboard-reporting.md) | `modules/dashboard-reporting.md` | FR-DSH-01–07 | `lib/providers/dashboard/*` (rapor hesapları, ana sayfa ve rapor provider'ları), `lib/core/utils/report_limits.dart`, `lib/repositories/trainer_review_repository.dart`, sekiz repository'de sayım ve aralık yöntemleri, `lib/widgets/dashboard_card.dart`, `lib/widgets/report_charts.dart`, `lib/screens/member/member_home_screen.dart` (S10), `lib/screens/trainer/trainer_home_screen.dart` (S22), `lib/screens/gym/gym_home_screen.dart` (S29), `lib/screens/admin/admin_home_screen.dart` (S38), `lib/screens/gym/reports_screen.dart` (S37) | `test/unit/dashboard/` (4 dosya), `test/widget/dashboard/` (5 dosya), `firestore-tests/tests/05-app-flows.test.js` | Sürüyor (promptların tamamı uygulandı; elle kriterler öğrencide: AC-13.8 – AC-13.16; yeni dizin henüz yüklenmedi) | G-082 – G-087 |
| 14 | [Test ve teslim](14-testing.md) | Tümü | Tümü | `docs/test-report.md`, `docs/traceability.md`, `README.md`, `firestore-tests/tests/06-isolation.test.js`; düzeltmeler: `lib/repositories/trainer_review_repository.dart` ve iş kuralı işaretleri (G-088); yayın APK'sı (depoya girmez) | Tüm testler: `test/` (106 dosya), `firestore-tests/tests/` (6 dosya) | Sürüyor (promptların tamamı uygulandı; öğrencide: elle testler, P-14.2'deki fark, FR-APT-04 kararı, yeni dizinin yüklenmesi) | G-088 – G-092 |

Durum değerleri: Bekliyor, Sürüyor, Tamamlandı, Düzeltme gerekiyor.

## 6. Kimlikler ve aralarındaki bağ

Dokümanlarda kullanılan kısa kodlar ve birbirine nasıl bağlandıkları:

| Kod | Anlamı | Nerede tanımlı | Kodda nerede görünür |
|---|---|---|---|
| `FR-MBR-03` | Fonksiyonel gereksinim: uygulama ne yapmalı | `docs/02` | — |
| `BR-MBR-05` | İş kuralı: nasıl davranmalı | `docs/modules/` | Kuralı uygulayan satırda açıklama |
| `TC-MBR-09` | Modülün test senaryosu | `docs/modules/` | — |
| `S34` | Ekran numarası | `docs/05`, Bölüm 8 | — |
| `P-6.4` | Prompt: asistana verilen komut | Bu klasör | Her kod dosyasının ilk satırı; commit mesajı |
| `AC-6.9` | Kabul kriteri: promptun sonucu nasıl doğrulanır | Bu klasör | Test adının başı |
| `RT-09` | Security Rules test senaryosu | `docs/06`, Bölüm 9 | Kural testinin adı |
| `G-012` | Prompt günlüğü kaydı | `prompt-log.md` | — |

Zincir: bir gereksinim (`FR`) modül dokümanında iş kurallarına (`BR`) ve test senaryolarına (`TC`) açılır; prompt (`P`) bunları koda çevirir; kabul kriteri (`AC`) hangi `BR` ve `TC`'yi karşıladığını parantez içinde yazar; test adı `AC` kodunu taşır.

## 7. Kalite kapısı

Bir prompt ancak aşağıdakilerin hepsi sağlandığında tamamlanmış sayılır:

1. `flutter analyze` → 0 sorun.
2. `flutter test` → tüm testler yeşil; promptun otomatik doğrulanan her kabul kriterinin testi var.
3. Security Rules değiştiyse `firestore-tests` içindeki testler geçiyor.
4. Uygulama emülatörde açılıyor; öğrenci "elle" işaretli kabul kriterlerini denedi.
5. Üretilen her dosyanın ilk satırında prompt numarası var.
6. Kod ile doküman arasında fark kalmadı; fark çıktıysa doküman güncellendi.
7. `prompt-log.md` kaydı eklendi; Bölüm 5'teki tablo güncel.

## 8. Asistanın rapor biçimi

Asistan her promptun sonunda şu başlıklarla rapor verir:

1. **Ne yaptım:** oluşturulan ve değiştirilen dosyalar.
2. **Neden böyle:** verilen kararların sade açıklaması; yeni geçen kavramların kısa tanımı.
3. **Kabul kriterleri:** her kriter için karşılandı ya da karşılanmadı; karşılanmadıysa neden.
4. **Doğrulama:** çalıştırılan komutlar ve sonuçları; çalıştırılamayan adım varsa açıkça.
5. **Dokümandan sapmalar:** dokümandan farklı yapılan her şey ve gerekçesi.
6. **Sıra sende:** öğrencinin elle deneyeceği senaryolar ve Firebase konsolunda yapacağı işlemler.
7. **Sunumda sorulursa:** bu adımla ilgili sorulabilecek bir iki soru ve kısa yanıtı.

## 9. Günlük kaydı şablonu

```markdown
### G-nnn — <kısa başlık>

| | |
|---|---|
| **Tarih** | YYYY-AA-GG |
| **Aşama** | Kod üretimi |
| **Prompt** | P-x.y (`docs/prompts/<dosya>`) |
| **Verilen komut** | Asistana yazılan metin |
| **Çıktı** | Oluşturulan ve değiştirilen dosyalar |
| **Doğrulama** | `flutter analyze`: … / `flutter test`: … / kural testleri: … / elle: … |
| **Sonuç** | Kabul edildi / Düzeltme istendi (ne istendiği) |
| **Doküman değişikliği** | Güncellenen dokümanlar ve nedeni; yoksa "Yok" |
```

Aynı prompt için düzeltme istenirse yeni bir kayıt açılır ve önceki kayda atıf yapılır.

## 10. Yeni özellik eklemek

Projeye sonradan bir özellik eklenecekse sıra şudur: `docs/02` (gereksinim), gerekiyorsa `docs/04`, `05`, `06`; ilgili modül dokümanı; sonra bu klasörde Bölüm 2'deki şablonla yeni bir prompt kümesi ya da mevcut kümeye yeni bir prompt. Kod en son yazılır.
