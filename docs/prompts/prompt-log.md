# Prompt Günlüğü

Bu dosya, proje boyunca yapay zekâya hangi aşamada hangi komutun verildiğini ve sonucunda ne üretildiğini kayıt altında tutar.

- **Kullanılan araç:** Claude Code (model: Claude Fable 5.2)
- **Analiz ve dokümantasyon aşaması:** Komutlar sohbet içinde verilir; buraya özetlenerek yazılır.
- **Kod üretim aşaması:** Komut, `docs/prompts/` altındaki ilgili dokümanın kendisidir; buraya dokümanın adı yazılır.

Her kayıtta şunlar bulunur: verilen komut, komuta girdi olan dokümanlar, üretilen çıktı, inceleme sonucu ve yapılan düzeltmeler.

## Kayıtlar

### G-001 — Ödev duyurusunun analizi

| | |
|---|---|
| **Tarih** | 2026-12-09 |
| **Aşama** | Analiz |
| **Komut (özet)** | Dersin proje duyurusu verildi; incelenmesi ve projenin nasıl yapılacağının değerlendirilmesi istendi. |
| **Girdi** | Proje duyurusu |
| **Çıktı** | Zorunlu kriterlerin özeti; teknoloji (Flutter + Firebase) ve süreç önerisi |
| **Sonuç** | Öneri kabul edildi. |

### G-002 — Proje tanımı ve kapsam taslağı

| | |
|---|---|
| **Tarih** | 2026-12-09 |
| **Aşama** | Analiz |
| **Komut (özet)** | Proje adı, açıklaması ve GitHub deposu verildi. |
| **Girdi** | Proje adı ve açıklaması |
| **Çıktı** | Depo yerel klasöre klonlandı. 4 rol, 20 koleksiyon ve 28 ekranlık kapsam taslağı önerildi. |
| **Sonuç** | Kapsam taslağına itiraz gelmedi; roller için karar yapay zekânın önerisine bırakıldı (bkz. G-003). |

### G-003 — Rollerin belirlenmesi ve genel bakış dokümanı

| | |
|---|---|
| **Tarih** | 2026-12-09 |
| **Aşama** | Analiz |
| **Komut (özet)** | Rollerin yapay zekânın önerisine göre belirlenmesi istendi; PDD'nin ne olduğu ve nasıl ilerleneceği soruldu. |
| **Girdi** | G-002'deki kapsam taslağı |
| **Çıktı** | `docs/01-project-overview.md` (taslak), `docs/prompts/prompt-log.md` |
| **Sonuç** | Öğrenci incelemesi bekleniyor. Yapay zekânın önerisiyle alınan kararlar: 4 rol (admin, resepsiyon, antrenör, üye); gerçek ödeme entegrasyonu yok; tek salon; hedef platform Android; Cloud Functions kullanılmıyor. |

### G-004 — Kapsam değişikliği: çok salonlu yapı

| | |
|---|---|
| **Tarih** | 2026-12-09 |
| **Aşama** | Analiz |
| **Komut (özet)** | Sistemin salonlar tarafından özelleştirilebilir olması; rollere "salon" eklenmesi; salonların yeni kullanıcılara üyelik verebilmesi; giriş-çıkış takibi, üyelik kontrolü ve kalan üyelik süresi özelliklerinin eklenmesi istendi. Dokümanlar yazılmadan önce kapsamın kesinleştirilmesi istendi. |
| **Girdi** | `docs/01-project-overview.md` (sürüm 0.1) |
| **Çıktı** | Çok salonlu yapıya göre revize edilmiş kapsam önerisi (sohbet içinde) |
| **Sonuç** | Onaylandı (bkz. G-005). Sürüm 0.1'deki "tek salon" varsayımı geçersiz oldu. |

### G-005 — Kapsam onayı ve PDD dokümanlarının üretilmesi

| | |
|---|---|
| **Tarih** | 2026-12-09 |
| **Aşama** | Dokümantasyon |
| **Komut (özet)** | Revize kapsam onaylandı. Resepsiyon rolüne gerek kalmadığı belirtildi; her rolün işlerinin boş kalmayacak biçimde tanımlanması ve gereken dokümanların hazırlanması istendi. Ayrıca iki çalışma kuralı verildi: commit ve push işlemlerini yalnızca öğrenci yapar ve commit'lere araç imzası eklenmez; proje tek seferde değil, 2-3 haftaya yayılarak adım adım geliştirilir. |
| **Girdi** | G-004'teki kapsam önerisi; ödev duyurusu |
| **Çıktı** | `docs/01` (sürüm 0.2) ve `02`–`06`; `docs/modules/` altında 11 modül dokümanı; `docs/prompts/` altında kılavuz (`README.md`) ve 14 prompt dokümanı (`00`–`13`); `CLAUDE.md`; `README.md` |
| **Doğrulama** | Dokümanlar arası tutarlılık bir betikle denetlendi: 106 fonksiyonel gereksinim, 10 fonksiyonel olmayan gereksinim, 43 ekran, 37 yetki kodu, 24 koleksiyon, 132 iş kuralı, 155 test senaryosu, 25 kural testi. Tanımsız kimliğe ya da olmayan dosyaya atıf bulunmadı. Denetimde S25 ekranının hiçbir gereksinime bağlı olmadığı görüldü ve FR-APT-16 eklendi. |
| **Sonuç** | Öğrenci incelemesi bekleniyor. Henüz kod üretilmedi. |
| **Yapay zekânın önerisiyle alınan kararlar** | Mimari kararlar K-01 – K-10 (`03`, Bölüm 13); yetkilerin `roles` koleksiyonunda tutulup hem uygulama hem Security Rules tarafından okunması; QR kodla giriş-çıkış; kullanıcının tek salona bağlı olması; görsel yüklemenin kapsam dışı bırakılması (Cloud Storage ücretli plan gerektiriyor); gereksinimlerin P1 ve P2 olarak önceliklendirilmesi. |

### G-006 — Prompt dokümanlarının dersin örnek projesine göre yeniden düzenlenmesi

| | |
|---|---|
| **Tarih** | 2026-12-20 |
| **Aşama** | Dokümantasyon |
| **Komut (özet)** | Dersin öğretim elemanının paylaştığı örnek PDD projesi (öğrenci otomasyonu) verildi. İncelenmesi, kendi dokümanlarımızın buna göre eksiksiz hâle getirilmesi ve yapılan her şeyin anlatılması istendi. |
| **Girdi** | Örnek projenin `prompts/` klasörü, `README.md` dosyası ve kod ile testlerindeki prompt ve kabul kriteri izleri; mevcut `docs/` |
| **Örnekten alınan biçim** | Her prompt dosyasında Amaç, Bağlam, Promptlar (`P-x.y`, kopyala-yapıştır hazır metinler), Kabul Kriterleri (`AC-x.y`), Kapsam Dışı, Çıktılar. Tüm promptlara eklenen genel kurallar. Prompt ↔ dosya ↔ test izlenebilirlik tablosu. Kod dosyalarının ilk satırında prompt numarası; test adlarının başında kabul kriteri kodu. |
| **Çıktı** | `docs/prompts/README.md` (sürüm 0.2) baştan yazıldı. 14 prompt kümesi örnekteki biçimle baştan yazıldı: 85 prompt (9'u ikinci öncelik), 192 kabul kriteri. Prompt dosyaları `00`–`13` yerine `01`–`14` olarak numaralandı. `CLAUDE.md` ve `README.md` baştan yazıldı. `docs/01` (0.3), `docs/03` (0.2), `docs/05` ve `modules/auth.md` güncellendi. |
| **Değişen adlandırmalar** | Günlük kayıt numaraları `P-nnn` yerine `G-nnn` oldu, çünkü `P-x.y` artık prompt numarasıdır. Öncelik etiketleri P1 ve P2 yerine Ö1 ve Ö2 oldu (G-005 kaydındaki "P1 ve P2" ifadesi o günkü adlandırmadır). |
| **Doğrulama** | Betikle denetlendi: her kümede altı başlık var; prompt ve kabul kriteri numaraları sıralı; her promptun bir metin bloğu var; her kabul kriterinde doğrulama türü yazıyor (84 birim testi, 21 widget testi, 13 kural testi, 76 elle, 2 komut); 132 iş kuralının tamamı en az bir promptta geçiyor; tanımsız gereksinim, ekran, kural, yetki ya da dosyaya atıf yok. |
| **Sonuç** | Öğrenci incelemesi bekleniyor. Henüz kod üretilmedi. Geliştirme ortamı (Flutter, Android Studio, Firebase CLI) henüz kurulu değil. |

### G-007 — Geliştirme ortamının kurulması

| | |
|---|---|
| **Tarih** | 2026-12-20 |
| **Aşama** | Ortam kurulumu |
| **Komut (özet)** | Geliştirmeye başlanabilmesi için gerekli kurulumların yapay zekâ tarafından yapılması istendi. |
| **Yapılanlar** | Flutter 3.50.3 indirildi (sağlama toplamı resmî değerle doğrulandı) ve kuruldu. Android SDK komut satırı araçları, platform 36, build-tools 36.0.0, emülatör, Android 16 sistem imajı ve NDK 28.2 kuruldu; SDK lisansları kabul edildi. `YeniFit_Pixel_8` sanal cihazı oluşturuldu. Firebase CLI 15.40.0 ve FlutterFire CLI 1.5.0 kuruldu. Kullanıcı ortam değişkenleri (`ANDROID_HOME`, `PATH`) ayarlandı. Flutter ve Dart kullanım verisi gönderimi kapatıldı. |
| **Doğrulama** | `flutter doctor`: Flutter, Android araç zinciri ve lisanslar sorunsuz. Geçici bir deneme uygulaması derlendi, sanal cihaza kuruldu ve açıldığı ekran görüntüsüyle doğrulandı; sonra deneme uygulaması ve indirme dosyaları silindi. İlk derleme NDK eksikliğinden başarısız oldu; NDK elle kurulduktan sonra başarılı oldu. |
| **Kalan** | `firebase login`, Firebase projesinin oluşturulması, Authentication ve Firestore'un açılması (öğrencinin Google hesabı gerekir). |
| **Doküman değişikliği** | `docs/03` Bölüm 10'a kurulan sürümler eklendi; `docs/prompts/01-project-setup.md` ön koşulları güncellendi. Depoya kod eklenmedi. |

### G-008 — Flutter projesinin oluşturulması (P-1.1)

| | |
|---|---|
| **Tarih** | 2026-12-24 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-1.1 (`docs/prompts/01-project-setup.md`) |
| **Verilen komut** | Öğrenci, dokümanların ödev duyurusundaki tüm istekleri karşılayıp karşılamadığını sordu ve buna göre başlanmasını istedi. Duyuru dokümanlarla madde madde karşılaştırıldı, tutarlılık betiği yeniden çalıştırıldı (sorun bulunmadı) ve sıradaki ilk prompt olan P-1.1 uygulandı. |
| **Çıktı** | `flutter create` ile depo kökünde yalnızca Android platformlu "yenifit" projesi. Oluşturulan ya da düzenlenen dosyalar: `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.gitignore`, `.metadata`, `lib/main.dart` (geçici giriş), `android/**` (uygulama kimliği `com.yenifit.app`, uygulama adı "YeniFit"). `docs/03` Bölüm 3'teki 26 `lib/` ve 3 `test/` klasörü `.gitkeep` dosyalarıyla açıldı. Şablonun sayaç örneği ve sayaç testi (`test/widget_test.dart`) kaldırıldı. `README.md`, `CLAUDE.md` ve `docs/` altındaki mevcut içerik `flutter create` tarafından değiştirilmedi (dosya özetleri karşılaştırıldı). |
| **Doğrulama** | `flutter analyze`: 0 sorun. `dart format`: değişiklik gerekmedi. `flutter test`: çalıştırıldı, test dosyası olmadığı için "test bulunamadı" sonucuyla bitti (bu promptun otomatik doğrulanan kabul kriteri yok; ilk testler P-1.4'te yazılır). `flutter build apk --debug`: başarılı (ilk derleme 670 sn). Üretilen APK'nın kimliği `com.yenifit.app`, adı "YeniFit", hedef SDK 36 olarak okundu. APK sanal cihaza kuruldu ve açıldığı ekran görüntüsüyle görüldü. Paket listesi `docs/03` Bölüm 9 ile betikle karşılaştırıldı: liste dışı ya da eksik paket yok. Elle işaretli kriterler (AC-1.3, AC-1.5) öğrencinin kontrolüne bırakıldı. |
| **Sonuç** | Öğrenci incelemesi bekleniyor. |
| **Doküman değişikliği** | `docs/03` (sürüm 0.3): kurulu Flutter sürümünde Material bileşenlerinin `material_ui` paketine taşındığı görüldü; paket Bölüm 9'a, içe aktarım kuralı Bölüm 8'e, karar K-11 olarak Bölüm 13'e eklendi; şablonun eklediği `cupertino_icons` paketinin kaldırıldığı Bölüm 9'a yazıldı; ilk derlemede Gradle'ın kurduğu Android platformları (34, 35) ve CMake 3.22.1 Bölüm 10'a eklendi. `docs/prompts/README.md` (sürüm 0.3): genel kurallara Material içe aktarım satırı eklendi; durum tablosu güncellendi. `docs/prompts/01-project-setup.md`: P-1.1'in `.gitignore` listesine `android/.kotlin/` eklendi (Kotlin derleyicisi derleme sırasında bu klasöre geçici dosya bırakıyor). |

### G-009 — Sabitler ve hata türleri (P-1.2)

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-1.2 (`docs/prompts/01-project-setup.md`) |
| **Verilen komut** | Öğrenci teslim tarihinin 3 Ocak 2027 olarak belirlendiğini bildirdi ve geliştirmeye devam edilmesini istedi. Sıradaki prompt olan P-1.2 uygulandı. |
| **Çıktı** | `lib/core/constants/collections.dart` (24 koleksiyon adı), `permissions.dart` (37 yetki kodu, dört grup, açıklamalar), `app_constants.dart` ("global" sabiti, sayfa boyutu, 81 il), `app_strings.dart` (ortak düğme, hata ve doğrulama metinleri); `lib/core/errors/app_failure.dart` (yedi hata türü), `failure_mapper.dart` (Firebase hatalarının çevrilmesi); `test/unit/core/constants_test.dart`, `test/unit/core/failure_mapper_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 20 testin tamamı geçti (AC-1.4: 5 test, AC-1.11: 15 test). AC-1.4 testleri beklenen adları elle yazılmış bir listeden değil, doğrudan `docs/04` Bölüm 3 ve `docs/06` Bölüm 4.1'deki tablolardan okur; doküman ile kod ayrışırsa test kırılır. İlk çalıştırmada iki sorun çıktı ve düzeltildi: testin dışında `expect` çağrısı ve gereksiz bir içe aktarım. |
| **Sonuç** | Öğrenci incelemesi bekleniyor. |
| **Doküman değişikliği** | `docs/prompts/01-project-setup.md`: AC-1.11, promptun istediği Firestore kodlarını (`permission-denied`, `unavailable`) da kapsayacak biçimde genişletildi; böylece bu çevirilerin testleri bir kabul kriterine bağlandı. |

### G-010 — Firebase projesinin oluşturulması

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Ortam kurulumu |
| **Komut (özet)** | Öğrenci Firebase konsolunu tarayıcıda açtı ve gereken ayarların yapay zekâ tarafından yapılmasını istedi. |
| **Yapılanlar** | Öğrencinin gösterdiği adresteki proje başka bir uygulamaya ait olduğu için ona dokunulmadı; aynı hesapta YeniFit için ayrı bir proje oluşturuldu: "YeniFit", proje kimliği `yenifit-4b11b`, Spark (ücretsiz) plan. Proje oluşturulurken Gemini ve Google Analytics seçenekleri kapatıldı (kullanılmıyor). Authentication'da "E-posta/Şifre" yöntemi etkinleştirildi. Cloud Firestore veritabanı oluşturuldu: Standard sürüm, konum `europe-west3` (Frankfurt), üretim modu (başlangıç kuralı her isteği reddeder); zamanlanmış yedekleme ücretli plan istediği için açılmadı. |
| **Doğrulama** | Konsolda "Email/Password enabled" ve "Your database is ready to go" bildirimleri görüldü. |
| **Komut satırı girişi** | `firebase login` aynı gün öğrenci tarafından yapıldı (izin ve kod adımı öğrencide kaldı). `firebase projects:list` çıktısında `yenifit-4b11b` projesi görüldü. Küme 01'in ön koşullarının tamamı karşılandı. |
| **Doküman değişikliği** | `docs/prompts/01-project-setup.md` ön koşulları işaretlendi; `docs/03` Bölüm 10'a proje kimliği ve Firestore konumu eklendi. |

### G-011 — Çalışma düzeni: teslim tarihi ve commit'ler

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Planlama |
| **Komut (özet)** | Öğrenci teslim tarihinin 3 Ocak 2027 olduğunu bildirdi. Kalan iş bir haftaya sığacak biçimde küme küme planlandı (27 Aralık: küme 01; 28: küme 02; 29: 03–04; 30: 05–06; 31: 07–08; 1 Ocak: 09–11; 2 Ocak: 12–14; 3 Ocak: yedek). Öğrenci commit'lerin yapay zekâ aracı tarafından atılmasını ve küme 01'in kalan promptlarının uygulanmasını istedi. |
| **Karar** | Her prompt bitip doğrulandıktan sonra commit'i yapay zekâ aracı, öğrencinin git kimliğiyle ve araç imzası olmadan atar; her prompt yine ayrı commit'tir. Push'u yalnızca öğrenci yapar. Commit tarihleri gerçek tarihlerdir. İkinci öncelikli (Ö2) promptlar ancak süre kalırsa uygulanır. |
| **Not** | 9–27 Aralık arasında yazılan dokümanlar ile P-1.1 ve P-1.2'nin kodu bu tarihe kadar commit edilmemişti; ilk üç commit (dokümanlar, P-1.1, P-1.2) bu kayıtla birlikte aynı gün atıldı. Her adımın gerçek tarihi bu günlükte yazar. |
| **Doküman değişikliği** | `CLAUDE.md`, `docs/03` Bölüm 12 ve `docs/prompts/README.md` (Bölüm 1, 3, 4): commit kuralı bu karara göre güncellendi. |

### G-012 — Çalışma düzeni: push

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Planlama |
| **Komut (özet)** | Öğrenci, push işleminin de yapay zekâ aracı tarafından kendi adına yapılmasını istedi. |
| **Karar** | G-011'deki "push'u yalnızca öğrenci yapar" kararı değişti: her promptun commit'inden sonra araç `main` dalını GitHub'a gönderir. Gönderim öğrencinin git kimliği ve bilgisayarında kayıtlı GitHub hesabıyla yapılır; araç imzası eklenmez. Zorla push yapılmaz, geçmiş yeniden yazılmaz. |
| **Doküman değişikliği** | `CLAUDE.md`, `docs/03` Bölüm 12 ve `docs/prompts/README.md` Bölüm 4. |

### G-013 — Tema ve biçimlendirme (P-1.3)

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-1.3 (`docs/prompts/01-project-setup.md`) |
| **Verilen komut** | "Kümenin kalanını uygula" (küme 01: P-1.3 – P-1.6 sırayla). |
| **Çıktı** | `lib/core/theme/spacing.dart` (boşluk sabitleri), `theme_colors.dart` (sekiz hazır renk, beş durum anlamının açık ve koyu tema renkleri), `app_theme.dart` (tohum renkten açık ve koyu Material 3 teması); `lib/core/utils/formatters.dart` (para, doluluk, kalan süre), `date_utils.dart` (tarih, saat, göreli zaman); `test/unit/core/formatters_test.dart`, `test/unit/core/app_theme_test.dart`. Dosya eklenen klasörlerdeki `.gitkeep` yer tutucuları kaldırıldı. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 36 testin tamamı geçti (bu promptta eklenen: AC-1.10 için 5, AC-1.14 için 11 test). Hazır renk testi beklenen renkleri `docs/05` Bölüm 2.1'deki tablodan okur. Durum renk çiftlerinin kontrast oranı ayrıca hesaplandı: en düşüğü 5,7 (okunabilirlik eşiği 4,5). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/05` Bölüm 10: göreli zamanın dokümanda yalnızca örnekle geçen kuralı açık yazıldı ("Az önce", dakika, saat, "Dün", tarih). `docs/prompts/01-project-setup.md`: AC-1.10, promptun istediği diğer biçimleri (saat, tarih-saat, kalan süre, doluluk, göreli zaman) de kapsayacak biçimde genişletildi. |

### G-014 — Doğrulayıcılar (P-1.4)

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-1.4 (`docs/prompts/01-project-setup.md`) |
| **Verilen komut** | "Kümenin kalanını uygula" (küme 01, sıradaki prompt). |
| **Çıktı** | `lib/core/utils/validators.dart` (`requiredField`, `email`, `password`, `confirmPassword`, `fullName`, `phone`, `numberRange`, `maxLength`, `minLength`, `parseDecimal`); `test/unit/core/validators_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 45 testin tamamı geçti (bu promptta eklenen 9 test: AC-1.6, AC-1.7, AC-1.8, AC-1.9 ve AC-1.16). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/01-project-setup.md`: AC-1.16 eklendi. Prompt dokuz doğrulayıcı istiyordu, kabul kriterleri ise yalnızca dördünü kapsıyordu; kalanların testleri bir kritere bağlansın diye eklendi. Kümenin kabul kriteri sayısı 15'ten 16'ya çıktı. |

### G-015 — Ortak bileşenler (P-1.5)

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-1.5 (`docs/prompts/01-project-setup.md`) |
| **Verilen komut** | "Kümenin kalanını uygula" (küme 01, sıradaki prompt). |
| **Çıktı** | `lib/widgets/` altında 18 bileşen, her biri kendi dosyasında: `AsyncValueView`, `LoadingView`, `ErrorState`, `EmptyState`, `PermissionGate`, `AppTextField`, `AppDropdown`, `AppDateField`, `PrimaryButton`, `SecondaryButton`, `StatusChip`, `StatCard`, `SectionHeader`, `InfoBanner`, `UserAvatar`, `SearchField`, `FilterChipsBar`, `ConfirmDialog`. Testler: `test/widget/test_app.dart` (ortak sarmalayıcı), `test/widget/common/` altında beş test dosyası. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 68 testin tamamı geçti (bu promptta eklenen 23 widget testi: AC-1.12 için 6, AC-1.13 için 3, AC-1.17 için 14). |
| **Tasarım notları** | `PermissionGate` şimdilik boş küme döndüren `temporaryPermissionsProvider`'ı okur; gerçek `permissionsProvider` P-3.2'de bağlanacak. `AsyncValueView`, veri varken yenileme sürüyorsa eski veriyi ekranda tutar; hata mesajını `mapFailure` ile üretir. `ConfirmDialog` neden alanı da gösterebilir (`showWithReason`); `docs/05` Bölüm 9'daki "neden gerektiren işlem" kuralı için. Elle denenecekler (bileşenlerin gerçek ekrandaki görünümü, 360 dp genişlik ve büyük yazı ölçeği) bileşenler ekranlarda kullanıldığında denenecek. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/01-project-setup.md`: AC-1.17 eklendi. Prompt `EmptyState`, `ErrorState` ve `StatusChip` testlerini istiyordu ama bunları karşılayan bir kabul kriteri yoktu. Kümenin kabul kriteri sayısı 17 oldu. |

### G-016 — Firebase bağlantısı ve uygulama girişi (P-1.6)

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-1.6 (`docs/prompts/01-project-setup.md`) |
| **Verilen komut** | "Kümenin kalanını uygula" (küme 01, son prompt). Prompt Firebase proje kimliğinin öğrenciye sorulmasını ister; kimlik aynı gün G-010'da belirlendiği için (`yenifit-4b11b`) yeniden sorulmadı. |
| **Çıktı** | `flutterfire configure` çalıştırıldı: Firebase projesine `com.yenifit.app` kimlikli Android uygulaması kaydedildi; `lib/firebase_options.dart` ve `android/app/google-services.json` üretildi, Gradle dosyalarına `google-services` eklentisi eklendi. Elle yazılanlar: `lib/main.dart` (Firebase başlatma, tr_TR tarih verisi, `ProviderScope`), `lib/app.dart` (`MaterialApp.router`, açık ve koyu tema, Türkçe yerelleştirme, geçici açılış ekranı), `firebase.json`, `.firebaserc`, `firestore.rules` (geçici, her isteği reddeder), `firestore.indexes.json` (boş), `AndroidManifest.xml` (internet ve kamera izinleri), `README.md` (kurulum ve çalıştırma). |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 68 testin tamamı geçti. `flutter build apk --debug`: başarılı (220 sn). APK sanal cihaza kuruldu; uygulama açıldı, cihaz günlüğünde "FirebaseApp initialization successful" satırı ve ekranda logo, "YeniFit" yazısı ve ilerleme göstergesi görüldü. Depo gizli değer için tarandı: servis hesabı anahtarı ya da şifre yok. |
| **Dokümandan sapmalar** | En düşük SDK sürümü değiştirilmedi: eklentilerin istediği en yüksek değer 24, Flutter'ın varsayılanı da 24. Geçici kurallar Firebase'e yüklenmedi: veritabanı zaten üretim modunda oluşturulduğu için aynı kural yürürlükte; ilk yükleme asıl kurallarla küme 02'de yapılacak. |
| **Sonuç** | Küme 01'in altı promptu tamamlandı. Öğrencinin elle denemesi beklenen kriterler: AC-1.2 (uygulamanın açılması), AC-1.3 (klasör yapısı), AC-1.5 (paket listesi), AC-1.15 (gizli değer yok). |
| **Doküman değişikliği** | `README.md`: kurulum ve çalıştırma bölümü yazıldı. `docs/prompts/README.md` Bölüm 5: küme 01 satırı gerçek dosya adlarıyla güncellendi. |

### G-017 — Düzeltme: tema renginin tohum renge yakın tutulması (P-1.3)

| | |
|---|---|
| **Tarih** | 2026-12-27 |
| **Aşama** | Düzeltme |
| **Prompt** | P-1.3 (`docs/prompts/01-project-setup.md`); önceki kayıt G-013 |
| **Neden** | P-1.6'nın doğrulamasında açılış ekranına bakıldığında varsayılan turuncu tema renginin soluk kahverengi göründüğü fark edildi. `ColorScheme.fromSeed` varsayılan çeşidiyle renkleri soluklaştırıyor; bu yüzden salonların seçeceği sekiz hazır renk birbirine benzeyecekti. Prompt metni değişmedi; eksiklik üretilen koddaydı. |
| **Çıktı** | `lib/core/theme/app_theme.dart`: renk şeması `DynamicSchemeVariant.fidelity` çeşidiyle üretiliyor; ana renk tohum renge yakın kalıyor. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 68 testin tamamı geçti. Uygulama yeniden derlenip sanal cihazda açıldı; simge ve ilerleme göstergesi artık belirgin turuncu-kırmızı. |
| **Sonuç** | Kabul edildi; ayrı commit atıldı. |
| **Doküman değişikliği** | Yok (`docs/05` Bölüm 2 yalnızca şemanın tohum renkten üretilmesini ister; bu sağlanmaya devam ediyor). |

### G-018 — Enum'lar (P-2.1)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.1 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (11 prompt sırayla; her biri ayrı doğrulama, günlük kaydı ve commit). |
| **Çıktı** | `lib/models/enums.dart`: `docs/04` Bölüm 5'teki 24 enum, toplam 115 değer; her değerde `value` (Firestore metni) ve `label` (Türkçe ad); her enum'da `fromValue`. `test/unit/models/enums_test.dart`. |
| **Yöntem notu** | Değerler elle yazılmadı: dosya, `docs/04` Bölüm 5'teki tabloyu okuyan tek seferlik bir yardımcı betikle üretildi (betik depoda değildir). Betik, tablodaki değerler ile etiket listesi birebir uyuşmazsa durur; böylece yazım hatası olasılığı kalmaz. Üretilen dosya sıradan Dart kodudur, projede kod üretimi adımı yoktur (K-03). |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: enum testlerinin 26'sı geçti (AC-2.4). Testler beklenen değerleri doğrudan `docs/04` tablosundan okur. |
| **Tasarım notları** | Tanınmayan değerde seçilen varsayılanlar temkinlidir: üyelik "Süresi doldu", salon "Askıda", randevu "İptal edildi", program "Taslak", öğrenci ilişkisi "Sonlandı" sayılır; yani bozuk bir kayıt kimseye fazladan hak vermez. AC-2.4'ün testi, enum'larla aynı promptta yazıldı (prompt metni testleri P-2.5'e bırakıyordu). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-019 — Kullanıcı, rol ve salon modelleri (P-2.2)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.2 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `lib/models/app_user.dart` (`AppUser`), `role.dart` (`Role`), `audit_log.dart` (`AuditLog`), `gym.dart` (`Gym`, `GymSettings`, `GymModules`, `DayHours`), `gym_application.dart` (`GymApplication`), `map_readers.dart` (veriyi güvenle okuyan yardımcılar); `test/unit/models/gym_settings_test.dart`. Ayrıca `lib/core/utils/formatters.dart` içine `Formatters.initials` eklendi ve `lib/widgets/user_avatar.dart` onu kullanacak biçimde sadeleştirildi (baş harf hesabı tek yerde dursun diye; küme 01 dosyalarına dokunulmasının nedeni budur). |
| **Yöntem notu** | Modellerin alan adları, türleri ve zorunluluk bilgisi `docs/04` Bölüm 4'teki tablolardan okunarak tek seferlik bir yardımcı betikle üretildi (G-018 ile aynı yöntem); iç sınıflar (`GymSettings`, `GymModules`, `DayHours`) elle yazıldı. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 97 testin tamamı geçti (bu promptta eklenen: AC-2.5 için 3 test). Modellerin dönüşüm testleri prompt metnine uygun olarak P-2.5'te yazılacak. |
| **Tasarım notları** | `toMap()` çıktısında `id`, `createdAt` ve `updatedAt` yoktur: kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar. `GymSettings` promptta "modules" alanıyla tanımlıydı; iki anahtar (`ptAppointments`, `supplements`) `GymModules` adlı küçük bir sınıfta toplandı. Eksik ayar alanı varsayılan değerini alır. `copyWith` bir alanı null'a çeviremez; alan temizleyen işlemler (salondan ayrılma gibi) repository'de doğrudan yazılacak. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/02-database-implementation.md`: AC-2.5, `AppUser.initials` testini de kapsayacak biçimde genişletildi. |

### G-020 — Üyelik, ödeme ve giriş modelleri (P-2.3)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.3 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `lib/models/membership_package.dart` (`MembershipPackage`), `membership.dart` (`Membership`), `payment.dart` (`Payment`), `gym_visit.dart` (`GymVisit`, `isOpen`). |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 97 testin tamamı geçti (bu promptta yeni test yok; dönüşüm testleri P-2.5'te). |
| **Tasarım notları** | Süre ve gün sayıları tam sayı (`int`), fiyat ve tutar ondalıklı (`double`). `GymVisit.toMap()` boş `checkOutAt` alanını yazmaz (isteğe bağlı alan kuralı); "içerideki üyeler" sorgusu bu alanın açıkça `null` yazılmasını gerektirdiği için giriş kaydını oluşturan repository (küme 07) alanı ayrıca `null` olarak yazacak. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-021 — Antrenör ve randevu modelleri (P-2.4)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.4 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `lib/models/trainer_profile.dart` (`TrainerProfile`), `trainer_availability.dart` (`TrainerAvailability`), `trainer_client.dart` (`TrainerClient`, `buildId`), `appointment.dart` (`Appointment`), `appointment_slot.dart` (`AppointmentSlot`, `buildId`), `trainer_review.dart` (`TrainerReview`); `test/unit/models/build_id_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 100 testin tamamı geçti (bu promptta eklenen: AC-2.6 için 3 test). |
| **Tasarım notları** | `TrainerProfile.specialties` okunurken tanınmayan uzmanlık değerleri atlanır (listeye yanlış bir varsayılan eklenmez). Kimliği önceden belli olan iki kayıt türü (`trainer_clients`, `appointment_slots`) kimliğini `buildId` ile üretir; Security Rules aynı kimliği sorgu yapmadan tek okumayla denetler (K-10). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-022 — Antrenman, takviye, ölçüm ve bildirim modelleri; model testleri (P-2.5)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.5 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `lib/models/exercise.dart`, `workout_program.dart`, `program_exercise.dart`, `workout_log.dart`, `supplement.dart`, `supplement_plan.dart` (`SupplementPlan`, `SupplementPlanItem`), `body_measurement.dart`, `app_notification.dart` (`AppNotification`), `announcement.dart`. Böylece 24 koleksiyonun tamamının modeli var. Testler: `test/unit/models/documented_fields.dart` (doküman tablosunu okuyan yardımcı) ve dört test dosyası (`user_gym_`, `membership_`, `trainer_`, `training_models_test.dart`). |
| **Doğrulama** | `flutter analyze`: 0 sorun (üretilen testlerdeki 18 `const` uyarısı `dart fix --apply` ile giderildi). `flutter test`: 172 testin tamamı geçti. Bu promptta eklenen 72 test: her model için üç test (AC-2.1 alan adları `docs/04` tablosuyla aynı; AC-2.2 `toMap` → `fromMap` veriyi koruyor; AC-2.3 boş isteğe bağlı alan yazılmıyor, boş ve yanlış türde veriyle `fromMap` hata vermiyor). |
| **Tasarım notları** | `BodyMeasurement` içinde yalnızca `weightKg` zorunlu; diğer ölçüler null olabilir. Takviye planının kalemleri ayrı koleksiyon değil, kaydın içinde dizi olarak tutulur (`docs/04` Bölüm 4.21). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/02-database-implementation.md`: AC-2.1'in doğrulama türü "elle" yerine "birim testi" oldu; alan ve değer adları artık testle doğrulanıyor, elle bakılacak kısım yalnızca sınıf adları. |

### G-023 — Firebase servisleri ve toplu yazma yardımcıları (P-2.6)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.6 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `lib/services/firebase_providers.dart` (`firebaseAuthProvider`, `firestoreProvider`), `lib/repositories/notification_repository.dart` (`NotificationRepository.addToBatch`), `lib/repositories/audit_log_repository.dart` (`AuditLogRepository.addToBatch`); `test/repositories/batch_helpers_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun (dört "null-aware öğe" önerisi `dart fix --apply` ile uygulandı). `flutter test`: 175 testin tamamı geçti (bu promptta eklenen: AC-2.7 için 3 test, sahte Firestore ile). Testler, toplu yazma gönderilmeden kayıt oluşmadığını ve gönderildikten sonra tam bir kayıt oluştuğunu doğrular. |
| **Tasarım notları** | İki yardımcı da kendi başına yazmaz; kendisine verilen toplu yazmaya tek kayıt ekler (BR-NTF-01, BR-USR-09). Böylece asıl işlem reddedilirse bildirim ve işlem kaydı da oluşmaz. `createdAt` sunucu saatiyle yazılır. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-024 — Security Rules: yardımcılar, kullanıcı, rol ve salon (P-2.7)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.7 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `firestore.rules` baştan yazıldı: `docs/06` Bölüm 6.1'deki yardımcı işlevlerin tamamı (`signedIn`, `uid`, `me`, `isActiveUser`, `myRole`, `myGym`, `isSuperAdmin`, `can`, `inMyGym`, `isMe`, `isMyClient`, `hasValidMembership`, `onlyChanges`, `unchanged`) ve beş koleksiyonun kuralları (`users`, `roles`, `audit_logs`, `gyms`, `gym_applications`); sonda eşleşmeyen her yolu reddeden genel kural. Her kural bloğunun üstünde uyguladığı doküman bölümü yazıyor. |
| **Doğrulama** | Kurallar Firebase emülatörüne yüklendi ve bu beş koleksiyon için yazılan 18 kural testi çalıştırıldı: 18'i de geçti (RT-01 – RT-05, RT-21 – RT-24 ve olumlu senaryolar). Test dosyaları P-2.10'da commit edilecek; bu aşamada çalışma kopyasından çalıştırıldı. `flutter analyze` ve `flutter test` bu prompttan etkilenmiyor. |
| **Tabloya eklenen yardımcılar** | `gymIsActive(gymId)` (Bölüm 6.4'teki "askıdaki salonda yeni kayıt açılamaz" kuralı için) ve `platformPermissions()` (altı platform yetkisinin listesi). Bölüm 6.1 tablosunda adları geçmiyor; davranış aynı. |
| **Dokümandaki tablo ile kurallar arasındaki farklar** | (1) `users` profil güncellemesi ve `gym_applications` üzerindeki "kendi başvurusu" işlemleri ayrıca etkin hesap şartı arar; tablo bunu satırda yazmıyor ama Bölüm 2.6 pasif hesabın kendi `users` kaydını okumak dışında hiçbir şey yapamayacağını söylüyor. (2) `gym_applications` oluşturma ve yeniden gönderme isteğinde `applicantId` alanının istekte bulunan kullanıcıya eşit olması da aranır (tabloda yalnızca kayıt kimliği yazıyor). (3) Pasif kullanıcı kendi `users` kaydını okuyabilir; tablo "kendi kaydı" der, etkinlik şartı koymaz; kural da koymaz. Başka fark yok. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-025 — Security Rules: üyelik, giriş, antrenör ve randevu (P-2.8)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.8 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `firestore.rules` dosyasına on koleksiyonun kuralları eklendi: `membership_packages`, `memberships`, `payments`, `gym_visits`, `trainer_profiles`, `trainer_availability`, `trainer_clients`, `appointments`, `appointment_slots`, `trainer_reviews`. Bölüm 6.4'teki iş kuralları kuralın içinde: geçerli üyelik denetimi (`hasValidMembership`), askıdaki salon denetimi, saat kilidi (kimlik `{trainerId}_{slotKey}`, güncelleme yasak), randevu durum geçişleri, üyenin iptal süresi (`gyms` kaydındaki `appointmentCancelHours` okunur), değerlendirmenin yalnızca tamamlanmış randevuya yazılması, ödemenin silinememesi. |
| **Doğrulama** | Kurallar emülatöre yüklendi; bu on koleksiyon için yazılan 25 test ve önceki 18 test birlikte çalıştırıldı: 43 testin tamamı geçti (yeni: RT-06 – RT-15, RT-18, RT-25 ve olumlu senaryolar; liste sorguları dahil). Test dosyaları P-2.10'da commit edilecek. |
| **Ek okuma sayısı** | En çok okuma yapan istekler: giriş kaydı ve randevu oluşturma (kullanıcı, rol, üyelik, salon = 4); üyelik oluşturma (kullanıcı, rol, üyenin kaydı, salon = 4). Hiçbiri beşi geçmiyor. |
| **Dokümandaki tablo ile kurallar arasındaki farklar** | (1) Üyenin randevu iptali `appointment.create` yetkisini arar; Bölüm 6.4 yalnızca "üye" der, yetki kataloğu ise bu yetkinin "kendi randevusunu iptal etme"yi kapsadığını söyler. (2) `trainer_clients` ve `appointments` kayıtlarını "kendi kaydı" olarak okumak ve `appointment_slots` ile `trainer_reviews` silmek için etkin hesap şartı aranır (Bölüm 2.6). (3) `trainer_profiles` (salon yöneticisi dalı) ve `trainer_availability` güncellemelerinde `gymId`, `userId` ve `trainerId` alanlarının değişmemesi aranır; tabloda yazmıyor, `docs/04` Bölüm 6'daki "salon, üye ve antrenör alanları sonradan değiştirilemez" kuralından geliyor. (4) Değerlendirme puanının tam sayı olması aranır (`docs/04` Bölüm 4.15). (5) Üyenin iptal süresi hem bekleyen hem onaylı randevuda uygulanır; Bölüm 6.4 "üyenin iptalinde" der ve ayrım yapmaz. Başka fark yok. |
| **Ortam notu** | Emülatörün varsayılan 8080 portu bu makinede başka bir uygulama tarafından kullanıldığı için testlerin emülatörü 8721 portuna alındı; diğer uygulamaya dokunulmadı. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-026 — Security Rules: antrenman, takviye, ölçüm, bildirim; dizinler (P-2.9)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.9 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `firestore.rules` dosyasına dokuz koleksiyonun kuralları eklendi: `exercises`, `supplements`, `workout_programs`, `program_exercises`, `workout_logs`, `supplement_plans`, `body_measurements`, `notifications`, `announcements`. Dosya artık 24 koleksiyonun tamamını kapsıyor (760 satır). `firestore.indexes.json`: `docs/04` Bölüm 7'deki 31 bileşik dizin. |
| **Yöntem notu** | Dizin dosyası elle yazılmadı; `docs/04` Bölüm 7'deki tablo tek seferlik bir betikle okunup üretildi (azalan sıralı alanlar tablodaki ↓ işaretinden alındı). |
| **Doğrulama** | Kurallar emülatöre yüklendi; 54 kural testinin tamamı geçti (yeni: RT-16, RT-17, RT-19, RT-20, AC-2.8 ve olumlu senaryolar). Testlerin gerçekten yakaladığını görmek için iki kural bilerek bozuldu (bildirim okuma ve ödeme güncelleme): ilgili iki test (RT-20, RT-08) kırıldı; kurallar geri alınınca 54 test yeniden geçti. |
| **Dokümandaki tablo ile kurallar arasındaki farklar** | (1) `notifications` okuma, güncelleme ve silme için etkin hesap şartı aranır (Bölüm 2.6). (2) `program_exercises` ve `workout_logs` güncellemesinde `gymId` ve `memberId` alanlarının, `body_measurements` güncellemesinde `memberId` yanında `recordedBy` alanının da değişmemesi aranır (`docs/04` Bölüm 6). (3) Bildirim gönderen kullanıcının bir salona bağlı olması aranır; salonsuz kullanıcı "aynı salonda" sayılmaz. Başka fark yok. |
| **Sonuç** | Kabul edildi; commit atıldı. Kurallar ve dizinler henüz Firebase projesine yüklenmedi; yükleme P-2.11'in sonunda öğrencinin onayıyla yapılacak. |
| **Doküman değişikliği** | Yok. |

### G-027 — Kural testleri (P-2.10)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.10 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (sıradaki prompt). |
| **Çıktı** | `firestore-tests/` Node projesi: `package.json` (`npm test`, emülatörü başlatıp testleri çalıştırır), `package-lock.json`, `helpers/setup.js` (emülatör ortamı ve ortak test verisi: iki etkin ve bir askıdaki salon, her rolden kullanıcılar, dört rol kaydı, her koleksiyondan örnek kayıt), `tests/` altında koleksiyon gruplarına göre dört test dosyası. `firebase.json` içine emülatör ayarı eklendi. |
| **Doğrulama** | `cd firestore-tests && npm test`: 54 testin tamamı geçti. RT-01 – RT-25'in her biri için adı senaryo numarasıyla başlayan en az bir test var (AC-2.9). Olumlu senaryolar: Üye 6, Salon yöneticisi 6, Antrenör 3, Platform yöneticisi 3 test; ayrıca başvuru, bildirim, duyuru, katalog ve değerlendirme için karma testler (AC-2.10). Tanımsız yola yapılan isteğin reddedildiği ayrıca test edildi (AC-2.8). Testler yetkileri `docs/06` Bölüm 4.2'deki matristen okur. |
| **Tasarım notları** | Testler yalnızca yerel emülatöre bağlanır; proje kimliği `demo-yenifit`'tir ve "demo-" önekli kimlikle Firebase araçları gerçek projeye istek göndermez. Her testten önce veri silinip yeniden kurulur; testler birbirini etkilemez. Test koşucusu olarak Node'un kendi `node --test` aracı kullanıldı (ek paket gerekmedi). |
| **Bilinen durumlar** | (1) `npm audit`, test paketlerinin dolaylı bağımlılığı `@grpc/grpc-js` için 5 yüksek önemli uyarı gösteriyor; düzeltmesi paketlerin ana sürümünü değiştirmeyi gerektirdiği için uygulanmadı. Bu paketler yalnızca yerel testte kullanılır, uygulamaya girmez. (2) Firebase araçları, bir sonraki ana sürümde JDK 25 isteyeceğini bildiriyor; kurulu sürüm (15.40, JDK 21) sorunsuz çalışıyor. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/03` Bölüm 10: yerel test satırına komut, port ve proje kimliği yazıldı. |

### G-028 — Başlangıç verisi (P-2.11)

| | |
|---|---|
| **Tarih** | 2026-12-28 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-2.11 (`docs/prompts/02-database-implementation.md`) |
| **Verilen komut** | "Küme 02'yi uygula" (son prompt). |
| **Çıktı** | `assets/seed/roles.json` (dört rol: ad, açıklama, yetkiler, `isSystem`, `sortOrder`), `assets/seed/exercises.json` (sekiz kas grubuna beşer, 40 egzersiz; her birinde kısa "nasıl yapılır" açıklaması), `assets/seed/supplements.json` (yedi kategoride 12 takviye; her birinde önerilen doz ve genel uyarı metni). `pubspec.yaml` içine `assets/seed/` eklendi. `test/unit/seed/seed_data_test.dart`. |
| **Yöntem notu** | Rollerin yetki listeleri elle yazılmadı; `docs/06` Bölüm 4.1 ve 4.2'deki tablolar tek seferlik bir betikle okunup üretildi. Egzersiz ve takviye içerikleri yapay zekâ tarafından yazıldı. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 180 testin tamamı geçti (bu promptta eklenen: AC-2.11 için 5 test). Roller testi yetkileri `docs/06` Bölüm 4.2'deki matristen okuyarak karşılaştırır; yönetici dışındaki rollerde platform yetkisi olmadığını doğrular. Kural testleri: 54 testin tamamı geçti. |
| **Tasarım notları** | Takviye metinlerinde tıbbi iddia yoktur: açıklamalar ürünün ne olduğunu söyler, ne işe yaradığını değil; her kayıtta etiketin okunması ve hekime danışılması uyarısı bulunur. `createdBy` alanı dosyada yoktur; veriyi yükleyen platform yöneticisinin kimliğiyle yükleme sırasında yazılır (P-3.6 ve P-9.1). |
| **Sonuç** | Küme 02'nin on bir promptu tamamlandı. Kuralların ve dizinlerin Firebase projesine yüklenmesi öğrencinin onayını bekliyor (AC-2.13). Öğrencinin elle bakacağı kriterler: AC-2.12 (dizin dosyası), AC-2.14 (kural farklarının listesi: G-024, G-025, G-026). |
| **Doküman değişikliği** | `docs/prompts/02-database-implementation.md`: AC-2.11, katalog dosyalarının denetimini de kapsayacak biçimde genişletildi. `docs/prompts/README.md` Bölüm 5: küme 02 satırı gerçek dosya adlarıyla güncellendi. |

### G-029 — Kuralların ve dizinlerin Firebase projesine yüklenmesi (P-2.11)

| | |
|---|---|
| **Tarih** | 2026-12-29 |
| **Aşama** | Dağıtım |
| **Prompt** | P-2.11'in son adımı (`docs/prompts/02-database-implementation.md`); önceki kayıt G-028 |
| **Verilen komut** | Yapay zekâ, kuralları ve dizinleri `yenifit-4b11b` projesine yüklemek için onay istedi; öğrenci "devam" yanıtını verdi. |
| **Yapılan** | `firebase deploy --only firestore --project yenifit-4b11b`. Kurallar Firebase tarafında yeniden derlendi ("compiled successfully") ve yayımlandı; 31 dizin yüklendi. Projedeki "her isteği reddet" başlangıç kuralının yerini `firestore.rules` aldı. |
| **Doğrulama** | Komut "Deploy complete" ile bitti. `firebase firestore:indexes` çıktısında projede 31 dizin görüldü. Dizinlerin Firebase tarafında oluşturulması birkaç dakika sürebilir. |
| **Sonuç** | AC-2.13 karşılandı. Küme 02 tamamlandı; öğrencinin elle bakacağı kriterler: AC-2.12, AC-2.14. |
| **Doküman değişikliği** | `docs/prompts/README.md` Bölüm 5: küme 02 durumu güncellendi. |

### G-030 — Kimlik doğrulama servisi ve repository'ler (P-3.1)

| | |
|---|---|
| **Tarih** | 2026-12-29 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-3.1 (`docs/prompts/03-authentication.md`) |
| **Verilen komut** | Öğrenci "devam" dedi; plana göre günün işi olan küme 03 sırayla uygulanıyor (P-3.7 ikinci öncelikli olduğu için atlanacak). |
| **Çıktı** | `lib/services/auth_service.dart` (`AuthService`: kayıt, giriş, çıkış, şifre sıfırlama, oturum akışı), `lib/repositories/user_repository.dart` (`createUser`, `watchUser`), `role_repository.dart` (`watchRole`, `rolesExist`, `seedDefaultRoles`), `gym_repository.dart` (`watchGym`); `lib/core/utils/formatters.dart` içine `Formatters.searchKey` (Türkçe küçük harfli arama metni); `test/unit/auth/auth_service_test.dart`, `test/repositories/auth_repositories_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: 188 testin tamamı geçti (bu promptta eklenen 8 test: AC-3.1 ve AC-3.11; sahte Firestore ve sahte Authentication ile). İlk çalıştırmada bir test, sahte oturum akışının ilk değeri yüzünden kırıldı. **Düzeltme notu:** bu testin düzeltmesi dosyaya uygulanmadan commit atıldı; yani `e7674f6` commit'i bir testi kırık hâlde gönderildi (187 geçti, 1 kırıldı) ve bu kaydın ilk hâli "hepsi geçti" diyerek yanlış bilgi veriyordu. Test, akışı oturum açılmadan önce dinleyecek biçimde yeniden yazıldı ve hemen ardından ayrı bir commit ile gönderildi; o commit'te 188 testin tamamı geçiyor. Bundan sonra commit'ler, analiz ve testlerin çıkış kodu denetlendikten sonra atılıyor. |
| **Tasarım notları** | Bütün Firebase hataları `mapFailure` ile `AppFailure` türlerine çevrilir. Şifre sıfırlamada "kayıtsız adres" hatası başarı sayılır; böylece adresin kayıtlı olup olmadığı belli olmaz (BR-AUTH-04). `fullNameLower` Türkçe kurala göre üretilir ("IŞIK İrmak" → "ışık irmak"); Dart'ın kendi küçük harf işlevi I ve İ harflerini Türkçeye göre çevirmez. `seedDefaultRoles` dört rolü tek toplu yazmayla yükler. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-031 — Çekirdek provider'lar (P-3.2)

| | |
|---|---|
| **Tarih** | 2026-12-29 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-3.2 (`docs/prompts/03-authentication.md`) |
| **Verilen komut** | Küme 03, sıradaki prompt. |
| **Çıktı** | `lib/providers/auth/auth_providers.dart` (`authStateProvider`), `lib/providers/user/user_providers.dart` (`currentUserProvider`, `currentRoleProvider`, `permissionsProvider`, `currentGymProvider`). `lib/widgets/permission_gate.dart` geçici provider yerine `permissionsProvider`'a bağlandı; widget testi buna göre güncellendi. `test/unit/auth/permissions_provider_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 5 test, AC-3.10). Son test sahte Authentication ve sahte Firestore ile gerçek zinciri dener: rol kaydındaki yetki değişince ve kullanıcının rolü değişince yetki kümesi yeniden giriş yapılmadan güncellenir (FR-USR-07); çıkışta kullanıcı, salon ve yetkiler sıfırlanır (BR-AUTH-06). |
| **Sonradan yapılan değişiklik** | P-3.3 commit'inde bu dosyadaki üç akış provider'ı `selectAsync` yerine `select` ile daha yalın biçimde yeniden yazıldı; davranış aynıdır. Ayrıntı ve bu değişikliğe yol açan yanlış teşhis G-032'de anlatılıyor. |
| **Tasarım notları** | Provider'lar birbirini izler: oturum → kullanıcı kaydı → rol kaydı ve salon → yetkiler. Rol ve salon akışları kullanıcının yalnızca ilgili alanı (`role`, `gymId`) değişince yeniden kurulur; profil düzenlemesi onları etkilemez. Pasif hesabın yetki kümesi boştur. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-032 — Yönlendirme ve erişim denetimi (P-3.3)

| | |
|---|---|
| **Tarih** | 2026-12-29 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-3.3 (`docs/prompts/03-authentication.md`) |
| **Verilen komut** | Küme 03, sıradaki prompt. |
| **Çıktı** | `lib/core/router/route_names.dart` (43 ekranın adı, yolu ve erişim koşulu; `Routes.match`, `Routes.homeFor`), `route_guard.dart` (`GuardState`, `guardRedirect`: yönlendirme kararını veren saf işlev), `app_router.dart` (`guardStateProvider`, `appRouterProvider`; 43 rota kayıtlı), `lib/screens/common/placeholder_screen.dart`. `lib/app.dart` geçici yönlendirici yerine `appRouterProvider`'ı kullanıyor; `lib/main.dart` içinde provider'ların kendiliğinden yeniden denemesi kapatıldı. Testler: `test/unit/auth/route_guard_test.dart`, `routes_test.dart`. |
| **Yöntem notu** | `route_names.dart` elle yazılmadı; ekran numarası, adı, yolu ve yetki sütunu `docs/05` Bölüm 8'deki tablolardan okunarak tek seferlik bir betikle üretildi. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 12 test: AC-3.9 için 9, AC-3.13 için 3). AC-3.9 testleri `docs/03` Bölüm 5'teki tablonun her satırını dener; AC-3.13 testi rota tablosunu `docs/05` tablosuyla ve yönlendiricide kayıtlı yollarla karşılaştırır. |
| **Tasarım notları** | Karar işlevi Firebase'e ve arayüze bağlı değildir. Pasif kullanıcı `/login?inactive=1` adresine, yetkisi olmayan kullanıcı `ana sayfa?denied=1` adresine gönderilir; mesajın gösterilmesi ve oturumun kapatılması ilgili ekranların işidir (P-3.4, P-3.6). Oturum var ama `users` kaydı ya da rol kaydı henüz gelmediyse açılış ekranında beklenir. Bu aşamada bütün rotalar yer tutucu ekran gösterir. |
| **Test sırasında yaşanan sorun** | Yönlendirici testi üç kez zaman aşımına uğradı ve güvenli commit betiği her seferinde commit atmayı reddetti; kırık test depoya girmedi. İlk teşhis yanlıştı: sorun P-3.2'deki `selectAsync` kullanımına bağlandı ve üç akış provider'ı `select` ile yeniden yazıldı, ama test yine takıldı. Küçük deneme testleriyle asıl neden bulundu: Riverpod 3, dinleyeni olmayan provider'ın akışını duraklatır; test bazı provider'ları dinlemeden `.future` sonucunu bekliyordu. Uygulamada böyle bir sorun yoktur, çünkü yönlendiriciyi kök bileşen izler. Testler ilgili provider'ları dinleyecek biçimde düzeltildi. `select` ile yazılan yeni provider'lar daha yalın olduğu için korundu; oturum kapalı durumu da artık test ediliyor. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/03` Bölüm 2: `core/router/` için katman istisnası yazıldı (yönlendirici ekranları kayıt ettiği ve oturum durumunu okuduğu için `screens`, `providers` ve `models` katmanlarını kullanır); klasör yapısı ile bağımlılık kuralı arasındaki çelişki böylece giderildi. |

### G-033 — Rol kabukları ve menü (P-3.4)

| | |
|---|---|
| **Tarih** | 2026-12-29 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-3.4 (`docs/prompts/03-authentication.md`) |
| **Verilen komut** | Küme 03, sıradaki prompt. |
| **Çıktı** | `lib/screens/common/role_navigation.dart` (`NavItem`, `RoleNavigation`, `visibleNavItems`: sekme ve menü öğelerini süzen saf işlev), `role_shell.dart` (`RoleShell`: alt menülü kabuk), `role_menu_screen.dart` (`RoleMenuScreen`: "Menü" sekmesi); dört rolün gezinme tanımı: `lib/screens/member/member_shell.dart`, `trainer/trainer_shell.dart`, `gym/gym_shell.dart`, `admin/admin_shell.dart`. `lib/core/router/app_router.dart` dört `StatefulShellRoute` ile yeniden düzenlendi; `route_names.dart` içine dört "Menü" rotası eklendi; `app_strings.dart` içine erişim mesajı. `test/unit/auth/navigation_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 6 test, AC-3.12). İlk test sekme ve menü adlarını `docs/05` Bölüm 3'teki tabloyla karşılaştırır; diğerleri salonsuz üyeyi, eksik yetkiyi, kapalı modülü ve menü rotasının yalnızca kendi rolüne açık olduğunu dener. Kabukların ekrandaki görünümü öğrencinin elle denemesine kalıyor. |
| **Tasarım notları** | Öğelerin görünürlüğü rol karşılaştırmasıyla değil yetki koduyla belirlenir; rol kodu yalnızca ana sayfanın seçiminde kullanılır. Alt menüde sekme olan rotalar kabuğun içinde, diğerleri dışında kayıtlıdır; böylece ayrıntı ve form ekranları alt menüsüz, geri okuyla açılır. Yetkisi olmayan bir ekrana gidilmek istendiğinde kabuk "Bu sayfaya erişim yetkiniz yok." mesajını bir kez gösterir. Ana sayfalar şimdilik yer tutucudur (küme 13). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/05` Bölüm 3: "Menü" sekmesinin dört rotası (`/member/menu`, `/trainer/menu`, `/gym/menu`, `/admin/menu`) ve salonsuz üyenin menüsünde salona bağlı öğelerin gösterilmeyeceği yazıldı; bu rotalar 43 ekrana dahil değildir. `docs/prompts/03-authentication.md`: AC-3.12'nin doğrulama türü "birim testi, elle" oldu. |

### G-034 — Giriş, kayıt ve şifre sıfırlama ekranları (P-3.5)

| | |
|---|---|
| **Tarih** | 2026-12-29 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-3.5 (`docs/prompts/03-authentication.md`) |
| **Verilen komut** | Küme 03, sıradaki prompt. |
| **Çıktı** | `lib/providers/auth/auth_controller.dart` (`AuthController`: giriş, kayıt, çıkış, şifre sıfırlama, eksik kaydı yeniden oluşturma), `lib/screens/auth/auth_scaffold.dart` (ortak düzen, logo), `splash_screen.dart` (S01), `login_screen.dart` (S02), `register_screen.dart` (S03), `forgot_password_screen.dart` (S04). Yönlendiricide bu dört rota artık gerçek ekranları açıyor. Testler: `test/widget/auth/auth_forms_test.dart`, `test/unit/auth/auth_controller_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test: AC-3.3 için 5 widget testi, AC-3.1 için 1 widget ve 2 birim testi). Widget testleri sahte Authentication ve sahte Firestore ile çalışır: boş ve hatalı formda her alanın altında kendi mesajı görünür ve hesap açılmaz; geçerli kayıtta `users` kaydı üye, salonsuz ve etkin olarak oluşur. Ekranların gerçek cihazdaki davranışı (AC-3.2, AC-3.4 – AC-3.7, AC-3.15) öğrencinin elle denemesine kalıyor. |
| **Tasarım notları** | Ekranlar yönlendirme yapmaz: giriş ya da kayıt başarılı olunca oturum durumu değişir ve yönlendirici kullanıcıyı rolünün ana sayfasına götürür. Doğrulama gönder düğmesine basıldığında başlar, sonra alan değiştikçe yinelenir. Şifre sıfırlama her durumda aynı mesajı gösterir (BR-AUTH-04). Açılış ekranı, oturum var ama `users` kaydı yoksa 3 saniye bekleyip kaydı hesap bilgileriyle yeniden oluşturur (BR-AUTH-05); 10 saniyede yüklenemezse hata, "Yeniden dene" ve oturum açıksa "Çıkış yap" gösterir. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/auth.md` (sürüm 0.2): S01'e hata durumundaki "Çıkış yap" düğmesi ve eksik kaydın birkaç saniye beklenerek oluşturulması yazıldı. `docs/prompts/03-authentication.md`: AC-3.3, giriş formunun doğrulamasını da kapsayacak biçimde genişletildi. |

### G-035 — Ayarlar, pasif hesap ve ilk kurulum (P-3.6)

| | |
|---|---|
| **Tarih** | 2026-12-29 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-3.6 (`docs/prompts/03-authentication.md`) |
| **Verilen komut** | Küme 03, son zorunlu prompt (P-3.7 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `lib/screens/common/settings_screen.dart` (S07: tema seçimi, onaylı çıkış, uygulama adı ve sürümü), `lib/screens/auth/setup_screen.dart` (`SetupGate`, `SetupScreen`), `lib/providers/auth/theme_mode_controller.dart`, `setup_controller.dart`, `lib/services/preferences_provider.dart`; `auth_providers.dart` içine `inactiveNoticeProvider`; `login_screen.dart` içine pasif hesap bandı; `lib/app.dart` (tema tercihi, pasif hesabın oturumunun kapatılması, kurulum kapısı); `lib/main.dart` (tercihlerin yüklenmesi); `app_constants.dart` içine `appVersion`. Testler: `test/unit/auth/theme_mode_test.dart`, `test/widget/auth/app_session_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 11 test: AC-3.16 için 4 birim ve 1 widget, AC-3.8 için 3, AC-3.14 için 2, AC-3.12 için 1 widget testi). Widget testleri uygulamanın tamamını sahte Authentication ve sahte Firestore ile çalıştırır: yönlendirici, kabuklar ve ekranlar birlikte denenir. |
| **Testin yakaladığı hata** | Tam uygulama testleri ilk çalıştırmada iki yerde kırıldı: pasif hesabın oturumu kapanıyor ama giriş ekranında neden bandı görünmüyordu. Neden: oturum, yönlendirici adrese "pasif" işaretini koyamadan kapanıyor ve giriş ekranı işaretsiz açılıyordu. Düzeltme: neden, oturum kapatılırken açılan `inactiveNoticeProvider` içinde saklanıyor; giriş ekranı bandı buna göre gösteriyor ve yeni giriş denemesinde kaldırıyor. Hata commit'e girmeden düzeltildi. |
| **Tasarım notları** | Kurulum ekranı ayrı bir rota değildir; rol kaydı yokken uygulamanın yerine gösterilir ve roller yüklenince (canlı dinlendiği için) kendiliğinden kaybolur. Rolleri yükleme düğmesi rol karşılaştırmasıyla değil `role.manage` yetkisiyle gösterilir. Tema tercihi hesaba değil cihaza aittir. Çıkıştan sonra gezinme geçmişi temizlenir. |
| **Sonuç** | Küme 03'ün altı zorunlu promptu tamamlandı. Öğrencinin gerçek cihazda elle deneyeceği kriterler: AC-3.1, AC-3.2, AC-3.4 – AC-3.8, AC-3.12, AC-3.14, AC-3.15. |
| **Doküman değişikliği** | `docs/prompts/03-authentication.md`: AC-3.16 eklendi (tema tercihi ve onaylı çıkış); AC-3.8 ve AC-3.14'ün doğrulama türüne "widget testi" eklendi. `docs/modules/auth.md`: BR-AUTH-07'ye kurulum ekranının rota olmadığı ve "Çıkış yap" içerdiği yazıldı. `docs/03` Bölüm 3: `services/` altına `preferences_provider.dart` eklendi. |

### G-036 — Profil (P-4.1)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-4.1 (`docs/prompts/04-user-role-management.md`) |
| **Verilen komut** | Öğrenci, dün yapılmayan küme 04'ün ve bugünün planının (küme 05 ve 06) birlikte yapılmasını istedi. Kümeler sırayla uygulanıyor. |
| **Çıktı** | `lib/repositories/user_repository.dart` içine `updateProfile`; `lib/providers/user/profile_controller.dart`; `lib/screens/common/profile_screen.dart` (S05: `ProfileScreen`, `ProfileForm`); `lib/widgets/app_feedback.dart` (işlem sonucu mesajları); yönlendiricide S05 artık gerçek ekranı açıyor. `test/widget/user/profile_form_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 5 test: AC-4.1 ve AC-4.2). Widget testleri sahte Firestore ile: geçersiz telefon ve boyda alan altında hata görünür ve kayıt değişmez; geçerli değişiklik kaydı günceller, boşaltılan telefon kayıttan silinir. |
| **Tasarım notları** | "Kaydet" yalnızca bir alan değiştiğinde etkindir. Ad değişince `fullNameLower` da güncellenir; kullanıcı antrenörse aynı toplu yazmada `trainer_profiles` kaydındaki ad da güncellenir (BR-USR-08). E-posta alanı kilitlidir. Antrenör profili bölümü ve "Salondan ayrıl" işlemi kapsam dışıdır (küme 08 ve P-5.6). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-037 — Kullanıcı yönetimi (P-4.2)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-4.2 (`docs/prompts/04-user-role-management.md`) |
| **Verilen komut** | Küme 04, sıradaki prompt. |
| **Çıktı** | `lib/core/utils/user_rules.dart` (`allowedRoleTransitions`), `lib/repositories/user_repository.dart` içine `fetchUsers`, `changeRole`, `setActive`; `lib/providers/user/users_list_controller.dart` (sayfalı liste ve yönetici işlemleri), `lib/providers/gym/gym_lookup_provider.dart`, `lib/screens/admin/users_screen.dart` (S41). Testler: `test/unit/user/user_rules_test.dart`, `test/repositories/user_admin_repository_test.dart`, `test/widget/user/users_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 14 test: AC-4.3 için 3, AC-4.14 için 4, AC-4.4 için 3, AC-4.5 için 4). |
| **Tasarım notları** | Arama, küçük harfli ad üzerinde önek aralığıdır; liste 20'şer kayıt gelir ve sona yaklaşıldığında sonraki sayfa eklenir. Rol değişikliği ve pasifleştirme, işlem kaydıyla aynı toplu yazmadadır (BR-USR-09). Üye platform yöneticisi yapılırken salon bağlantısı da kaldırılır (platform yöneticisi salona bağlı değildir). Kullanıcı kendi satırında işlem düğmesi görmez (BR-USR-01); salon yöneticisi pasifleştirilirken uyarı gösterilir (BR-USR-06). Antrenörün üyeye çevrilmesinde antrenör profilinin ve öğrenci ilişkilerinin kapatılması P-4.4'te eklenecek. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/03` Bölüm 2 ve 3: `core/utils/user_rules.dart` eklendi ve `core/utils` içindeki iş kuralı işlevlerinin modelleri kullanabileceği yazıldı (repository'nin provider katmanına bağımlı olmaması için kural işlevi `core/utils` altına kondu). |

### G-038 — Roller ve yetkiler (P-4.3)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-4.3 (`docs/prompts/04-user-role-management.md`) |
| **Verilen komut** | Küme 04, sıradaki prompt. |
| **Çıktı** | `lib/core/utils/user_rules.dart` içine `permissionDiffSummary`; `lib/repositories/role_repository.dart` içine `watchRoles`, `updatePermissions`, `resetToDefault`; `user_repository.dart` içine `countByRole`; `lib/providers/user/roles_controller.dart`, `actor_mixin.dart`; `lib/screens/admin/roles_screen.dart` (S42: `RolesScreen`, `RolePermissionsScreen`). Testler: `test/unit/user/role_permissions_test.dart`, `test/widget/user/roles_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test: AC-4.7 için 2, AC-4.10 için 3, AC-4.9 için 3). |
| **Tasarım notları** | Merkezi yetki yönetiminin arayüzü budur: bir anahtar kapatılıp kaydedildiğinde `roles` kaydı değişir; uygulama ve Security Rules aynı kaydı okuduğu için o roldeki herkesin menüsü ve backend yetkisi anında değişir. Anahtarlar "Kaydet"e kadar yalnızca ekranda değişir. Platform Yöneticisi rolü salt okunurdur; platform yetkileri diğer rollerin listesinde gösterilmez (BR-USR-07). Her değişiklik, eklenen ve kaldırılan yetkileri özetleyen bir işlem kaydı bırakır (BR-USR-10). Roldeki kullanıcı sayısı kayıtlar indirilmeden sunucuda sayılır. |
| **Testin yakaladığı zayıflık** | Widget testi, yetki kaydetme işleminin sessizce yapılmadığını gösterdi: denetleyici işlemi yapan kullanıcıyı okurken, o ekranda kullanıcı kaydını dinleyen başka bir bileşen yoksa kayıt boş geliyordu (Riverpod dinleyeni olmayan provider'ı duraklatır) ve işlem hata vermeden atlanıyordu. Uygulamada kullanıcı kaydı her zaman dinlendiği için görünmeyecek bir durumdu, ama sağlam değildi. `lib/providers/user/actor_mixin.dart` eklendi: işlem denetleyicileri kullanıcı kaydını kendileri dinler ve kullanıcı bulunamazsa sessizce vazgeçmek yerine hata gösterir. P-4.2'deki `UserAdminController` da buna geçirildi. Güvenli commit betiği bu hatada commit atmayı üç kez reddetti. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-039 — Antrenör atama ve çıkarma (P-4.4)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-4.4 (`docs/prompts/04-user-role-management.md`) |
| **Verilen komut** | Küme 04, son zorunlu prompt (P-4.5 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `lib/repositories/trainer_profile_repository.dart` (`watchGymTrainers`, `searchGymMembers`, `assignTrainer`, `hasUpcomingAppointments`, `removeTrainer`), `lib/providers/user/trainers_controller.dart`, `lib/screens/gym/trainers_screen.dart` (S36: liste, "Antrenör ekle", antrenör ayrıntısı). S41'deki antrenör → üye geçişi artık aynı çıkarma işlemini kullanıyor. `firestore.rules`, `firestore.indexes.json` ve kural testleri güncellendi. `test/repositories/trainer_profile_repository_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 6 test: AC-4.11, AC-4.12, AC-4.13). Kural testleri: 56 testin tamamı geçti (2 yeni test). Ekranın görünümü öğrencinin elle denemesine kalıyor. |
| **Tasarım notları** | Atama tek toplu yazmadır: `users`, `trainer_profiles`, `notifications`, `audit_logs` (BR-USR-04). Daha önce antrenörlük yapmış kullanıcının eski profili yeniden etkinleştirilir. Çıkarmada bekleyen ya da onaylı, gelecekteki randevu varsa işlem yapılmaz; yoksa rol üye olur, profil pasifleşir, etkin öğrenci ilişkileri sonlanır (BR-USR-05). Bildirim metni `modules/notification.md` Bölüm 5'teki tabloyla aynıdır; metinler küme 12'de tek dosyada toplanacak. Öğrenci ve randevu bölümleri yer tutucudur (P-8.7). |
| **Bulunan doküman çelişkisi ve çözümü** | Modül dokümanı, platform yöneticisinin antrenörü üyeye çevirirken BR-USR-05'teki kayıtları yazdığını söylüyordu; `docs/06` Bölüm 6.2'deki kural tablosu ise yöneticiye randevuları ve öğrenci ilişkilerini okuma ya da değiştirme izni vermiyordu. Kural tablosu genişletildi: `user.manage_all`, `appointments` ve `trainer_clients` kayıtlarını okuyabilir ve öğrenci ilişkisini yalnızca sonlandırabilir. Kurallar ve testleri buna göre güncellendi. |
| **Sonuç** | Küme 04'ün dört zorunlu promptu tamamlandı. Kurallardaki değişiklik ve yeni dizin henüz Firebase projesine yüklenmedi; günün sonunda yüklenecek. |
| **Doküman değişikliği** | `docs/06` Bölüm 6.2 ve 10: yukarıdaki erişim ve bilinen sınır satırı. `docs/04` Bölüm 7: `appointments` için `gymId, trainerId, startAt` dizini (toplam 32 dizin). |

### G-040 — Salon başvurusu (P-5.1)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-5.1 (`docs/prompts/05-gym-management.md`) |
| **Verilen komut** | Günün planı: küme 04'ten sonra küme 05 ve 06. Küme 05 sırayla uygulanıyor (P-5.6 ikinci öncelikli olduğu için atlanacak). |
| **Çıktı** | `lib/repositories/gym_application_repository.dart` (`watchApplication`, `submit`, `resubmit`, `withdraw`), `lib/core/utils/gym_rules.dart` (`GymValidators`), `lib/providers/gym/gym_application_controller.dart`, `lib/screens/member/gym_application_screen.dart` (S13). Testler: `test/unit/gym/gym_application_repository_test.dart`, `test/widget/gym/gym_application_form_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 7 test: AC-5.1, AC-5.2, AC-5.3). |
| **Tasarım notları** | Başvurunun kayıt kimliği kullanıcının uid'sidir; bu yüzden bir kullanıcının tek başvurusu olur (BR-GYM-02). Ekran başvurunun durumuna göre değişir: yoksa form, bekliyorsa özet ve geri çekme, reddedildiyse ret nedeni ve dolu form. Reddedilen başvuru aynı kayıt üzerinden yeniden gönderilir; ret nedeni ve karar bilgisi silinir (BR-GYM-03). Şehir 81 il listesinden seçilir. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/03` Bölüm 3: `core/utils/gym_rules.dart` eklendi. |

### G-041 — Başvuruların incelenmesi (P-5.2)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-5.2 (`docs/prompts/05-gym-management.md`) |
| **Verilen komut** | Küme 05, sıradaki prompt. |
| **Çıktı** | `lib/repositories/gym_application_repository.dart` içine `watchApplications`, `approve`, `reject`; `lib/models/gym.dart` içine `DayHours.defaultWeek`; `app_constants.dart` içine varsayılan tema rengi ve çalışma saatleri; `lib/providers/gym/gym_review_controller.dart`; `lib/screens/admin/gym_applications_screen.dart` (S39). Testler: `test/unit/gym/gym_review_repository_test.dart`, `test/widget/gym/gym_applications_screen_test.dart`; `test/flutter_test_config.dart` (tüm testler için ortak hazırlık: Türkçe tarih verisi). |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 7 test: AC-5.4, AC-5.6, AC-5.7). |
| **Tasarım notları** | Onay tek toplu yazmadır ve beş kayıt yazar: `gyms`, `gym_applications`, `users`, `notifications`, `audit_logs` (BR-GYM-05); biri reddedilirse hiçbiri yazılmaz, yani yarım kalmış bir salon ya da salonsuz bir salon yöneticisi oluşamaz. Başvuran kullanıcı, kaydı canlı dinlendiği için yeniden giriş yapmadan salon yöneticisi ana sayfasına geçer. Ret nedeni zorunludur (BR-GYM-06). Başvuru bu arada başka bir yönetici tarafından sonuçlandırıldıysa işlem yapılmaz. Bildirim metinleri `modules/notification.md` Bölüm 5 ile aynıdır. |
| **Test hazırlığı** | Ekran tarih gösterdiği için widget testleri ilk çalıştırmada "tarih verisi yüklenmedi" hatasıyla kırıldı; uygulamada bu veri `main.dart` içinde yüklenir. `test/flutter_test_config.dart` eklendi: aynı hazırlık artık bütün testlerden önce bir kez yapılıyor. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-042 — Salon listesi, detayı ve salona katılma (P-5.3)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-5.3 (`docs/prompts/05-gym-management.md`) |
| **Verilen komut** | Küme 05, sıradaki prompt. |
| **Çıktı** | `lib/repositories/gym_repository.dart` içine `fetchActiveGyms`; `user_repository.dart` içine `joinGym`; `lib/core/utils/gym_rules.dart` içine `GymHours`; `lib/providers/gym/gym_list_controller.dart`; `lib/screens/member/gym_list_screen.dart` (S11), `gym_detail_screen.dart` (S12); üye menüsüne "Salonlar" öğesi. Testler: `test/unit/gym/gym_list_test.dart`, `test/widget/gym/gym_detail_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test: AC-5.11, AC-5.12, AC-5.13). |
| **Tasarım notları** | Liste yalnızca etkin salonları getirir; askıdaki salon görünmez (BR-GYM-07). Katılma için kullanıcının salonu olmamalı, salon etkin olmalı ve bekleyen başvurusu bulunmamalıdır (BR-GYM-04, BR-GYM-11); ilk iki koşulu Security Rules da uygular. Salon detayındaki paketler bölümü P-6.2'de bağlanacak. Düzenleme betiğinin bir adımı ilk denemede eşleşmediği için birkaç dosya değişikliği atlanmıştı; analiz bunu yakaladı ve değişiklikler ikinci adımda uygulandı. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/05` Bölüm 3: üye menüsüne "Salonlar" eklendi (ana sayfa küme 13'te yazılana kadar salon listesine ulaşmanın yolu yoktu; kalıcı bir menü öğesi olarak da yerinde). `docs/04` Bölüm 7: `gyms` için `status, nameLower` dizini (şehir süzgeci olmadan ada göre liste; toplam 33 dizin). |

### G-043 — Salon ayarları ve tema rengi (P-5.4)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-5.4 (`docs/prompts/05-gym-management.md`) |
| **Verilen komut** | Küme 05, sıradaki prompt. |
| **Çıktı** | `lib/core/utils/gym_rules.dart` içine `GymSettingsRules` (çalışma saati doğrulaması); `lib/repositories/gym_repository.dart` içine `updateSettings`; `lib/providers/gym/gym_settings_controller.dart`; `lib/screens/gym/gym_settings_screen.dart` (S30: Profil, Görünüm, Çalışma saatleri, Kurallar); `lib/app.dart` tohum rengini salondan alıyor. Testler: `test/unit/gym/gym_settings_rules_test.dart`, `test/widget/gym/gym_settings_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 7 test: AC-5.8 için 3, AC-5.9 için 3, AC-5.10 için 1). AC-5.10 testi uygulamanın tamamını çalıştırır: salon kaydındaki renk değişince uygulamanın ana rengi yeniden giriş yapılmadan değişir. |
| **Tasarım notları** | Çalışma saatleri metin olarak değil dakikaya çevrilerek karşılaştırılır; "kapalı" günde saat denetlenmez (BR-GYM-09). Seçilen renk yalnızca bu ekranda anında önizlenir; "Kaydet"e basılınca tüm bölümler birlikte kaydedilir ve salonun bütün kullanıcılarının uygulaması yeni renge döner (FR-GYM-07). Kayıt isteği `ownerId`, `status`, `applicationId` ve `currentOccupancy` alanlarını içermez. Modüller bölümü ikinci önceliklidir (P-5.6). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/05-gym-management.md`: AC-5.10'un doğrulama türü "widget testi, elle" oldu. |

### G-044 — Salonlar ve askıya alma (P-5.5)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-5.5 (`docs/prompts/05-gym-management.md`) |
| **Verilen komut** | Küme 05, son zorunlu prompt (P-5.6 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `lib/repositories/gym_repository.dart` içine `fetchAllGyms`, `suspend`, `reactivate`; `lib/providers/gym/gyms_admin_controller.dart`; `lib/screens/admin/gyms_screen.dart` (S40). `test/unit/gym/gyms_admin_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 3 test, AC-5.13). AC-5.14'teki kural senaryoları (askıdaki salonda üyelik, salon yöneticisinin `status` ya da `ownerId` değiştirmesi, başka salonun kaydını güncelleme, başkası adına başvuru) küme 02'de yazılan kural testlerinde zaten var ve geçiyor. |
| **Tasarım notları** | Askıya alma ve yeniden açma, işlem kaydıyla aynı toplu yazmadadır. Askıdaki salon üyenin salon listesinde görünmez; o salonda yeni üyelik, giriş kaydı ve randevu açılmasını Security Rules engeller; mevcut veriler silinmez (BR-GYM-07). Askı bandı ikinci önceliklidir (P-5.6). |
| **Sonuç** | Küme 05'in beş zorunlu promptu tamamlandı. |
| **Doküman değişikliği** | `docs/prompts/README.md` Bölüm 5: küme 05 satırı gerçek dosya adlarıyla güncellendi. |

### G-045 — Üyelik hesapları (P-6.1)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-6.1 (`docs/prompts/06-membership.md`) |
| **Verilen komut** | "küme 04 ü yapmayı unutmuşuz dün bugün onu da bugünü de hallet" — küme 06'nın ilk promptu. |
| **Çıktı** | `lib/core/utils/membership_utils.dart` (`MembershipUtils`: `endDateFor`, `isCurrentlyValid`, `remainingDays`, `remainingLabel`, `isExpiringSoon`, `renewalStartDate`, `overlaps`, `remainingFreezeDays`, `resumeResult`, `isFreezeExhausted`, `currentMembership`, `latestExpired`, `displayStatus`; `MemberDisplayStatus`). `test/unit/membership/membership_utils_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 16 test: AC-6.1 – AC-6.6). |
| **Tasarım notları** | Bütün işlevler saftır: Firebase'e ve arayüze dokunmaz, "şimdi" değerini parametre alır; bu yüzden testte istenen tarih verilerek denenebilir. Gün hesapları saat farkıyla değil takvim günüyle yapılır. Geçerlilik yalnızca `status` alanına bakmaz (FR-MBR-13): durumu `active` olup bitişi geçmiş üyelik geçerli sayılmaz. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/membership.md`: (1) BR-MBR-08'e açıklık getirildi — kalan gün bitiş gününde 1, bitiş geçtiyse 0; metin `docs/05` Bölüm 10'daki gibi "Bugün bitiyor" / "{n} gün önce bitti" (iki doküman ayrı ayrı okununca çelişiyordu). (2) "Durum etiketi" paragrafı eklendi: beş durumun hangi sırayla belirlendiği ve ileri tarihli üyeliğin nasıl gösterildiği yazılı değildi. (3) S32 artık `expired` üyelikleri de okur; yalnızca `active` ve `frozen` okununca süresi dolmuş üye "Üyeliği yok"tan ayırt edilemiyor, TC-MBR-15 sağlanamıyordu. (4) S14: bitiş günü bandı "Üyeliğiniz bugün bitiyor." `docs/prompts/06-membership.md`: P-6.1 ve P-6.3 metinleri buna göre güncellendi. |

### G-046 — Paketler (P-6.2)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-6.2 (`docs/prompts/06-membership.md`) |
| **Verilen komut** | Küme 06, sıradaki prompt. |
| **Çıktı** | `lib/repositories/membership_package_repository.dart`; `lib/providers/membership/package_providers.dart`; `lib/screens/gym/packages_screen.dart` (S31 ve paket alt sayfası); `lib/core/utils/membership_utils.dart` içine `MembershipValidators`; S12 Salon detayının paket bölümü bu repository'ye bağlandı. Testler: `test/unit/membership/membership_package_repository_test.dart`, `test/widget/membership/packages_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test, AC-6.7). |
| **Tasarım notları** | Paket silinmez, pasifleştirilir (BR-MBR-01); repository'de silme işlevi yoktur, Security Rules da silmeye izin vermez. Aynı salonda aynı adla iki etkin paket olamaz (BR-MBR-02); ad karşılaştırması büyük-küçük harfe bakmaz. Kayıt hatası alt sayfanın içinde gösterilir; arkadaki ekranın bildirimi alt sayfanın arkasında kalırdı. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/membership.md` Bölüm 6: paket adının uzunluk mesajı eklendi ("Paket adı 2 ile 40 karakter arasında olmalıdır."). `docs/modules/gym-management.md` S12: etkin paket yokken gösterilen metin yazıldı. |

### G-047 — Üyeler listesi (P-6.3)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-6.3 (`docs/prompts/06-membership.md`) |
| **Verilen komut** | Küme 06, sıradaki prompt. |
| **Çıktı** | `lib/repositories/membership_repository.dart` (`watchGymMemberships`, `watchMemberHistory`, `expireEnded`, `resumeExhausted`); `user_repository.dart` içine `watchGymMembers`; `membership_utils.dart` içine `MemberFilter`, `MemberRow`, `MemberRows`; `lib/providers/membership/members_providers.dart`; `lib/screens/gym/members_screen.dart` (S32). Testler: `test/unit/membership/membership_repository_test.dart`, `member_rows_test.dart`, `membership_test_data.dart` (ortak veri), `test/widget/membership/members_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 12 test: AC-6.14 için 6, AC-6.16 için 6). |
| **Tasarım notları** | Üyenin durumu sunucuda saklanmaz; salonun üyelik kayıtları üyelerle istemcide eşleştirilir ve `displayStatus` ile hesaplanır. Ekran açılınca iki toplu güncelleme arka planda çalışır: önce dondurma hakkı dolan üyelikler devam ettirilir (BR-MBR-11), sonra bitişi geçenler `expired` yapılır (BR-MBR-13). Toplu yazmalar 450 işlemlik parçalara bölünür. Güncelleme başarısız olsa bile liste doğru görünür, çünkü durum `status` alanına değil tarihlere bakılarak belirlenir (FR-MBR-13). |
| **Karşılaşılan sorun** | İlk çalıştırmada iki ekran testi düştü. (1) Süzgeç çipleri yatay kaydırıldığı için test ekran dışındaki çipe dokunamıyordu; test, dokunmadan önce çipi görünür yapacak biçimde düzeltildi. (2) Toplu güncelleme testte tamamlanmıyordu. Araştırıldı: provider salon kaydını `Stream.first` ile okuyordu ve bu çağrı testin sahte saatinde bitmiyordu; teste gerçek zaman tanınınca tamamlandığı görüldü, yani uygulamada hata yoktu. Provider yine de, zaten açık olan salon akışını (`currentGymProvider`) kullanacak biçimde sadeleştirildi; böylece fazladan okuma da yapılmıyor. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/membership.md` S32: "Etkin" süzgecinin yakında bitecek üyelikleri de kapsadığı yazıldı. |

### G-048 — Üyelik verme ve yenileme (P-6.4)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-6.4 (`docs/prompts/06-membership.md`) |
| **Verilen komut** | Küme 06, sıradaki prompt. |
| **Çıktı** | `membership_repository.dart` içine `grantMembership`; `membership_utils.dart` içine `renewalBase`, `isAllowedStartDate`, ödeme doğrulayıcıları; `lib/providers/membership/membership_actions_controller.dart`; `members_providers.dart` içine üye, üyelik geçmişi ve form verisi provider'ları; `lib/screens/gym/membership_form_screen.dart` (S34). Testler: `test/unit/membership/membership_grant_test.dart`, `test/widget/membership/membership_form_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 12 test: AC-6.6, AC-6.7, AC-6.8, AC-6.9, AC-6.10). |
| **Tasarım notları** | Üyelik verme tek toplu yazmadır (BR-MBR-14): üyelik, isteğe bağlı ödeme, bildirim ve işlem kaydı ya birlikte yazılır ya hiç yazılmaz. Üyelik, paketin adını, süresini ve fiyatını kopyalar; paket sonradan değişse de satılmış üyelik etkilenmez. Yazmadan önce üyenin üyelikleri okunup tarih çakışması denetlenir (BR-MBR-05). Yenilemede başlangıcı kullanıcı seçmez; repository hesaplar (BR-MBR-06). Ekran repository'ye doğrudan bağlanmaz; ödeme bilgisini denetleyici derler. |
| **Karşılaşılan sorun** | Bir form testi ilk çalıştırmada düştü: test, ödeme yöntemi listesini yanlış türle arıyordu. Uygulama kodunda değişiklik gerekmedi; test düzeltildi. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/membership.md`: BR-MBR-06'ya iki açıklık (ileri tarihli üyeliği olan üyede bitişi en geç olan üyelik esas alınır; yenilemede 30 gün sınırı uygulanmaz — yoksa uzun süreli üyelik yenilenemezdi); Bölüm 9'a "Bu paket artık satışta değil." hatası. `docs/prompts/06-membership.md`: AC-6.10'un doğrulama türü "birim testi, elle" oldu. |

### G-049 — Üye detayı: dondurma, iptal, hatırlatma (P-6.5)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-6.5 (`docs/prompts/06-membership.md`) |
| **Verilen komut** | Küme 06, sıradaki prompt. |
| **Çıktı** | `membership_repository.dart` içine `freeze`, `resume`, `cancel`, `sendReminder`; `membership_actions_controller.dart` içine aynı işlemler; `membership_utils.dart` içine `cancelReason` doğrulayıcısı; `lib/screens/gym/member_detail_screen.dart` (S33: üst bölüm, üyelik kartı, duruma göre işlemler, geçmiş üyelikler, "Antrenör yap"). Testler: `test/unit/membership/membership_actions_test.dart`, `test/widget/membership/member_detail_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 15 test: AC-6.4, AC-6.11, AC-6.12, AC-6.15). |
| **Tasarım notları** | Her işlem, ekrandaki kopyaya değil üyeliğin o anda okunan güncel kaydına göre karar verir; böylece iki cihazdan aynı anda yapılan işlem ya da art arda basılan "Hatırlat" gözden kaçmaz. Dondurma, devam ettirme ve iptal üyeye bildirim ve işlem kaydıyla aynı toplu yazmadadır (BR-MBR-20); hatırlatma yalnızca bildirim ve `lastReminderAt` yazar (BR-MBR-17). İşlem düğmeleri üyeliğin durumuna göre gösterilir ve `membership.manage` yetkisine bağlıdır. "Son girişler" bölümü P-7.2'de, ödemeler P-6.6'da bağlanacak. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/membership.md` Bölüm 9: üç hata durumu ve mesajı eklendi (dondurulmamış üyeliği devam ettirme, sona ermiş üyeliği iptal, zamanı gelmemiş hatırlatma). |

### G-050 — Ödemeler (P-6.6)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-6.6 (`docs/prompts/06-membership.md`) |
| **Verilen komut** | Küme 06, sıradaki prompt. |
| **Çıktı** | `lib/repositories/payment_repository.dart` (`watchMemberPayments`, `fetchGymPayments`, `addPayment`, `voidPayment`); `lib/providers/membership/payment_providers.dart`; `lib/screens/gym/member_payments_section.dart` (S33'ün Ödemeler bölümü, "Ödeme ekle" alt sayfası, `PaymentTile`); `member_detail_screen.dart` bölümü bağladı. Testler: `test/unit/membership/payment_repository_test.dart`, `test/widget/membership/member_payments_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 9 test, AC-6.13). Bir test, iptalde değişen alanların yalnızca `status`, `voidReason` ve `voidedAt` olduğunu kayıt karşılaştırarak doğrular. |
| **Tasarım notları** | Ödeme silinmez ve tutarı değişmez (BR-MBR-16): repository'de silme ve tutar güncelleme işlevi yoktur; iptal yalnızca üç alanı yazar, çünkü Security Rules başka alanın değişmesine izin vermez (bu yüzden iptalde `updatedAt` da yazılmaz). İptal, `payment.voided` işlem kaydıyla aynı toplu yazmadadır. Ödemeler bölümü yalnızca `payment.manage` yetkisi olana görünür. Ödeme bölümü, üye detayı dosyası büyümesin diye ayrı dosyaya yazıldı. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/membership.md` Bölüm 9: "Bu ödeme zaten iptal edilmiş." hatası. `docs/prompts/06-membership.md`: AC-6.13'ün doğrulama türü "birim testi, widget testi, elle" oldu. |

### G-051 — Üyeliğim (P-6.7)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-6.7 (`docs/prompts/06-membership.md`) |
| **Verilen komut** | Küme 06'nın son promptu. |
| **Çıktı** | `membership_repository.dart` içine `watchOwnMemberships`; `lib/providers/membership/my_membership_providers.dart`; `lib/screens/member/membership_screen.dart` (S14: halka göstergeli üyelik kartı, uyarı bandı, geçmiş üyelikler, ödemeler). `test/widget/membership/membership_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 6 test: AC-6.17 için 5, AC-6.3 için 1). `cd firestore-tests && npm test`: 56 kural testinin tamamı geçti; AC-6.18'deki RT-06, RT-07, RT-08, RT-25 bunların arasındadır. |
| **Tasarım notları** | Üyenin sorguları yalnızca kendi kimliğiyle yapılır; Security Rules ona başkasının üyeliğini ve ödemesini okutmaz. Geçerlilik `membership_utils` ile tarihlere bakılarak belirlenir: durumu `active` kalmış ama bitişi geçmiş üyelik etkin gösterilmez (FR-MBR-13). Üye ödemeyi yalnızca görür; iptal düğmesi yoktur. Ödeme satırı ve durum etiketi salon yöneticisinin ekranındaki bileşenlerle ortaktır. |
| **Elle doğrulanacaklar** | AC-6.10, AC-6.12, AC-6.13 ve AC-6.17 "elle" de işaretlidir; gerçek cihazda ve gerçek Firebase projesinde denenmesi öğrenciye bırakıldı. |
| **Sonuç** | Küme 06'nın yedi promptu tamamlandı. |
| **Doküman değişikliği** | `docs/modules/membership.md` S14: henüz başlamamış üyelik için bilgi metni. `docs/prompts/06-membership.md`: AC-6.17'nin doğrulama türü "widget testi, elle" oldu. `docs/prompts/README.md` Bölüm 5: küme 06 satırı gerçek dosya adlarıyla güncellendi. |

### G-052 — Uygulama akışlarının kural testleri (P-2.10, olumlu senaryolar)

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Doğrulama |
| **Prompt** | P-2.10 (`docs/prompts/02-database-implementation.md`) — "her rol için izinli işlemlerden olumlu senaryolar"; AC-5.14 ve AC-6.18 |
| **Verilen komut** | Öğrencinin "bugünü de hallet, bir şey gerekirse söylersin" talimatı kapsamında, küme 05 ve 06 bittikten sonra yapay zekâ aracının önerdiği ek doğrulama. |
| **Neden gerekti** | Flutter testlerinde kullanılan sahte veritabanı (`fake_cloud_firestore`) Security Rules uygulamaz. Bu yüzden 373 Flutter testi geçse bile, uygulamanın gönderdiği bir kayıt gerçek Firebase'de kural tarafından reddedilebilirdi ve bu ancak elle denemede ortaya çıkardı. |
| **Çıktı** | `firestore-tests/tests/05-app-flows.test.js`: repository'lerin gönderdiği kayıt ve sorguları aynı alanlarla emülatöre gönderen 11 test — üyelik verme toplu yazması; dondurma, devam ettirme, iptal, hatırlatma; süresi dolanların toplu güncellenmesi; ödeme ekleme ve iptali; üyeler, üye detayı ve Üyeliğim ekranlarının sorguları; paket ekleme ve güncelleme; salon ayarları; salon listesi ve salona katılma; salonların askıya alınması. |
| **Doğrulama** | `cd firestore-tests && npm test`: 67 testin tamamı geçti (56 eski + 11 yeni). Uygulama kodunda ya da `firestore.rules` içinde düzeltme gerekmedi. Bir test, ödeme iptaline `updatedAt` eklenirse kuralın reddettiğini de gösterir; repository bu yüzden o alanı yazmaz. `flutter analyze`: 0 sorun; `flutter test`: tüm testler geçti. |
| **Sınır** | Emülatör bileşik dizin istemez; sorguların gerçek projede çalışması için `firestore.indexes.json` içindeki 33 dizinin yüklenmiş olması gerekir. Bu kayıt yazılırken P-4.4'teki kural değişikliği ve yeni dizinler gerçek projeye henüz yüklenmemiştir. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/05-gym-management.md` AC-5.14 ve `docs/prompts/06-membership.md` AC-6.18: olumlu senaryo testleri kabul kriterine eklendi. |

### G-053 — Kuralların ve dizinlerin yeniden yüklenmesi

| | |
|---|---|
| **Tarih** | 2026-12-30 |
| **Aşama** | Yükleme |
| **Prompt** | P-2.8, P-2.9 çıktıları (`firestore.rules`, `firestore.indexes.json`) |
| **Verilen komut** | "chrome açık firebase yükle bi bende artık kullanmaya başlayayım" |
| **Yapılan** | `firebase deploy --only firestore --project yenifit-4b11b` çalıştırıldı. Kurallar derlendi ve yayına alındı; dizinler yüklendi. |
| **Neden gerekti** | 29 Aralık'taki yüklemeden sonra iki şey değişmişti: P-4.4'te platform yöneticisine `appointments` ve `trainer_clients` için verilen sınırlı erişim (kural değişikliği) ve iki yeni dizin (`appointments: gymId, trainerId, startAt`; `gyms: status, nameLower`). Yükleme yapılmadan şehir seçmeden salon listesi ve platform yöneticisinin antrenör çıkarması gerçek projede çalışmazdı. |
| **Doğrulama** | `firebase firestore:indexes --project yenifit-4b11b` çıktısı `firestore.indexes.json` ile karşılaştırıldı: projede 33 dizin var, dosyadakilerle birebir aynı, eksik ya da fazla yok. Yükleme anında iki yeni dizin "oluşturuluyor" durumundaydı; diğer 31'i hazırdı. Yüklenen kurallar, emülatörde 67 testi geçen dosyanın aynısıdır. |
| **Dokunulmayanlar** | Aynı hesaptaki diğer Firebase projelerine (`ilanguard`, `ilka-cf89a`) hiçbir şey yüklenmedi; komutta proje açıkça belirtildi. |
| **Sonuç** | Gerçek proje, depodaki kurallar ve dizinlerle aynı durumda. |

### G-054 — QR ve giriş değerlendirme mantığı (P-7.1)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-7.1 (`docs/prompts/07-check-in.md`) |
| **Verilen komut** | "bugünü de hallet kankam" — plandaki bugünkü iş küme 07 ve 08; küme 07'nin ilk promptu. |
| **Çıktı** | `lib/core/utils/visit_utils.dart` (`VisitUtils`: `buildQrContent`, `parseQrContent`, `evaluateVisit`, `rejectionReason`, `occupancyLevel`, `stayText`; `VisitDecision` ve üç alt türü; `OccupancyLevel`). `test/unit/visit/visit_utils_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test: AC-7.1 – AC-7.6). |
| **Tasarım notları** | Kararı veren işlev saftır: üyeyi, görevlinin salonunu, üyelikleri ve açık kaydı alır; "giriş", "çıkış" ya da "ret" döndürür, veritabanına dokunmaz. Sonuç üç türden biridir (sealed class); ekran hangisi olduğunu atlamadan ele almak zorundadır. Açık kaydı olan üyede üyelik aranmaz; içerideki üye üyeliği bitse de çıkış yapabilir (BR-VIS-03). Doluluk oranı kesirli sayı hatası olmasın diye tam sayılarla karşılaştırılır. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/05` Bölüm 10: kalış süresinin biçimi eklendi ("1 sa 25 dk", "45 dk"). |

### G-055 — Giriş-çıkış deposu (P-7.2)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-7.2 (`docs/prompts/07-check-in.md`) |
| **Verilen komut** | Küme 07, sıradaki prompt. |
| **Çıktı** | `lib/repositories/gym_visit_repository.dart` (`checkIn`, `checkOut`, `watchOpenVisits`, `watchVisitsSince`, `fetchOpenVisit`, `watchOwnVisits`, `watchRecentMemberVisits`, `countOpenVisits`, `reconcileOccupancy`); `lib/providers/visit/visit_providers.dart`; `lib/screens/gym/visit_tile.dart` (kayıt satırı); `member_detail_screen.dart` içine "Son girişler" bölümü. Testler: `test/unit/visit/gym_visit_repository_test.dart`, `test/widget/visit/member_recent_visits_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 9 test, AC-7.7). |
| **Tasarım notları** | Giriş, kayıt ile doluluk sayacının artırılmasını tek toplu yazmada yapar; çıkış da aynı biçimde azaltır (BR-VIS-05). Sayaç istemcide hesaplanmaz, sunucuya "bir artır" komutu gönderilir (`FieldValue.increment`); iki cihaz aynı anda giriş yapsa da sayı doğru kalır. Çıkışta sayaç sıfırsa azaltılmaz. Giriş kaydında `checkOutAt` açıkça null yazılır; "içeridekiler" sorgusu bu alanı null olan kayıtları arar. Salon kaydında yalnızca `currentOccupancy` yazılır; kural, giriş-çıkış yetkisiyle başka alanın değişmesine izin vermez. Üye detayındaki son girişler salonla sınırlı sorgulanır, sıralama istemcide yapılır; böylece yeni dizin gerekmedi. |
| **Otomatik testle doğrulanamayan** | Kuralların girişi reddetmesi hâlinde mesajın çevrilmesi: çeviri işlevi (`checkInDenied`) test edildi, ama sahte veritabanı kural uygulamadığı için reddin kendisi Flutter testinde üretilemiyor. Reddin gerçekleştiği, emülatördeki RT-09 kural testiyle doğrulanır. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/check-in.md` Bölüm 9: iki hata durumu ve mesajı eklendi ("Üyeliği geçerli değil.", "Bu üyenin çıkışı zaten yapılmış."). |

### G-056 — QR kodum ve giriş geçmişi (P-7.3)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-7.3 (`docs/prompts/07-check-in.md`) |
| **Verilen komut** | Küme 07, sıradaki prompt. |
| **Çıktı** | `lib/screens/member/qr_screen.dart` (S15: ad, QR kod, üyelik durumu ve uyarı bandı, sayfalı giriş geçmişi); `visit_providers.dart` içine `myVisitsProvider`. `test/widget/visit/qr_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 3 test, AC-7.14). |
| **Tasarım notları** | QR kod yalnızca `yenifit:member:{uid}` metnini taşır; ad, e-posta gibi kişisel bilgi içermez (BR-VIS-01). Kod koyu temada da okunabilsin diye her zaman beyaz zemin üzerine siyah çizilir. Uyarı bandı "geçerli üyelik" tanımına bakar (BR-MBR-07): dondurulmuş ya da henüz başlamamış üyelikte de görünür, çünkü o üye girişte reddedilecektir. Geçmiş 20'şer kayıt okunur; "Daha fazla göster" sınırı büyütür. |
| **Karşılaşılan sorun** | Bir test ilk çalıştırmada düştü: "Daha fazla göster" düğmesi test ekranının görünen alanının altında kaldığı için dokunuş ıskalıyordu; test, dokunmadan önce düğmeyi görünür yapacak biçimde düzeltildi. Ayrıca ilk yazdığım QR denetimi içeriği doğrulamıyordu (yalnızca bileşenin varlığına bakıyordu); kodun hangi içerikle çizildiğini doğrulayan denetimle değiştirildi. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/07-check-in.md`: S15 için AC-7.14 eklendi (kümede bu ekranı doğrulayan kriter yoktu). |

### G-057 — Giriş-çıkış ekranı (P-7.4)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-7.4 (`docs/prompts/07-check-in.md`) |
| **Verilen komut** | Küme 07'nin son zorunlu promptu (P-7.5 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `lib/providers/visit/check_in_controller.dart` (işlem denetleyicisi, içeridekiler ve bugün akışları, sayaç eşitleme); `lib/screens/gym/check_in_screen.dart` (S35: doluluk kartı, dört sekme, sonuç kartı); `lib/screens/gym/qr_scanner_view.dart` (kamera görünümü); `visit_utils.dart` içine `ScanDebouncer`; `user_repository.dart` içine `fetchUser`; `membership_repository.dart` içine `fetchMemberMemberships`. Testler: `test/unit/visit/scan_debouncer_test.dart`, `test/widget/visit/check_in_screen_test.dart`; `firestore-tests/tests/05-app-flows.test.js` içine küme 07'nin üç olumlu senaryosu. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 11 test: AC-7.3 – AC-7.6, AC-7.8 – AC-7.10, AC-7.12). `cd firestore-tests && npm test`: 70 kural testinin tamamı geçti; AC-7.13'teki senaryolar (RT-06, RT-09, üyenin kendi adına giriş açması, çıkışta `memberId` değiştirme) küme 02'de yazılmış testlerdedir, giriş-çıkışın gerçek yazma ve sorguları da üç yeni testle emülatörde doğrulandı. |
| **Gerçek kamerayla denenmeyen** | Ekran testleri kamera yerine sahte bir okuyucu kullanır: testte "kod okundu" olayı düğmeyle üretilir. `mobile_scanner` paketinin gerçek kamerayla okuması, kamera izni penceresi ve sanal cihazdaki kamera davranışı otomatik testle doğrulanmadı; AC-7.11 ve AC-7.12'nin gerçek cihaz kısmı öğrenciye bırakıldı. Sanal cihazda kamera yoksa QR senaryoları "Elle" sekmesiyle denenir. |
| **Tasarım notları** | QR ve elle işlem aynı akıştan geçer: üye bulunur, üyelikleri ve açık kaydı okunur, karar saf işlevle verilir (`evaluateVisit`), sonra repository yazar; fark yalnızca kayda yazılan yöntemdir (BR-VIS-08). Aynı kod 5 saniye içinde yeniden okunursa yok sayılır (BR-VIS-07). Kamera bileşeni yalnızca "QR Okut" sekmesi görünürken ağaçtadır; sekmeden çıkınca kamera kapanır. Başka salonun üyesi Security Rules gereği okunamaz; uygulama bunu "Bu kullanıcı salonunuzun üyesi değil." olarak gösterir ve adını göstermez. Kamera görünümü bir provider üzerinden alınır; bu sayede test gerçek kameraya ihtiyaç duymaz. |
| **Sonuç** | Küme 07'nin dört zorunlu promptu tamamlandı. |
| **Doküman değişikliği** | `docs/modules/check-in.md` Bölüm 9: kameranın izin dışı bir nedenle açılamaması durumu. `docs/prompts/07-check-in.md`: AC-7.3 – AC-7.6, AC-7.8 – AC-7.10 ve AC-7.12'nin doğrulama türleri genişletildi; AC-7.13'e olumlu senaryolar eklendi. `docs/prompts/README.md` Bölüm 5: küme 07 satırı gerçek dosya adlarıyla güncellendi. |

### G-058 — Randevu saat hesapları (P-8.1)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-8.1 (`docs/prompts/08-trainer-appointment.md`) |
| **Verilen komut** | "bugünü de hallet kankam" — küme 08'in ilk promptu. |
| **Çıktı** | `lib/core/utils/slot_utils.dart` (`SlotUtils`: `generateSlots`, `slotKeyFor`, `isWithinBookingWindow`, `overlapsAvailability`, `canMemberCancel`, `canMarkOutcome`, `allowedTransitions`, `isOpen`; `TimeSlot`, `AppointmentActor`). `test/unit/appointment/slot_utils_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 12 test: AC-8.1 – AC-8.6). |
| **Tasarım notları** | Boş saatler veritabanında saklanmaz; antrenörün haftalık müsaitliğinden ve salonun ders süresinden her seferinde hesaplanır, dolu saatler (kilit kayıtları) çıkarılır. Saat anahtarı başlangıcın UTC karşılığından üretilir; böylece aynı an, telefonun saat dilimi ne olursa olsun aynı kilit kimliğine denk gelir (BR-APT-05). Durum geçişleri tek bir işlevde toplanır (`allowedTransitions`); ekranlar yalnızca bu işlevin izin verdiği düğmeleri gösterecek. İptal süresinde sınır değeri, Security Rules'taki koşulla aynıdır: süre kesinlikle fazla olmalı. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-059 — Antrenör profili ve müsaitlik (P-8.2)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-8.2 (`docs/prompts/08-trainer-appointment.md`) |
| **Verilen komut** | Küme 08, sıradaki prompt. |
| **Çıktı** | `trainer_profile_repository.dart` içine `watchProfile`, `updateOwnProfile`; `lib/repositories/trainer_availability_repository.dart`; `lib/providers/appointment/availability_providers.dart`; `slot_utils.dart` içine `AppointmentValidators`; `lib/screens/common/trainer_profile_section.dart` (S05'in antrenör bölümü; `profile_screen.dart` bağladı); `lib/screens/trainer/availability_screen.dart` (S23). Testler: `test/unit/appointment/availability_test.dart`, `appointment_test_data.dart` (ortak veri), `test/widget/appointment/availability_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 11 test: AC-8.4, AC-8.17). |
| **Tasarım notları** | Antrenör kendi profilinde yalnızca dört tanıtım alanını yazar; salonunu ya da etkinliğini değiştiremez, Security Rules da buna izin vermez. Profil bölümü rol karşılaştırmasıyla değil `trainer_profile.manage_own` yetkisiyle gösterilir. Müsaitlik aralığı kaydedilmeden önce saf bir işlevle doğrulanır: bitiş başlangıçtan sonra olmalı, aralık en az bir ders süresi kadar uzun olmalı, aynı gündeki başka aralıkla çakışmamalı (BR-APT-01). Aralık silinince alınmış randevular etkilenmez; yalnızca yeni boş saat üretilmez. Müsaitlik sorgusu salonla da sınırlanır ve sıralama istemcide yapılır; kural, sorgunun salonu belirtmesini ister. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/08-trainer-appointment.md`: AC-8.17 eklendi (kümede antrenör profilini ve S23'ü doğrulayan kriter yoktu). |

### G-060 — Antrenör listesi ve detayı (P-8.3)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-8.3 (`docs/prompts/08-trainer-appointment.md`) |
| **Verilen komut** | Küme 08, sıradaki prompt. |
| **Çıktı** | `lib/repositories/appointment_repository.dart` (`watchTakenSlotKeys`); `slot_utils.dart` içine `TrainerFilters`; `date_utils.dart` içine `dayChip`, `dayTime`; `lib/providers/appointment/trainer_browse_providers.dart`; `lib/screens/member/trainers_screen.dart` (S16), `trainer_detail_screen.dart` (S17: profil, 14 günlük gün seçici, boş saatler). Testler: `test/unit/appointment/trainer_browse_test.dart`, `test/widget/appointment/trainer_browse_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test: AC-8.2, AC-8.12, AC-8.18). |
| **Tasarım notları** | Üyeler antrenörün `users` kaydını okuyamaz; ad ve tanıtım bilgileri `trainer_profiles` kaydından gelir. Boş saatler ekranda hesaplanır: antrenörün müsaitliği ve salonun ders süresiyle dilimler üretilir, o günün kilit kayıtları çıkarılır. Dolu saatler canlı dinlenir; başka bir üye saati alınca düğme kendiliğinden kaybolur. Müsaitlik ve dolu saatler gelmeden saat gösterilmez; dolu bir saat boş görünmemelidir. Arama ve uzmanlık süzgeci istemcide uygulanır (salonun antrenör listesi küçüktür). Saat düğmeleri bu promptta yalnızca gösterilir; randevu isteme P-8.4'te bağlanacak. |
| **Dizin değişikliği** | `appointment_slots` dizini `trainerId, startAt` iken `gymId, trainerId, startAt` oldu. Eski dizin hiçbir sorguda kullanılamıyordu: Security Rules sorgunun salonu da belirtmesini ister, salon eklenince de eski dizin yetmez. Toplam dizin sayısı 33 olarak kaldı. Yeni dizin gerçek projeye henüz yüklenmedi; yüklenene kadar S17'de saatler gerçek cihazda görünmez. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/04` Bölüm 7: yukarıdaki dizin. `docs/05` Bölüm 10: gün seçici ve gün-saat biçimleri. `docs/prompts/08-trainer-appointment.md`: AC-8.18 eklendi; AC-8.12'nin doğrulama türü "widget testi, elle" oldu. |

### G-061 — Randevu talebi ve çift randevu kilidi (P-8.4)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-8.4 (`docs/prompts/08-trainer-appointment.md`) |
| **Verilen komut** | Küme 08, sıradaki prompt. |
| **Çıktı** | `appointment_repository.dart` içine `requestAppointment`; `lib/providers/appointment/appointment_request_controller.dart`; `trainer_detail_screen.dart` içine onay alt sayfası (`BookingConfirmSheet`). Testler: `test/unit/appointment/appointment_request_test.dart`, `test/widget/appointment/booking_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test: AC-8.7, AC-8.8). |
| **Tasarım notları** | Talep tek toplu yazmadır: randevu (`pending`), saatin kilit kaydı ve antrenöre bildirim (BR-APT-06). Kilidin kimliği `{trainerId}_{slotKey}`'dir ve kural kilidin güncellenmesine izin vermez; bu yüzden aynı saate ikinci talep gelirse toplu yazmanın tamamı reddedilir (K-10). Uygulama yalnızca ekrandaki boş saat listesine güvenmez: yazmadan önce kilidi sorgular, yazma kurallarca reddedilirse kilidi yeniden sorgulayıp "Bu saat az önce doldu…" mesajını verir. Kilit, kimliğiyle değil sorguyla aranır; kilit yokken kimlikle okumayı kural reddeder. Talepten önce BR-APT-03 ve BR-APT-04 denetlenir. |
| **Otomatik testle doğrulanamayan** | İki üyenin aynı anda istemesi (AC-8.9) gerçek kurallar gerektirir; sahte veritabanı ikinci yazmayı reddetmez. Flutter testi, kilit varken ikinci talebin reddedildiğini doğrular; aynı andaki yarışı küme 02'deki RT kural testi (kilidin üzerine yazılamaması) ve öğrencinin iki cihazla yapacağı deneme doğrular. |
| **Karşılaşılan sorun** | Bir ekran testi yerleşim hatasıyla düştü: S17'nin başlığında "Yeni öğrenci almıyor" etiketi adla aynı satırdaydı ve dar ekranda taşıyordu. Etiket adın altına alındı (uygulama kodu düzeltildi). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/trainer-appointment.md` Bölüm 9: üç hata durumu ve mesajı (geçmiş ya da aralık dışı saat, kapalı PT modülü, başka salonun ya da çıkarılmış antrenör). |

### G-062 — Antrenörün randevuları (P-8.5)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-8.5 (`docs/prompts/08-trainer-appointment.md`) |
| **Verilen komut** | Küme 08, sıradaki prompt. |
| **Çıktı** | `appointment_repository.dart` içine `watchTrainerAppointments`, `approve`, `reject`, `cancelByTrainer`, `markCompleted`, `markNoShow`, `rejectExpiredRequests`; `slot_utils.dart` içine `trainerAgenda`; `lib/providers/appointment/trainer_appointments_providers.dart`; `lib/screens/common/appointment_tile.dart` (ortak randevu satırı); `lib/screens/trainer/appointments_screen.dart` (S24). Testler: `test/unit/appointment/trainer_actions_test.dart`, `test/widget/appointment/trainer_appointments_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 13 test: AC-8.10, AC-8.11, AC-8.14). |
| **Tasarım notları** | Her işlem randevunun güncel kaydını okuyup durum şemasına (`allowedTransitions`) göre karar verir; üye bu arada iptal ettiyse antrenör "Bu randevunun durumu değişti." mesajını görür. Onay tek toplu yazmadır: randevu, öğrenci ilişkisi (yoksa oluşturulur, sonlanmışsa yeniden etkinleşir) ve bildirim (BR-APT-07). Ret ve iptalde kilit kaydı silinir, saat yeniden boşalır; tamamlandı ve gelmedide kilit durur (BR-APT-08, BR-APT-09, BR-APT-11). Ekranda yalnızca o anda yapılabilecek işlemlerin düğmeleri gösterilir. Öğrenci ilişkisi kimliğiyle değil sorguyla aranır; kayıt yokken kimlikle okumayı kural reddeder. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/trainer-appointment.md` Bölüm 9: "Bu randevunun durumu değişti." hatası. `docs/prompts/08-trainer-appointment.md`: AC-8.14'ün doğrulama türü "birim testi, widget testi, elle" oldu. |

### G-063 — Üyenin randevuları (P-8.6)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-8.6 (`docs/prompts/08-trainer-appointment.md`) |
| **Verilen komut** | Küme 08, sıradaki prompt. |
| **Çıktı** | `appointment_repository.dart` içine `watchMemberAppointments`, `cancelByMember`; `slot_utils.dart` içine `memberAgenda`; `lib/providers/appointment/member_appointments_providers.dart`; `lib/screens/member/appointments_screen.dart` (S18). Testler: `test/unit/appointment/member_cancel_test.dart`, `test/widget/appointment/member_appointments_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test: AC-8.11, AC-8.13). |
| **Tasarım notları** | Üyenin iptali tek toplu yazmadır: randevu `cancelled` olur, kilit silinir, antrenöre bildirim gider; neden isteğe bağlıdır (BR-APT-09). İptal süresi iki yerde denetlenir: ekran, süre geçmişse düğme yerine "İptal süresi doldu" notunu gösterir; repository de yazmadan önce denetler; aynı koşul Security Rules'tadır (BR-APT-10). Süre salon ayarından okunur. Randevu satırı antrenörün ekranındakiyle aynı bileşendir. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/08-trainer-appointment.md`: AC-8.13'ün doğrulama türü "birim testi, widget testi, elle" oldu. |

### G-064 — Öğrenciler (P-8.7)

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-8.7 (`docs/prompts/08-trainer-appointment.md`) |
| **Verilen komut** | Küme 08'in son zorunlu promptu (P-8.8 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `lib/repositories/trainer_client_repository.dart` (`watchTrainerClients`, `watchGymTrainerClients`, `watchLink`, `assignClient`, `endRelationship`); `appointment_repository.dart` içine `watchAppointmentsBetween`; `slot_utils.dart` içine `TrainerFilters.clients`; `lib/providers/appointment/client_providers.dart`; `lib/screens/trainer/clients_screen.dart` (S25), `client_detail_screen.dart` (S26 çerçevesi ve Randevular sekmesi); `lib/screens/gym/trainers_screen.dart` içine öğrenciler, "Öğrenci ata" ve "İlişkiyi sonlandır" (S36). Testler: `test/unit/appointment/trainer_client_repository_test.dart`, `test/widget/appointment/clients_test.dart`; `firestore-tests/tests/05-app-flows.test.js` içine küme 08'in yedi olumlu senaryosu. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 10 test, AC-8.15). `cd firestore-tests && npm test`: 77 kural testinin tamamı geçti; AC-8.16'daki RT-10 – RT-15 ve RT-18 küme 02'de yazılmış testlerdedir, küme 08'in gerçek yazma ve sorguları da yedi yeni testle emülatörde doğrulandı. Bu testlerden biri, aynı saate ikinci randevu talebinin kurallarca reddedildiğini; bir diğeri, kilit yokken kimlikle okumanın reddedildiğini (uygulamanın neden sorguyla aradığını) gösterir. |
| **Dokümanla çelişki ve çözümü** | Modül dokümanı S26'nın üst bölümünde öğrencinin telefonunu gösteriyordu; ama `docs/06`'ya göre antrenörün üyelerin `users` kaydını okuma yetkisi (`user.read_gym`) yok ve telefon yalnızca o kayıtta duruyor. İki yol vardı: okuma yetkisini genişletmek ya da telefonu ekrandan çıkarmak. `users` kaydında e-posta, doğum tarihi ve boy gibi alanlar da bulunduğu için yetki genişletilmedi; telefon ekrandan çıkarıldı ve doküman buna göre düzeltildi. Karar öğrenciye raporlandı; istenirse ayrı bir promptla, yalnızca telefonu açan dar bir çözüm yazılabilir. **Düzeltme (1 Ocak 2027, G-066): bu tespit yanlıştı; çelişki yoktu. Antrenörün varsayılan yetkileri arasında `user.read_gym` vardır (`docs/06`, Bölüm 4.2). Telefon geri eklendi.** |
| **Yapılmayan** | BR-APT-13 üyenin de ilişkiyi sonlandırabileceğini söyler ve kurallar buna izin verir; ama hiçbir ekran ve prompt bu işlemi tanımlamıyor. Ekran eklenmedi (dokümanda olmayan ekran eklenmez); öğrenciye bildirildi. S26'nın Program, Takviye ve Ölçümler sekmeleri kendi kümelerinde (09 – 11) yazılacak; şimdilik yer tutucu gösterir. |
| **Tasarım notları** | İlişki kaydı silinmez; durumu `ended` olur. Security Rules, antrenörün bir üyenin programına, takviye planına ve ölçümlerine erişimini bu kaydın durumuna bakarak verir; ilişki sonlanınca erişim kendiliğinden kapanır (BR-APT-13). İlişki, kimliğiyle değil sorguyla aranır; kayıt yokken kimlikle okumayı kural reddeder. |
| **Sonuç** | Küme 08'in yedi zorunlu promptu tamamlandı. |
| **Doküman değişikliği** | `docs/modules/trainer-appointment.md`: S26'dan telefon çıkarıldı; Bölüm 9'a üç hata durumu eklendi. `docs/prompts/08-trainer-appointment.md`: P-8.7 metni (telefon), AC-8.15 ve AC-8.16. `docs/prompts/README.md` Bölüm 5: küme 08 satırı gerçek dosya adlarıyla güncellendi. |

### G-065 — Değişen dizinin yüklenmesi

| | |
|---|---|
| **Tarih** | 2026-12-31 |
| **Aşama** | Yükleme |
| **Prompt** | P-2.9 çıktısı (`firestore.indexes.json`); değişiklik P-8.3'te yapılmıştı (G-060) |
| **Verilen komut** | Yapay zekâ, değişen dizini yüklemeyi ve sanal cihaza güncel uygulamayı kurmayı sordu; öğrencinin yanıtı: "firebase yüklemen yeterli". |
| **Yapılan** | `firebase deploy --only firestore:indexes --project yenifit-4b11b` çalıştırıldı. Yalnızca dizinler yüklendi; `firestore.rules` 30 Aralık'taki yüklemeden beri değişmediği için kurallar yeniden yüklenmedi. Sanal cihaz açılmadı, uygulama kurulmadı (öğrenci istemedi). |
| **Doğrulama** | `firebase firestore:indexes` çıktısı dosyayla karşılaştırıldı: dosyadaki 33 dizinin tamamı projede var. Yeni `appointment_slots: gymId, trainerId, startAt` dizini yükleme anında "oluşturuluyor" durumundaydı. |
| **Projede kalan eski dizin** | Projede dosyada olmayan bir dizin duruyor: `appointment_slots: trainerId, startAt` (P-8.3'te yerine yenisi yazılan dizin). Firebase, dosyada olmayan dizini yalnızca `--force` ile siler; bu bayrak kullanılmadı, çünkü silme istenmedi. Eski dizin zararsızdır; hiçbir sorgu onu kullanmaz. |
| **Dokunulmayanlar** | Aynı hesaptaki diğer Firebase projelerine (`ilanguard`, `ilka-cf89a`) hiçbir şey yüklenmedi. |
| **Sonuç** | Küme 08'in dolu saat sorgusu gerçek projede çalışabilir durumda (dizin oluşturulması bitince). |

### G-066 — Düzeltme: öğrenci detayında telefon (P-8.7)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Düzeltme |
| **Prompt** | P-8.7 (`docs/prompts/08-trainer-appointment.md`); önceki kayıt G-064 |
| **Verilen komut** | "Bugünü de Hallet" — güne başlarken yapay zekâ aracının kendi hatasını fark edip düzeltmesi. |
| **Hata neydi** | G-064'te "antrenörün üyelerin `users` kaydını okuma yetkisi yok" denmiş, bu gerekçeyle S26'nın üst bölümünden telefon çıkarılmış ve modül dokümanı ile P-8.7 metni değiştirilmişti. Tespit yanlıştı: `docs/06` Bölüm 4.2'deki rol–yetki tablosuna ve `assets/seed/roles.json` dosyasına göre antrenörün varsayılan yetkileri arasında `user.read_gym` vardır. |
| **Neden oldu** | `lib/core/constants/permissions.dart` içindeki `Permissions.trainer` listesi, rolün varsayılan yetkileri sanıldı. O liste yalnızca yetki tablosunun "antrenör" bölümündeki sekiz kodu toplar; rolün varsayılan kümesi on yetkidir (`user.read_gym` ve `catalog.manage_gym` salon bölümündedir). `docs/06` Bölüm 4.2 kontrol edilmeden karar verildi. |
| **Düzeltme** | `lib/screens/trainer/client_detail_screen.dart`: üst bölüm üyenin `users` kaydından telefonu okur ve `user.read_gym` yetkisi olan kullanıcıya gösterir; üye telefon girmediyse satır gösterilmez. `docs/modules/trainer-appointment.md` ve P-8.7 metni eski hâline getirildi. `test/unit/appointment/appointment_test_data.dart`: test verisindeki antrenör rolü artık varsayılan on yetkiyi taşıyor (`trainerRolePermissions`). `test/widget/appointment/clients_test.dart`: telefonun göründüğünü doğrular. `firestore-tests/tests/05-app-flows.test.js`: antrenörün kendi salonundaki üyenin kaydını okuyabildiği, başka salonunkini okuyamadığı emülatörde doğrulandı. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti. `cd firestore-tests && npm test`: 77 testin tamamı geçti. |
| **Etkilenen başka yer** | Yok. Karar yalnızca S26'yı etkilemişti. Bu hata 31 Aralık'taki raporda öğrenciye de yanlış aktarılmıştı; 1 Ocak'ta düzeltildiği bildirildi. |
| **Sonuç** | Düzeltildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/trainer-appointment.md` (S26), `docs/prompts/08-trainer-appointment.md` (P-8.7), `docs/prompts/prompt-log.md` (G-064'e düzeltme notu). |

### G-067 — Egzersiz kataloğu (P-9.1)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-9.1 (`docs/prompts/09-workout.md`) |
| **Verilen komut** | "Bugünü de Hallet" — plandaki bugünkü iş küme 09, 10 ve 11; küme 09'un ilk promptu. |
| **Çıktı** | `lib/core/utils/workout_utils.dart` (`CatalogRules`, `WorkoutUtils.canEdit`, `filterExercises`, `WorkoutValidators`); `lib/repositories/exercise_repository.dart` (`watchCatalog`, `addExercise`, `updateExercise`, `seedSampleCatalog`); `lib/providers/workout/catalog_providers.dart`; `lib/screens/common/catalog_screen.dart` (S09, iki sekme) ve `catalog_exercises_tab.dart` (Egzersizler sekmesi, ayrıntı ve form alt sayfaları). Testler: `test/unit/workout/catalog_test.dart`, `test/widget/workout/catalog_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 12 test: AC-9.3, AC-9.8, AC-9.12). |
| **Tek sorgu mu, iki sorgu mu** | Prompt, ortak ve salona özel kayıtlar tek sorguyla okunamıyorsa iki sorgunun birleştirilmesini istiyordu. Emülatörde denendi: `gymId in ["global", salon]` sorgusu kurallardan geçiyor; listeye başka bir salon eklenince kural reddediyor. Bu yüzden **tek sorgu** kullanıldı. Arama, kas grubu süzgeci ve sıralama istemcide yapılır (katalog küçüktür). |
| **Tasarım notları** | Egzersiz silinmez, pasifleştirilir (BR-WRK-02); repository'de silme işlevi yoktur. Düzenleme yetkisi saf bir işlevle belirlenir (`canEdit`): ortak kaydı yalnızca `catalog.manage_global`, salona özel kaydı o salonda `catalog.manage_gym` yetkisi olan düzenler (BR-WRK-03); aynı koşul Security Rules'tadır. Yeni kayıt, kullanıcının salonu ve yetkisine göre kendi salonuna ya da ortak kataloğa eklenir. Örnek katalog `assets/seed/exercises.json` dosyasından tek toplu yazmayla yüklenir; ortak katalog doluysa yüklenmez. "Takviyeler" sekmesi P-10.1'de yazılacak. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/03` Bölüm 3: `core/utils` listesine `workout_utils.dart` eklendi. `docs/modules/workout.md` Bölüm 9: iki hata durumu ve mesajı. |

### G-068 — Program verisi ve kuralları (P-9.2)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-9.2 (`docs/prompts/09-workout.md`) |
| **Verilen komut** | Küme 09, sıradaki prompt. |
| **Çıktı** | `workout_utils.dart` içine `canPublish`, `todaysDayNumber`, `allowedTransitions`, `rowsOfDay`, `dayTitleOf`, `sortPrograms` ve program doğrulayıcıları; `lib/repositories/workout_program_repository.dart` (`watchMemberPrograms`, `watchActiveProgram`, `watchProgram`, `watchRows`, `createProgram`, `updateHeader`, `addRow`, `updateRow`, `deleteRow`, `renameDay`, `swapRows`, `publish`, `archive`). Testler: `test/unit/workout/program_rules_test.dart`, `workout_program_repository_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 17 test: AC-9.1, AC-9.2, AC-9.4, AC-9.5). |
| **Tasarım notları** | Programın her satırı ayrı bir kayıttır ve salonu, antrenörü, üyeyi programdan; egzersizin adını ve kas grubunu katalogdan kopyalar. Böylece Security Rules ek okuma yapmadan karar verir ve egzersiz sonradan değişse de satır etkilenmez. Gün başlığı satırlarda tutulur; bir günün başlığı değişince o günün bütün satırları tek toplu yazmada güncellenir. Satır taşıma iki satırın sırasını tek toplu yazmada yer değiştirir (BR-WRK-09). Yayınlama tek toplu yazmadır: üyenin mevcut etkin programı arşivlenir, yeni program etkin olur, üyeye bildirim gider (BR-WRK-07). Her değişiklikten önce programın güncel kaydı okunur; arşivlenmiş program değiştirilemez (BR-WRK-05). Satır sorgusu üyeyi de belirtir ve sıralama istemcide yapılır; kural kararını satırdaki `memberId` alanına göre verir. Üyenin program sorgusu durumu `active` olarak belirtir; taslaklar sorguya hiç girmez (BR-WRK-10). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/workout.md` Bölüm 9: arşivlenmiş programın değiştirilmek istenmesi ve durumu değişmiş program için mesajlar. |

### G-069 — Program düzenleyici (P-9.3)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-9.3 (`docs/prompts/09-workout.md`) |
| **Verilen komut** | Küme 09, sıradaki prompt. |
| **Çıktı** | `lib/providers/workout/program_providers.dart` (program ve satır akışları, düzenleyici denetleyicisi); `lib/screens/trainer/client_programs_tab.dart` (S26'nın Program sekmesi; `client_detail_screen.dart` bağladı); `lib/screens/trainer/program_editor_screen.dart` (S27: başlık formu, günler, satırlar, katalog seçici, satır formu, alt çubuk); `AppConstants.newRecordId`. Test: `test/widget/workout/program_editor_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 5 test: AC-9.10, AC-9.14). |
| **Tasarım notları** | Program ilk "Kaydet" ile taslak olarak oluşur; ekran yeni bir sayfaya geçmeden oluşan programla çalışmaya devam eder. Satır ekleme, düzenleme, taşıma ve silme anında kaydedilir; liste canlı dinlendiği için ekran kendiliğinden yenilenir. Gün başlığı satırlarda tutulduğu için, satırı olmayan günün başlığı ilk satır eklenene kadar ekranda bekler; başlıksız güne egzersiz eklenemez. Yayınlama düğmesi, koşul sağlanmıyorsa işlemi başlatmadan uyarıyı gösterir (BR-WRK-06); repository de aynı koşulu denetler. Arşivlenmiş programda düzenleme düğmeleri hiç çizilmez. İlişkisi sonlanmış üyede ekran programı göstermez (BR-WRK-13); Security Rules da okutmaz. Ekran "Öğrenci detayı" artık Program sekmesiyle açılır. |
| **Karşılaşılan sorun** | Küme 08'in bir testi düştü: öğrenci detayı artık Program sekmesiyle açıldığı için test "Randevular" sekmesine geçmeliydi ve sekme çubuğu yatay kaydırıldığı için önce sekmeyi görünür yapmalıydı. Test güncellendi; uygulama kodunda hata yoktu. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/05` Bölüm 3: S27 ve S28'de yeni kayıt için rotada `new` kullanıldığı yazıldı. `docs/prompts/09-workout.md`: AC-9.14 eklendi (kümede S27'nin akışını doğrulayan kriter yoktu). |

### G-070 — Üyenin programı (P-9.4)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-9.4 (`docs/prompts/09-workout.md`) |
| **Verilen komut** | Küme 09'un son zorunlu promptu (P-9.5 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `program_providers.dart` içine `myActiveProgramProvider`; `lib/screens/member/program_screen.dart` (S19: program başlığı, gün seçici, egzersiz kartları). Test: `test/widget/workout/member_program_screen_test.dart`; `firestore-tests/tests/05-app-flows.test.js` içine küme 09'un dört olumlu senaryosu. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 3 test: AC-9.9, AC-9.11). `cd firestore-tests && npm test`: 81 kural testinin tamamı geçti. AC-9.13'teki senaryolar (RT-16, RT-19, salon yöneticisinin program okuması, üyenin taslağı okuması) küme 02'de yazılmış testlerdedir; küme 09'un gerçek yazma ve sorguları ile üyenin program yazamaması dört yeni testle emülatörde doğrulandı. |
| **Tasarım notları** | Üye yalnızca etkin programını sorgular; sorgu durumu belirtmezse kural sorguyu reddeder, böylece taslak program üyeye hiçbir yoldan ulaşmaz (BR-WRK-10). Program ve satırlar canlı dinlenir: antrenör yayınladığında, bir satırı değiştirdiğinde ya da arşivlediğinde ekran yenileme gerektirmeden değişir. Egzersiz kartı antrenörün düzenleyicisindekiyle aynı bileşendir; üyede işlem düğmesi yoktur. Ekran Gün 1 ile açılır; "bugünün günü" hesabı antrenman kaydına (P-9.5, ikinci öncelik) bağlıdır. |
| **Karşılaşılan sorun** | Bir ekran testi ilk çalıştırmada düştü: gün seçici yatay kaydırıldığı için test ikinci güne dokunamıyordu; test, dokunmadan önce çipi görünür yapacak biçimde düzeltildi. Ayrıca P-9.3'ün commit'inde yeniden deneme sırasında günlük kaydı iki kez eklenmişti; yinelenen kayıt ayrı bir commit'le kaldırıldı ve commit betiği aynı kaydı ikinci kez eklemeyecek biçimde düzeltildi. |
| **Sonuç** | Küme 09'un dört zorunlu promptu tamamlandı. |
| **Doküman değişikliği** | `docs/prompts/09-workout.md`: AC-9.9 ve AC-9.11'in doğrulama türleri "widget testi, elle" oldu; AC-9.13'e olumlu senaryolar eklendi. `docs/prompts/README.md` Bölüm 5: küme 09 satırı gerçek dosya adlarıyla güncellendi. |

### G-071 — Takviye kataloğu (P-10.1)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-10.1 (`docs/prompts/10-supplement.md`) |
| **Verilen komut** | "Bugünü de Hallet" — küme 10'un ilk promptu. |
| **Çıktı** | `lib/core/utils/supplement_utils.dart` (`SupplementUtils.filterSupplements`, `SupplementValidators`); `lib/repositories/supplement_repository.dart`; `lib/providers/supplement/supplement_catalog_providers.dart` (takviye kataloğu, `CatalogSeedController`); `lib/screens/common/catalog_list.dart` (iki sekmenin ortak arama, süzgeç, liste ve satır bileşenleri); `lib/screens/common/catalog_supplements_tab.dart` (Takviyeler sekmesi); `catalog_screen.dart` sekmeyi bağladı. Testler: `test/unit/supplement/supplement_catalog_test.dart`, `test/widget/supplement/supplement_catalog_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 9 test; AC-10.6 ile ilgili denetimler). Küme 09'un katalog ve düzenleyici testleri, ortak bileşene geçişten sonra da geçti. |
| **Kodu yinelememek için yapılan** | Prompt, iki sekmenin aynı arama, süzgeç ve liste bileşenlerini kullanmasını istiyordu. P-9.1'de egzersiz sekmesinin içine yazılmış olan arama alanı, süzgeç çipleri, liste, satır ve "Örnek kataloğu yükle" düğmesi ortak bir dosyaya (`catalog_list.dart`) çıkarıldı; egzersiz sekmesi, takviye sekmesi ve program düzenleyicideki egzersiz seçici artık aynı bileşeni kullanıyor. Bu yüzden P-9.1 ve P-9.3'ün iki dosyası (`catalog_exercises_tab.dart`, `program_editor_screen.dart`) bu promptta değişti. |
| **Tasarım notları** | Takviye silinmez, pasifleştirilir (BR-SUP-01). Düzenleme yetkisi egzersizlerle aynı işlevle belirlenir (BR-SUP-02). "Örnek kataloğu yükle" artık tek işlemle iki kataloğu da yükler: ortak egzersiz ve takviye kataloglarından boş olanı doldurur; ikisi de doluysa "Ortak katalog zaten yüklü." der. Düğme her sekmede, o sekmenin ortak kataloğu boşken görünür. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/03` Bölüm 3: `core/utils` listesine `supplement_utils.dart`. `docs/modules/supplement.md` Bölüm 9: iki hata durumu (10'dan fazla kalem, arşivlenmiş planın değiştirilmesi). |

### G-072 — Takviye planı verisi ve kuralları (P-10.2)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-10.2 (`docs/prompts/10-supplement.md`) |
| **Verilen komut** | Küme 10, sıradaki prompt. |
| **Çıktı** | `supplement_utils.dart` içine `hasDuplicateItem`, `itemsError`, `groupByTiming`, `sortPlans` ve plan doğrulayıcıları; `lib/repositories/supplement_plan_repository.dart` (`watchMemberPlans`, `watchActivePlan`, `watchPlan`, `createPlan`, `updatePlan`, `archive`). Test: `test/unit/supplement/supplement_plan_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 9 test: AC-10.1 – AC-10.4). |
| **Tasarım notları** | Kalemler ayrı koleksiyon değildir; planın `items` dizisinde tutulur ve planla birlikte tek kayıt olarak yazılır (bir planda en fazla 10 kalem vardır ve kalemler tek başına sorgulanmaz). Kalem takviyenin adını kopyalar; takviye sonradan pasifleştirilse de plan etkilenmez. Uyarı metni kopyalanmaz; üye ekranında katalogdaki güncel uyarı gösterilecek (BR-SUP-07). Programdan farkı: taslak durumu yoktur; plan `active` olarak oluşur. Oluşturma tek toplu yazmadır: üyenin mevcut etkin planı arşivlenir, yeni plan yazılır, üyeye bildirim gider (BR-SUP-05). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok (hata mesajları G-071'de eklenmişti). |

### G-073 — Takviye planı düzenleyici (P-10.3)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-10.3 (`docs/prompts/10-supplement.md`) |
| **Verilen komut** | Küme 10, sıradaki prompt. |
| **Çıktı** | `lib/providers/supplement/supplement_plan_providers.dart`; `lib/screens/trainer/client_supplement_plans_tab.dart` (S26'nın Takviye sekmesi; `client_detail_screen.dart` bağladı); `lib/screens/trainer/supplement_plan_editor_screen.dart` (S28: hekim uyarısı bandı, plan formu, kalem kartı, takviye seçici, kalem alt sayfası); `date_utils.dart` içine `range`. Test: `test/widget/supplement/supplement_plan_editor_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 5 test: AC-10.5, AC-10.9). |
| **Tasarım notları** | Program düzenleyiciden farkı: kalemler anında kaydedilmez; formda tutulur ve "Kaydet" ile planla birlikte tek kayıt olarak yazılır (kalemler planın içindeki bir dizidir). Plan ilk kaydedilişte etkin olarak oluşur ve üyeye bildirim gider. Hekim uyarısı bandı ekranın üstünde sabittir; içerik altında kayar ve bant kapatılamaz (BR-SUP-08). Doz, antrenörün yazdığı metin olarak saklanır ve gösterilir; ekranda tıbbi tavsiye niteliğinde metin yoktur. Kalem seçici yalnızca etkin takviyeleri gösterir ve katalog sekmeleriyle aynı liste bileşenini kullanır. |
| **Karşılaşılan sorun** | (1) Denetleyiciye yazılan `update` işlevi, Riverpod'un `AsyncNotifier` sınıfındaki aynı adlı işlevle çakıştı; derleme hatası verdi, işlev `saveChanges` olarak adlandırıldı. (2) Bir ekran testi iki kez düştü: "Whey Protein" metni hem plandaki kalemde hem seçicide, "Kreatin" metni hem kategori çipinde hem takviye satırında geçtiği için test hangi bileşene dokunacağını ayırt edemiyordu; test, katalog satırına türüyle dokunacak biçimde düzeltildi. Uygulama kodunda hata yoktu. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | Yok. |

### G-074 — Üyenin takviye planı (P-10.4)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-10.4 (`docs/prompts/10-supplement.md`) |
| **Verilen komut** | Küme 10'un son zorunlu promptu (P-10.5 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `supplement_plan_providers.dart` içine `myActivePlanProvider`; `lib/screens/member/supplement_plan_screen.dart` (S20: hekim uyarısı bandı, plan başlığı, zamana göre gruplanmış kalemler, katalogdaki güncel uyarı metni). Test: `test/widget/supplement/member_supplement_plan_test.dart`; `firestore-tests/tests/05-app-flows.test.js` içine küme 10'un üç olumlu senaryosu. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 4 test: AC-10.7 – AC-10.10). `cd firestore-tests && npm test`: 84 kural testinin tamamı geçti. AC-10.11'deki senaryolar (RT-16, RT-19, salon yöneticisinin plan okuması) küme 02'de yazılmış testlerdedir; küme 10'un gerçek yazma ve sorguları ile üyenin plan yazamaması üç yeni testle emülatörde doğrulandı. |
| **Tasarım notları** | Uyarı metni kaleme kopyalanmaz; üye ekranı katalogdan güncel uyarıyı okur (BR-SUP-07). Katalog okunamazsa plan yine gösterilir, uyarısız. Kalemler kullanım zamanına göre saf bir işlevle gruplanır; boş grup üretilmez. Plan canlı dinlenir: antrenör dozu değiştirdiğinde ya da planı arşivlediğinde ekran kendiliğinden değişir. Hekim uyarısı bandı ve kalem kartı antrenörün düzenleyicisindekiyle aynı bileşenlerdir. |
| **Sonuç** | Küme 10'un dört zorunlu promptu tamamlandı. |
| **Doküman değişikliği** | `docs/prompts/10-supplement.md`: AC-10.7, AC-10.8 ve AC-10.10'un doğrulama türleri "widget testi, elle" oldu; AC-10.11'e olumlu senaryolar eklendi. `docs/prompts/README.md` Bölüm 5: küme 10 satırı gerçek dosya adlarıyla güncellendi. |

### G-075 — Ölçüm verisi ve hesapları (P-11.1)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-11.1 (`docs/prompts/11-measurement.md`) |
| **Verilen komut** | "Bugünü de Hallet" (1 Ocak planı: küme 09, 10, 11). Küme 11'in ilk promptu. |
| **Çıktı** | `lib/core/utils/measurement_utils.dart` (`MeasurementMetric`, `MeasurementUtils.chartPoints/canModify/recorderLabel/valuesOf/formatNumber`, `MeasurementValidators`); `lib/repositories/body_measurement_repository.dart` (canlı dinleme, ekleme, düzenleme, silme). Test: `test/unit/measurement/measurement_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 11 test: AC-11.1 – AC-11.3). |
| **Tasarım notları** | Ölçüm salona değil üyeye aittir: kayıtta `gymId` yoktur, sorgu `memberId` ile yapılır. Girilmeyen isteğe bağlı değer kayda hiç yazılmaz; düzenlemede boşaltılan değer kayıttan silinir (BR-MSR-02). Grafiğin noktaları saf bir işlevle hesaplanır: eskiden yeniye sıralanır, seçilen türün değeri olmayan ölçüm atlanır. Kaydı kimin girdiği (`recordedBy`, `recordedByRole`) eklemede yazılır ve güncellemede gönderilmez; değiştirme yetkisi hem arayüzde (`canModify`) hem Security Rules'ta denetlenir. Antrenör ölçüm eklemeden önce öğrenci ilişkisi sorguyla aranır. Sorgunun dizini (`memberId`, `measuredAt` azalan) küme 02'de tanımlanmıştı; yeni dizin gerekmedi. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/03` Bölüm 3: `core/utils/` listesine `measurement_utils.dart` eklendi. `docs/05` Bölüm 10: ölçüm değerinin yazılış biçimi eklendi ("72,5 kg", "%18,5", "94 cm"). `docs/modules/measurement.md` Bölüm 4: antrenörün ekranında kaydı girenin nasıl yazılacağı netleştirildi ("Üye", "Antrenör"); prompt metninde geçen "Üye" etiketinin karşılığıdır. |

### G-076 — Ortak ölçüm görünümü ve formu (P-11.2)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-11.2 (`docs/prompts/11-measurement.md`) |
| **Verilen komut** | Küme 11, sıradaki prompt. |
| **Çıktı** | `lib/providers/measurement/measurement_providers.dart`; `lib/widgets/measurement_view.dart` (`MeasurementView`, özet kartı, grafik bölümü, `MeasurementChart`, geçmiş satırı); `lib/widgets/measurement_form_sheet.dart`; `measurement_utils.dart` içine `labelIndexes`, `axisStep`, `withTimeOf`, `MeasurementValidators.forMetric`. Test: `test/widget/measurement/measurement_form_test.dart`, `measurement_view_test.dart`; birim testlerine üç ekleme (üçüncüsü, dikey eksen aralığının testi, ayrı commit'le eklendi; aşağıdaki nota bakınız). |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 15 test: AC-11.4 – AC-11.9; commit `b52f667` bunların 14'ünü içerir). Ayrıca grafik, gerçek yazı tipiyle 360 dp ve 840 dp genişlikte, açık ve koyu temada görüntü olarak üretilip gözle incelendi (geçici test; depoya girmedi). Gerçek cihazda denenmedi. |
| **Tasarım notları** | Grafikte her ölçüm bir noktadır ve noktalar eşit aralıklı dizilir; yatay eksen zamanla orantılı değildir. Gerekçe: form yalnızca gün seçtirir ve aynı güne birden fazla ölçüm girilebilir (BR-MSR-06); zamanla orantılı eksende bu noktalar üst üste biner. Aynı günün ölçümleri sıralanabilsin diye ölçüm tarihine giriliş saati eklenir. Tarih etiketleri ekran genişliğine göre seyreltilir (ilk ve son her zaman yazar). Düzenleme ve silme düğmeleri hem yetki koduna hem `canModify` sonucuna bağlıdır. Üye ve antrenör ayrı yetki koduyla yönetir (`measurement.manage_own`, `measurement.manage_clients`). |
| **Karşılaşılan sorun** | Testlerin tamamı ilk çalıştırmada geçtiği hâlde görüntü incelemesi iki kusur gösterdi: (1) dar ekranda dikey eksende tek bir değer yazıyordu (grafik paketinin kendi seçtiği aralık fazla genişti); aralık `axisStep` ile hesaplanır oldu, eksende yaklaşık dört yuvarlak değer yazıyor. (2) Son nokta grafiğin sağ kenarına yapışıyordu; sağda ve üstte boşluk bırakıldı. Bu iki kusuru ekran testleri yakalayamazdı; çünkü testler çizimin görüntüsünü değil, verilen değerleri denetler. (3) Dikey eksen aralığının (`axisStep`) birim testini ekleyen yama betiği yarıda kesildi ve bu fark edilmeden commit atıldı: `b52f667` commit'inde işlev vardı, testi yoktu. Test hemen ardından ayrı bir commit'le eklendi (`test(measurement): dikey eksen aralığı testi (P-11.2)`); geçmiş yeniden yazılmadı. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/measurement.md` Bölüm 4: grafiğin nokta dizilişi, eksen etiketleri, seçilen metriğin değeri ikiden az ölçümde varsa gösterilecek metin, S26'nın boş durum metni, tarih seçici sınırı, giriliş saatinin saklanması, başarı ve onay metinleri eklendi. `docs/prompts/11-measurement.md`: AC-11.6, AC-11.7 ve AC-11.9'un doğrulama türleri "widget testi, elle" oldu; Çıktılar'a `measurement_utils.dart` eklendi. |

### G-077 — Ölçüm ekranları (P-11.3)

| | |
|---|---|
| **Tarih** | 2027-01-01 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-11.3 (`docs/prompts/11-measurement.md`) |
| **Verilen komut** | Küme 11'in son zorunlu promptu (P-11.4 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `lib/screens/member/measurements_screen.dart` (S21); `lib/screens/trainer/client_detail_screen.dart` (S26'nın Ölçümler sekmesi; yer tutucu sekme kaldırıldı; ilişki sonlandığında gösterilen metin); `app_router.dart` bağlantısı. Test: `test/widget/measurement/measurement_screens_test.dart`; `firestore-tests/tests/05-app-flows.test.js` içine küme 11'in üç senaryosu. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 4 test: AC-11.6, AC-11.9, AC-11.10). `cd firestore-tests && npm test`: 87 kural testinin tamamı geçti. AC-11.11'deki senaryolar (RT-16, RT-17, başka üye adına ekleme, başkasının ölçümünü güncelleme) küme 02'de yazılmış testlerdedir; küme 11'in gerçek yazma ve sorguları, ilişki sonlanınca antrenörün erişiminin kesilmesi ve salon yöneticisi ile platform yöneticisinin ölçümleri sorgulayamaması üç yeni testle emülatörde doğrulandı. Emülatör bileşik dizin istemez; sorgunun dizini (`memberId`, `measuredAt` azalan) dizin dosyasında vardır ve 31 Aralık'ta yüklenmişti. |
| **Tasarım notları** | İki ekran aynı bileşeni (`MeasurementView`) kullanır; fark yalnızca hangi üyenin kimliğiyle açıldığıdır. Kaydı kimin girdiği bileşenin dışından verilmez: oturumdaki kullanıcı üyenin kendisiyse `member`, değilse `trainer` yazılır. Salon yöneticisinin ve platform yöneticisinin ekranlarına ölçümle ilgili hiçbir bileşen eklenmedi (FR-MSR-07, BR-MSR-05); bu rollerin okuması kurallarda da yasaktır. |
| **Karşılaşılan sorun** | Yazdığım iki ekran testi ilk çalıştırmada düştü: S26'nın ilişki sonlandığında "Bu üye artık öğrenciniz değil." gösterdiğini varsaymıştım; ekran (P-8.7'de yazılmıştı) hem hiç ilişki olmayan hem ilişkisi sonlanmış üye için "Bu üye öğrenciniz değil" gösteriyordu. Bu metin dokümanda tanımlı değildi; P-11.3 ise sonlanan ilişki için "Bu üye artık öğrenciniz değil." istiyor. Önce doküman güncellendi, sonra ekran iki durumu ayırt edecek biçimde değiştirildi. |
| **Sonuç** | Küme 11'in üç zorunlu promptu tamamlandı. |
| **Doküman değişikliği** | `docs/modules/trainer-appointment.md` Bölüm 4 (S26): üye etkin öğrenci değilse gösterilecek iki metin tanımlandı. `docs/prompts/11-measurement.md`: AC-11.10'un doğrulama türü "widget testi, kural testi, elle" oldu; AC-11.11'e olumlu senaryolar eklendi. `docs/prompts/README.md` Bölüm 5: küme 11 satırı gerçek dosya adlarıyla güncellendi. |

### G-078 — Bildirim metin şablonları (P-12.1)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-12.1 (`docs/prompts/12-notification.md`) |
| **Verilen komut** | "bugünü de bitir" (2 Ocak planı: küme 12, 13, 14). Küme 12'nin ilk promptu. |
| **Çıktı** | `lib/core/constants/notification_texts.dart` (`NotificationText`, `NotificationTexts`: 14 şablon işlevi). `NotificationRepository.addToBatch` başlık ve metni artık `text` parametresiyle alır. Altı repository'deki 13 bildirim oluşturma yeri şablonlara bağlandı: `gym_application_repository.dart`, `membership_repository.dart`, `trainer_profile_repository.dart`, `appointment_repository.dart`, `workout_program_repository.dart`, `supplement_plan_repository.dart`. Test: `test/unit/notification/notification_texts_test.dart`; `test/repositories/batch_helpers_test.dart` yeni imzaya uyarlandı. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 7 test: AC-12.1). Önceki kümelerin bildirim metnini denetleyen testleri değiştirilmeden geçti; yani metinler taşınırken değişmedi. |
| **Tasarım notları** | Her şablon başlık ve metni birlikte döndürür (Dart kaydı, "record"). `addToBatch` ayrı ayrı başlık ve metin yerine bu kaydı ister; böylece bildirim oluşturan kod düz metin yazamaz, şablonu kullanmak zorunda kalır. Son test bunu ayrıca korur: bildirim oluşturan katmanlarda (repositories, providers, services) şablon başlıklarından biri düz metin olarak geçerse test düşer. |
| **Karşılaşılan sorun** | (1) İki doküman çelişiyordu: `modules/notification.md` BR-NTF-02 şablonların `app_strings.dart` içinde durduğunu, `docs/03` Bölüm 3 ve P-12.1 ise `notification_texts.dart` içinde durduğunu söylüyordu. Mimari doküman ve prompt aynı dosyayı gösterdiği için modül dokümanı düzeltildi. (2) Koruma testi ilk hâlinde bütün `lib/` klasörünü tarıyordu ve `enums.dart` içindeki "Randevu iptal edildi" etiketine takıldı; bu bir bildirim başlığı değil, bildirim türünün adıdır. Tarama bildirim oluşturan katmanlarla sınırlandı. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/notification.md` BR-NTF-02: dosya adı `notification_texts.dart` oldu. `docs/prompts/02-database-implementation.md` P-2.6: `addToBatch` imzasındaki `title, body` yerine `text` yazıldı. |

### G-079 — Bildirimler ekranı ve zil rozeti (P-12.2)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-12.2 (`docs/prompts/12-notification.md`) |
| **Verilen komut** | Küme 12, sıradaki prompt. |
| **Çıktı** | `lib/repositories/notification_repository.dart` (ek: `watchNotifications`, `watchUnreadCount`, `markRead`, `markAllRead`, `delete`); `lib/providers/notification/notification_providers.dart`; `lib/screens/common/notifications_screen.dart` (S06); `lib/widgets/notification_bell.dart`; `app_router.dart` bağlantısı. Test: `test/unit/notification/notification_repository_test.dart`, `test/widget/notification/notifications_screen_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 12 test: AC-12.4 – AC-12.7). Gerçek kurallara karşı doğrulama küme sonunda emülatör testleriyle yapılacak. |
| **Tasarım notları** | Okunmamış sayısı ayrı bir canlı sorgudur (alıcı ve `isRead == false`); zil rozeti ve "Tümünü okundu yap" düğmesi aynı sayıyı kullanır. Okundu yapma isteği yalnızca `isRead` alanını içerir; kurallar alıcının başka alanı değiştirmesini reddeder (BR-NTF-04). "Tümünü okundu yap" okunmamışları tek toplu yazmada günceller; test, açılan toplu yazma sayısını sayarak bunu doğrular. Yana kaydırılan satır listeden hemen kalkar, silme isteği arkadan gider; silinemezse satır geri gelir. Zil, ana sayfalara küme 13'te yerleştirilecek. |
| **Karşılaşılan sorun** | Sayfalama testi ilk çalıştırmada düştü: liste yalnızca ekrana sığan satırları çizdiği için 20 yerine 13 satır bulundu. Uygulamada kusur yoktu; testte ekran yükseltildi. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/notification.md`: S06'ya "Daha fazla göster" ve düğmenin okunmamış yokken etkin olmadığı, BR-NTF-05'e Firestore'un toplu yazma sınırı notu eklendi. `docs/prompts/12-notification.md`: AC-12.5, AC-12.6 ve AC-12.7'nin doğrulama türleri "widget testi, elle" oldu. |

### G-080 — Duyurular (P-12.3)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-12.3 (`docs/prompts/12-notification.md`) |
| **Verilen komut** | Küme 12, sıradaki prompt. |
| **Çıktı** | `lib/core/utils/announcement_utils.dart` (`visibleTo`, `canPin`, `sort`, `canManage`, doğrulayıcılar); `lib/repositories/announcement_repository.dart`; `lib/providers/notification/announcement_providers.dart`; `lib/screens/common/announcements_screen.dart` (S08: liste, satır, ayrıntı ve form alt sayfaları); `app_router.dart` bağlantısı. Test: `test/unit/notification/announcement_test.dart`, `test/widget/notification/announcements_screen_test.dart`; `firestore-tests/tests/05-app-flows.test.js` içine küme 12'nin üç senaryosu. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 13 test: AC-12.2, AC-12.3, AC-12.8). `cd firestore-tests && npm test`: 90 kural testinin tamamı geçti. Promptun sorduğu soru emülatörde yanıtlandı: salonun ve sistemin duyurularını birlikte isteyen tek sorgu (`gymId in ["global", salon]`, sabitlenenler üstte, yeniden eskiye) kurallardan geçiyor; başka salonu da isteyen sorgu reddediliyor. İki sorguyu birleştirmeye gerek kalmadı. Bildirimlerin sayfalı sorgusu, okunmamış sorgusu, yalnızca `isRead` içeren güncelleme ve toplu güncelleme de emülatörde doğrulandı. |
| **Tasarım notları** | Hedef kitle süzmesi istemcide yapılan bir görünüm kuralıdır (BR-NTF-09): kurallar salonun bütün duyurularını okutur, ekran kullanıcının rolüne göre süzer; duyuru yazabilen kullanıcı hepsini görür. Sabitleme sınırı iki yerde denetlenir: formda anahtar açılırken (canlı listeden) ve kaydederken repository'de (salonun sabit duyuruları sorgulanarak). Sistem duyurusu yayınlama (P-12.5, ikinci öncelik) yazılmadı; sistem duyuruları listelenir ve "Sistem" etiketiyle gösterilir, salon yöneticisi onları yönetemez. Duyuru yayınlamak bildirim oluşturmaz (BR-NTF-11). |
| **Karşılaşılan sorun** | Bir ekran testi ilk çalıştırmada düştü: iğne simgesini erişilebilirlik etiketiyle arıyordu, test ortamında anlam ağacı kapalı olduğu için bulamadı. Test simgeyi doğrudan arayıp etiketini denetleyecek biçimde düzeltildi; uygulama kodunda değişiklik gerekmedi. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/03` Bölüm 3: `core/utils/` listesine `announcement_utils.dart` eklendi. `docs/modules/notification.md` Bölüm 4 (S08): yöneticinin açılan duyuruda hedef kitleyi görmesi, başarı ve onay metinleri, sabitleme sınırının nerede denetlendiği eklendi. `docs/prompts/12-notification.md`: AC-12.8 "widget testi, elle", AC-12.9 "kural testi, elle" oldu; AC-12.11'e olumlu senaryolar, Çıktılar'a `announcement_utils.dart` ve `test/widget/notification/*` eklendi. |

### G-081 — Bildirim olayları denetimi (P-12.4)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi ve denetim |
| **Prompt** | P-12.4 (`docs/prompts/12-notification.md`) |
| **Verilen komut** | Küme 12'nin son zorunlu promptu (P-12.5 ikinci önceliklidir; uygulanmadı). |
| **Çıktı** | `test/unit/notification/notification_events_test.dart` (her olayı gerçek repository ile tetikleyen denetim testi). Düzeltme: `lib/repositories/trainer_profile_repository.dart` (`_profileOf`; `assignTrainer` ve `removeTrainer`). `firestore-tests/tests/05-app-flows.test.js` içine antrenör atama ve çıkarma senaryosu. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 15 test: AC-12.10). `cd firestore-tests && npm test`: 91 kural testinin tamamı geçti. |
| **Olay olay sonuç** | Dört koşul: (1) bildirim işlemle aynı toplu yazmada, (2) alıcı, tür, başlık ve metin tablodakiyle aynı, (3) işlemi yapan bildirim almıyor, (4) gönderen ile alıcı aynı salonda ya da gönderen platform yöneticisi. Denetim testinde 14 olayın hepsi dört koşulu sağladı: başvuru onaylandı; başvuru reddedildi; üyelik verildi ya da yenilendi; üyelik donduruldu; üyelik yeniden başlatıldı; üyelik iptal edildi; hatırlatma gönderildi; kullanıcı antrenör yapıldı; randevu talebi; talep onaylandı; talep reddedildi; randevu iptal edildi (antrenör iptal edince üyeye, üye iptal edince antrenöre); program yayınlandı; takviye planı hazırlandı. "Değerlendirme yapıldı" olayı ikinci önceliklidir; kodu yoktur, denetlenmedi. Dördüncü koşulu asıl uygulayan Security Rules'tır; her olayın toplu yazması emülatörde de kabul ediliyor (küme 05 – 10'un senaryoları ve bu promptta eklenen antrenör atama senaryosu). |
| **Bulunan kusur** | "Kullanıcı antrenör yapıldı" olayı birim testinde doğru çalışıyordu ama gerçek kurallarda hiç çalışmayacaktı: `assignTrainer`, üyenin antrenör profilini kimliğiyle okuyordu. Daha önce antrenörlük yapmamış üyenin profil kaydı yoktur; okuma kuralı kaydın salonuna baktığı için var olmayan kaydı kimliğiyle okumak reddedilir. Yani bir üyeyi ilk kez antrenör yapmak "yetki yok" hatası verecek, bildirim de oluşmayacaktı. Kusur küme 04'te (P-4.4) yazılmıştı; o kümenin akışı emülatörde denenmediği için fark edilmemişti. Önce emülatörde kanıtlandı (kimlikle okuma reddedildi), sonra profil `gymId` ve `userId` içeren sorguyla aranacak biçimde düzeltildi; atama, çıkarma ve yeniden atama toplu yazmaları emülatörde kabul edildi. Aynı türden okuma var mı diye bütün repository'ler tarandı: kimlikle okunan diğer kayıtlar ya her zaman vardır (listeden seçilen kayıt, salon) ya da kuralı yalnızca kullanıcının kimliğine bakar (`gym_applications/{uid}`, kendi `users` kaydı). `removeTrainer` içindeki aynı okuma da sorguya çevrildi. |
| **Sonuç** | Küme 12'nin dört zorunlu promptu tamamlandı. |
| **Doküman değişikliği** | `docs/modules/user-role-management.md` BR-USR-04: profilin sorguyla arandığı notu eklendi. `docs/prompts/12-notification.md`: AC-12.10'un doğrulama türü "birim testi, kural testi, elle" oldu. `docs/prompts/README.md` Bölüm 5: küme 12 satırı gerçek dosya adlarıyla güncellendi. |

### G-082 — Rapor hesapları ve sayım sorguları (P-13.1)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-13.1 (`docs/prompts/13-dashboard-reporting.md`) |
| **Verilen komut** | "bugünü de bitir" (2 Ocak planı: küme 12, 13, 14). Küme 13'ün ilk promptu. |
| **Çıktı** | `lib/providers/dashboard/report_calculations.dart` (tarih ön ayarları, aralık doğrulama, güne ve aya göre gelir, yönteme göre gelir, pakete göre satış, güne göre giriş, antrenör başına randevu, etkin üye sayısı); `lib/core/utils/report_limits.dart`; `lib/repositories/trainer_review_repository.dart`; sayım ve aralık yöntemleri: `payment_repository.dart` (`fetchGymPayments` sınırı, `watchGymPaymentsSince`), `membership_repository.dart` (`fetchCreatedBetween`), `gym_visit_repository.dart` (`fetchVisitsBetween`, `countVisitsSince`), `appointment_repository.dart` (`fetchGymAppointmentsBetween`, `countPendingRequests`), `trainer_client_repository.dart` (`countActiveClients`), `gym_application_repository.dart` (`countPending`, `watchLatest`), `gym_repository.dart` (`countByStatus`), `user_repository.dart` (`countUsers`). `firestore.indexes.json`: bir dizin eklendi. Test: `test/unit/dashboard/` (3 dosya). |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 19 test: AC-13.1 – AC-13.5). Yeni sorguların gerçek kurallara karşı doğrulaması küme sonunda emülatörde yapılacak. Yeni dizin gerçek Firebase projesine henüz yüklenmedi. |
| **Tasarım notları** | Sayım gereken yerde Firestore'un toplama sorgusu (`count`) kullanılır; kayıtlar indirilmez. Tutar toplamı ve güne göre dağılım için aralığın kayıtları okunur ve saf işlevlerle toplanır. Bir rapor sorgusu en fazla 2000 kayıt okur: sorguya 2001 sınırı verilir, o kadar kayıt gelirse "Seçilen aralık çok geniş" hatası verilir. "Son 3 ay" içinde bulunulan ay ile önceki iki ayı kapsar. Gün sayıları takvim gününe göre hesaplanır; yaz saati geçişi sonucu etkilemez. Etkin üye sayısı yalnızca durum alanına bakmaz: bitişi geçmiş ya da başlangıcı gelmemiş üyelik sayılmaz, bir üye bir kez sayılır. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/04` Bölüm 7: `memberships` için `gymId`, `createdAt` dizini eklendi (rapor sorgusu salon ve tarih aralığı koşulu içerdiği için gerekli). `docs/03` Bölüm 3: `core/utils/` listesine `report_limits.dart` eklendi. `docs/modules/dashboard-reporting.md`: üç ön ayarın tanımı, özel aralıkta aynı günün seçilebilmesi ve sınırların yeri eklendi. `docs/prompts/13-dashboard-reporting.md`: Çıktılar'a iki dosya eklendi. |

### G-083 — Üye ana sayfası (P-13.2)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-13.2 (`docs/prompts/13-dashboard-reporting.md`) |
| **Verilen komut** | Küme 13, sıradaki prompt. |
| **Çıktı** | `lib/widgets/dashboard_card.dart` (`DashboardCard`, `AsyncDashboardCard`, `DashboardGrid`, `SuspendedGymBanner`); `lib/widgets/async_value_view.dart` (küçük gösterim); `lib/providers/dashboard/home_providers.dart`; `lib/screens/member/member_home_screen.dart` (S10); `route_names.dart` (`AppRoute.isOpenTo`); `app_router.dart` bağlantısı. Test: `test/widget/dashboard/member_home_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 9 test: AC-13.6, AC-13.7, AC-13.9). Ekran 360×800, 840×600 ve 800×360 dp boyutlarında taşma olmadan çizildi (widget testi). Gerçek cihazda denenmedi. |
| **Tasarım notları** | Her kartın kendi provider'ı vardır ve üç durumu (yükleniyor, hata, veri) kart içinde `AsyncValueView`'in küçük gösterimiyle ele alır; bir kartın hatası diğerlerini etkilemez. Kartın gösterilip gösterilmeyeceğine rol karşılaştırmasıyla değil, hedef ekranın istediği yetki koduyla karar verilir (`AppRoute.isOpenTo`, BR-DSH-02). Izgara 600 dp altında tek, üstünde iki sütundur. Üyelik, doluluk, randevu ve duyuru kartları canlı veriyi dinler. "Bugünün antrenmanı" antrenman kaydı (ikinci öncelik) yazılmadığı için programın ilk gününü gösterir. |
| **Karşılaşılan sorun** | İki test ilk çalıştırmada düştü: kalan gün metnini yanlış tahmin etmiştim. Kalan gün tam güne yukarı yuvarlanır (BR-MBR-08); 20 gün sonraki günün sonunda biten üyelik "21 gün kaldı" yazar. Uygulama doğruydu; testin beklentisi düzeltildi. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/05` Bölüm 4 ve 5: ana sayfa kartı bileşenleri ve `AsyncValueView`'in küçük gösterimi eklendi. `docs/modules/dashboard-reporting.md` Bölüm 4 (S10): karşılamadaki ad, askı bandının metni, kartların veri yokken gösterdiği metinler, "Son duyuru"nun ve "Bugünün antrenmanı"nın tanımı eklendi. `docs/prompts/13-dashboard-reporting.md`: Çıktılar'a `dashboard_card.dart` eklendi. |

### G-084 — Antrenör ana sayfası (P-13.3)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-13.3 (`docs/prompts/13-dashboard-reporting.md`) |
| **Verilen komut** | Küme 13, sıradaki prompt. |
| **Çıktı** | `lib/providers/dashboard/trainer_home_providers.dart`; `lib/screens/trainer/trainer_home_screen.dart` (S22); `appointment_repository.dart` (`countPendingRequests` yalnızca başlangıcı gelecekteki talepleri sayar); `app_router.dart` bağlantısı. Test: `test/widget/dashboard/trainer_home_test.dart`; `dashboard_queries_test.dart` güncellendi. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 7 test: AC-13.6, AC-13.14). Ekran 360 ve 840 dp genişlikte taşma olmadan çizildi (widget testi). |
| **Tasarım notları** | "Bugünkü randevular" ve "İşaretlenmeyi bekleyenler" antrenörün canlı randevu listesinden türetilir. "Bekleyen talepler" ve "Etkin öğrenciler" toplama sorgusuyla sayılır; bekleyen talep sayısı canlı listedeki bekleyen talep sayısı değiştiğinde yeniden sayılır, ekran aşağı çekildiğinde de sayımlar yenilenir. Bekleyen talep sayımı S24'ün "Talepler" bölümüyle aynı tanımı kullanır: saati geçmiş talep sayılmaz. Değerlendirme yazma (ikinci öncelik) yapılmadığı için "Puanım" kartı gerçek kullanımda "Henüz değerlendirme yok" gösterir; kayıt varsa ortalama ve sayı hesaplanır (testle doğrulandı). Kartlar yetki koduna ve salonun açık modüllerine göre süzülür. |
| **Karşılaşılan sorun** | Test dosyasında bir yerel değişken, dosyanın üstündeki aynı adlı değişkeni gölgeledi ve derleme hatası verdi; değişken yeniden adlandırıldı. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/dashboard-reporting.md` Bölüm 4 (S22): bekleyen talebin tanımı, kartların veri yokken gösterdiği metinler, puanın yazılışı ve sayımların ne zaman yenilendiği eklendi. |

### G-085 — Salon ana sayfası (P-13.4)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-13.4 (`docs/prompts/13-dashboard-reporting.md`) |
| **Verilen komut** | Küme 13, sıradaki prompt. |
| **Çıktı** | `lib/providers/dashboard/gym_home_providers.dart`; `lib/screens/gym/gym_home_screen.dart` (S29); `app_router.dart` bağlantısı. Test: `test/widget/dashboard/gym_home_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 7 test: AC-13.6, AC-13.10, AC-13.11). Ekran 360 ve 840 dp genişlikte taşma olmadan çizildi (widget testi). |
| **Tasarım notları** | "İçeride" salon kaydını, "Etkin üye" salonun üyelik listesini, "Bu ayın geliri" ayın ödemelerini canlı dinler. "Bugünkü giriş" toplama sorgusuyla sayılır ve salonun doluluk sayacı değiştiğinde (giriş ya da çıkış yapıldığında) yeniden sayılır; böylece sayım sorgusu kullanılırken kart güncel kalır. Etkin üye sayısı yalnızca durum alanına bakmaz: bitişi geçmiş üyelik sayılmaz. "Üyelik bekleyenler" hiç üyelik kaydı olmayan üyeleri, "Yakında bitecekler" bitişine 7 gün ya da az kalanları gösterir; ikisi de üyeler listesinin satır hesabını (`MemberRows`) yeniden kullanır. Ekran açıldığında üyelik modülünün iki toplu güncellemesi tetiklenir. Ölçüm, program ve takviye verisi bu ekranda kullanılmaz (BR-DSH-08). |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/modules/dashboard-reporting.md` Bölüm 4 (S29): liste kartlarının satır davranışı, "+n kişi daha", veri yokken gösterilen metinler ve sayımın ne zaman yenilendiği eklendi. |

### G-086 — Yönetici ana sayfası (P-13.5)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-13.5 (`docs/prompts/13-dashboard-reporting.md`) |
| **Verilen komut** | Küme 13, sıradaki prompt. |
| **Çıktı** | `lib/widgets/report_charts.dart` (`SimpleBarChart`, `SimpleLineChart`); `lib/providers/dashboard/admin_home_providers.dart`; `lib/screens/admin/admin_home_screen.dart` (S38); `date_utils.dart` içine `monthYear`; `app_router.dart` bağlantısı. Test: `test/widget/dashboard/admin_home_test.dart`. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 5 test: AC-13.6, AC-13.13). Dört ana sayfa gerçek yazı tipiyle görüntü olarak üretilip gözle incelendi (360 dp; yönetici ana sayfası 840 dp'de de); kusur görülmedi. Geçici test depoya girmedi. Gerçek cihazda denenmedi. |
| **Tasarım notları** | Sayılar toplama sorgularıyla okunur: bekleyen başvuru, etkin ve askıdaki salon, toplam kullanıcı ve dört rolün kullanıcı sayısı; kayıtlar indirilmez. Bekleyen başvuru sayısı, canlı dinlenen son başvurular değiştiğinde yeniden sayılır. Vurgu yalnızca renkle verilmez: sayının yanında "İnceleme bekliyor" etiketi yer alır. Role göre dağılım grafiğinde dört rol adı da yazar; uzun adlar iki satıra bölünür. Grafik bileşenleri rapor ekranında da kullanılacak biçimde ortak yazıldı; dikey eksen, ölçüm grafiğinde bulunan kusur tekrarlanmasın diye yuvarlak aralıklarla ve yaklaşık dört çizgiyle çizilir. `roles` kaydı yokken kurulum adımını uygulamanın tamamını saran kurulum kapısı (`SetupGate`, P-3.6) göstermeye devam eder; bu ekranda ek iş gerekmedi. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/05` Bölüm 4 ve 10: grafik bileşenleri ve eksendeki ay biçimi ("Ara 2026") eklendi. `docs/modules/dashboard-reporting.md` Bölüm 4 (S38): vurgu etiketi, kartların içeriği, veri yokken gösterilen metin ve sayımların ne zaman yenilendiği eklendi. `docs/prompts/13-dashboard-reporting.md`: Çıktılar'a `report_charts.dart` eklendi. |

### G-087 — Salon raporları (P-13.6)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Kod üretimi |
| **Prompt** | P-13.6 (`docs/prompts/13-dashboard-reporting.md`) |
| **Verilen komut** | Küme 13'ün son promptu. |
| **Çıktı** | `lib/providers/dashboard/report_providers.dart`; `lib/screens/gym/reports_screen.dart` (S37: tarih aralığı seçici, özel aralık formu, dört özet kartı, üç grafik, üç tablo); `lib/widgets/report_charts.dart` (tam sayı ekseni, etiket hizası); `measurement_utils.dart` (`axisStep` kuralı); `app_router.dart` bağlantısı. Test: `test/widget/dashboard/reports_test.dart`, `test/unit/dashboard/router_coverage_test.dart`; `firestore-tests/tests/05-app-flows.test.js` içine küme 13'ün üç senaryosu. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti (bu promptta eklenen 8 test: AC-13.6, AC-13.12, AC-13.16). `cd firestore-tests && npm test`: 94 kural testinin tamamı geçti: ana sayfa sayımları ve dört rapor sorgusu salon ve tarih aralığı koşuluyla kabul ediliyor; başka salonun raporu, salon koşulu olmayan sorgu, başka antrenörün sayımı ve salon yöneticisinin platform sayımları reddediliyor. Rapor ekranı ve dört ana sayfa gerçek yazı tipiyle görüntü olarak üretilip gözle incelendi (360 ve 840 dp; günlük ve aylık görünüm). Gerçek cihazda denenmedi. Emülatör bileşik dizin istemez: `memberships` için eklenen dizin gerçek projeye henüz yüklenmedi; yüklenene kadar gerçek Firebase'de "Yeni üyelik" özeti ile "Yeni üyelikler" ve "Pakete göre satış" raporları hata gösterir, diğer raporlar çalışır. |
| **Tasarım notları** | Dört veri kaynağı ayrı provider'lardan okunur; biri hata verirse yalnızca ona bağlı kartlar hata gösterir. Sorgular ekran açıldığında ve aralık değiştiğinde bir kez çalışır, aşağı çekince yenilenir. Her sorgu salonu ve tarih aralığını içerir ve en fazla 2000 kayıt okur. Kullanıcının okuma yetkisi olmayan kaynağın kartları gösterilmez. Özel aralıkta raporlar "Uygula"ya basılana kadar değişmez; geçersiz aralık uygulanmaz. AC-13.16: yönlendiricide yer tutucu ekran kullanan birinci öncelikli ekran kalmadı; yer tutucuda kalan tek ekran ikinci öncelikli S43 "İşlem kayıtları"dır (testle korunuyor). |
| **Karşılaşılan sorun** | Ekran testlerinin tamamı ilk çalıştırmada geçtiği hâlde görüntü incelemesi iki kusur gösterdi: (1) sayım grafiklerinde dikey eksen yarım adımlarla bölündüğü için eksende "1, 1, 0" yazıyordu; sayım grafiklerinde adım en az 1 oldu. (2) Çubuk grafiklerde tarih etiketleri çubuklarının altında değil, içeri kaymış duruyordu (etiket geniş bir kutuya konup grafiğin içine sığdırılıyordu); etiket artık çubuğunun tam altında, grafiğin sağında yarım etiket kadar yer ayrılıyor. Ayrıca eksen aralığı kuralı iyileştirildi: aralık, ekseni dörde en yakın sayıda parçaya bölen yuvarlak adım olarak seçiliyor (önceki kural çoğu zaman yalnızca iki çizgi veriyordu); ölçüm grafiği aynı işlevi kullandığı için o da yeniden görüntülenip kontrol edildi (düzeltme notu: bu kontrol `52acab9` commit'i atıldıktan hemen sonra yapıldı; kayıt yazılırken henüz yapılmamıştı. Sonuç: ölçüm grafiği değişiklikten etkilenmedi, 82–88 kg ve 72,4–72,8 kg aralıklarında ekseni doğru çiziyor). Geçici görüntü testindeki çift antrenör adı uygulamanın değil, test verisinin hatasıydı. |
| **Sonuç** | Küme 13'ün altı promptu tamamlandı. |
| **Doküman değişikliği** | `docs/modules/dashboard-reporting.md` Bölüm 4 (S37): özel aralık formu, bağımsız veri kaynakları, grafiklerin günlük ve aylık çizimi, tam sayı ekseni ve etiket hizası eklendi. `docs/modules/measurement.md`: eksen aralığı kuralı netleştirildi. `docs/prompts/13-dashboard-reporting.md`: AC-13.9 – AC-13.15 "widget testi, elle", AC-13.16 "birim testi, elle" oldu; AC-13.17 (kural testleri) eklendi. `docs/prompts/README.md` Bölüm 5: küme 13 satırı gerçek dosya adlarıyla güncellendi. |

### G-088 — Otomatik testlerin tamamlanması (P-14.1)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Test ve denetim |
| **Prompt** | P-14.1 (`docs/prompts/14-testing.md`) |
| **Verilen komut** | "bugünü de bitir" (2 Ocak planı: küme 12, 13, 14). Küme 14'ün ilk promptu. |
| **Çıktı** | Denetim sonucu (aşağıda). Eksikler için: `firestore-tests/tests/06-isolation.test.js` (salonlar arası yalıtım, AC-14.7); `lib/repositories/trainer_review_repository.dart` (puan özeti toplama sorgusuyla, BR-APT-15); beş ana sayfa ve rapor testinde taşma testlerinin adı `AC-13.15` oldu; iş kuralı işaretleri: `route_names.dart` (BR-DSH-01), `gym_home_providers.dart` ve `report_providers.dart` (BR-DSH-08), `appointment_repository.dart` (BR-NTF-03, BR-APT-16), `role_navigation.dart` ve `member_home_screen.dart` (BR-GYM-13, BR-APT-17, BR-SUP-09), `firestore.rules` (BR-MSR-05, BR-NTF-07; yalnızca açıklama satırı, kuralın kendisi değişmedi); kural testlerinde kriter atıfları. |
| **Doğrulama** | `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti. `cd firestore-tests && npm test`: 97 kural testinin tamamı geçti. |
| **Denetim sonucu** | (1) Kabul kriterleri: 01 – 14 numaralı kümelerde 200 kriter var; 163'ü otomatik doğrulanıyor ve hepsinin adı kriter koduyla başlayan bir testi (kural testlerinde RT numarası ya da kriter atfı) var. Kalan 37 kriter yalnızca "elle" ya da "komut" işaretlidir. Denetimin başında eksik görünen beş kriter: AC-2.8 (testi vardı; denetim betiği kural testlerindeki kriter adlarını saymıyordu), AC-2.10 (her rol için olumlu senaryolar vardı; atıf eklendi), AC-12.10 (kural testi atfı eklendi), AC-13.15 (taşma testleri başka kriter koduyla adlandırılmıştı; yeniden adlandırıldı), AC-14.7 (yalıtım için derli toplu kural testi yoktu; yazıldı). (2) Kural testleri: `docs/06` Bölüm 9'daki RT-01 – RT-25'in her birinin testi var. (3) İş kuralları: modül dokümanlarında 132 iş kuralı var; 125'inin kodda işareti var. İşareti olmayan 7 kuralın hepsi yapılmayan ikinci öncelikli işlere aittir: BR-AUTH-08 (şifre değiştirme, P-3.7), BR-VIS-09 ve BR-VIS-10 (P-7.5), BR-GYM-12 (P-5.6), BR-MSR-07 (P-11.4), BR-APT-14 (P-8.8), BR-WRK-11 (P-9.5). (4) Test senaryoları: "Birim testi" ya da "Widget testi" ile başlayan 26 senaryonun 25'i bir kabul kriteri testiyle karşılanıyor; karşılanmayan TC-MSR-03 (fark özeti) ikinci öncelikli P-11.4'e aittir. TC-AUTH-13'e hiçbir kriter atıf yapmıyordu; doğrulayıcı kriterlerine (AC-1.6, AC-1.7) atıf eklendi. |
| **Bulunan sapma** | BR-APT-15 puan ortalamasının toplama sorgusuyla hesaplanmasını ister; P-13.1'de kayıtlar indirilip ortalama uygulamada alınıyordu. Toplama sorgusuna (ortalama ve sayım) çevrildi; birim testi ve emülatör testi geçti. Kısmen uygulanmış kurallar: BR-SUP-09 ve BR-APT-17'nin menü öğelerini gizleyen kısmı ile BR-GYM-13'ün menü ve üye ana sayfası kartı kısmı uygulanmıştır; S26'daki Takviye sekmesinin, S28'in ve katalogdaki takviye sekmesinin gizlenmesi uygulanmamıştır. Modül kapatma arayüzü ikinci öncelikli olduğu (P-5.6) ve yazılmadığı için bu durum uygulama içinden oluşturulamaz; yalnızca salon kaydı Firebase konsolundan değiştirilirse görülür. Test raporunda açık sorun olarak yer alacak. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/prompts/01-project-setup.md`: AC-1.6 ve AC-1.7'ye TC-AUTH-13 atfı eklendi. |

### G-089 — Doküman ve kod tutarlılık denetimi (P-14.2)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Denetim |
| **Prompt** | P-14.2 (`docs/prompts/14-testing.md`) |
| **Verilen komut** | Küme 14, sıradaki prompt. |
| **Çıktı** | Fark listesi (aşağıda). Prompt gereği hiçbir fark düzeltilmedi; kodda ve dokümanlarda değişiklik yapılmadı. |
| **Doğrulama** | Dokuz karşılaştırma bir betikle yapıldı; betiğin "fark" dediği her satır elle de kontrol edildi. |
| **Denetim sonucu** | Fark olmayanlar: (1) `collections.dart` ↔ `docs/04` Bölüm 3: 24 koleksiyon, aynı. (2) Modellerin alanları ↔ `docs/04` Bölüm 4: 24 koleksiyon, aynı (iç içe alanlar dahil). (3) Enum değerleri ↔ `docs/04` Bölüm 5: 24 enum, değer kümeleri birebir aynı. (4) `permissions.dart` ve `assets/seed/roles.json` ↔ `docs/06` Bölüm 4: 37 yetki kodu aynı; dört rolün varsayılan yetkileri matrisle aynı (37, 12, 10, 11). (5) `firestore.rules` ↔ `docs/06` Bölüm 6: 24 koleksiyonun hepsinin kural bloğu var, eşleşmeyen yolları reddeden son kural yerinde; kuralların anlamı metin karşılaştırmasıyla değil 97 kural testiyle doğrulanıyor. (6) `route_names.dart` ↔ `docs/05` Bölüm 8: 43 ekranın yolu, adı ve erişim koşulu aynı. (7) `firestore.indexes.json` ↔ `docs/04` Bölüm 7: 34 dizin, aynı. (8) `pubspec.yaml` ↔ `docs/03` Bölüm 9: 15 paket, aynı. |
| **Bulunan fark** | (9) Dosya başlıkları ↔ "Çıktılar": 327 kod dosyasının hepsinin ilk satırında prompt numarası var (AC-14.5 sağlanıyor). Ancak 74 dosyanın başlığında adı geçen bir kümenin "Çıktılar" bölümü o dosyayı saymıyor (toplam 89 dosya–küme çifti; 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 12, 13 ve 14 numaralı kümelerde). Çoğu iki türdendir: sonraki bir kümenin değiştirdiği ortak dosyalar (`app_router.dart`, `app_constants.dart`, `date_utils.dart`, repository'ler gibi) ve "Çıktılar"da klasörüyle değil genel ifadeyle anılan test ve yardımcı dosyaları. Ayrıntılı liste test raporunda yer alacak. |
| **Karar bekleyen** | Prompt "her fark için hangisinin doğru olduğuna ben karar vereceğim; karar verene kadar değişiklik yapma" dediği için düzeltme yapılmadı. Öneri: dosya başlıkları doğrudur (o promptlar o dosyaları gerçekten değiştirdi); on üç kümenin "Çıktılar" bölümüne eksik dosyalar eklenmelidir. Bu yalnızca doküman değişikliğidir. AC-14.4 öğrencinin kararına kadar açık kalır. |
| **Karşılaşılan sorun** | Betik ilk çalıştırmada 26 fark bildirdi; 13'ü yanlış alarmdı: iç içe alanları (`workingHours`, `settings.modules`, plan kalemleri) üst düzey alan saydı ve `docs/03`'te "kaldırılır" diye anılan `cupertino_icons` ile SDK paketlerini eksik paket saydı. Her biri dokümandan okunarak doğrulandı ve betik düzeltildi. |
| **Sonuç** | Fark listesi hazır; öğrencinin kararı bekleniyor. |
| **Doküman değişikliği** | Yok. |

### G-090 — Uçtan uca senaryolar ve elle test listesi (P-14.3)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Test |
| **Prompt** | P-14.3 (`docs/prompts/14-testing.md`) |
| **Verilen komut** | Küme 14, sıradaki prompt. |
| **Çıktı** | `docs/test-report.md` (şimdilik yalnızca Bölüm 8 "Elle test listesi"): test hesapları ve hazırlık adımları; `docs/02` Bölüm 5'teki altı akışın adımları; salonlar arası yalıtım; yükleniyor, hata ve boş durumlar ile görünüm; "elle" işaretli 74 kabul kriteri. Her satırda hangi hesapla ne yapılacağı ve ne görülmesi gerektiği yazar; "Sonuç" sütunu boştur. |
| **Doğrulama** | Listedeki hiçbir adım yapay zekâ aracı tarafından denenmedi. Adımlar dokümanlardan ve yazılan ekranlardan çıkarıldı; öğrenci denedikçe sonuçları bildirecek, bulunan hatalar o zaman düzeltilecek. Akış 5.4'ün altıncı adımı (değerlendirme) ve akış 5.5'in "antrenmanını kaydeder" adımı ikinci öncelikli işlerdir ve yapılmamıştır; listede "kapsam dışı" olarak işaretlidir. |
| **Sonuç** | Liste hazır; öğrencinin denemesi bekleniyor. |
| **Doküman değişikliği** | `docs/test-report.md` oluşturuldu. |

### G-091 — Test raporu ve izlenebilirlik (P-14.4)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Belgeleme |
| **Prompt** | P-14.4 (`docs/prompts/14-testing.md`) |
| **Verilen komut** | Küme 14, sıradaki prompt. |
| **Çıktı** | `docs/test-report.md` (özet; 200 kabul kriterinin doğrulama türü, test dosyası ve durumu; RT-01 – RT-25; iş kuralı ve test senaryosu denetimi; bulunan hatalar ve düzeltmeleri; tutarlılık denetimi; bilinen açık sorunlar; kapsam dışı bırakılanlar; elle test listesi). `docs/traceability.md` (106 gereksinimin ekranı, kümesi, promptu ve durumu; kümelerin kodu, testi ve kabul kriterleri; ödevin zorunlu kriterleri). `docs/prompts/README.md` Bölüm 5: küme 14 satırı. |
| **Doğrulama** | Raporlar yazılmadan hemen önce çalıştırıldı: `flutter analyze` 0 sorun; `flutter test` 670 test geçti; `cd firestore-tests && npm test` 97 test geçti. Raporda "Geçti" yalnızca bu çalıştırmalarda geçen testi olan kriter için yazıldı; elle denenmesi gereken her madde "denenmedi" olarak bırakıldı. İki doküman denetim verilerinden betikle üretildi; tablolar elle yazılmadığı için sayılar denetimle aynıdır. |
| **Bulunan tutarsızlık** | İzlenebilirlik tablosu gözden geçirilirken görüldü: FR-APT-04 (`docs/02`, birinci öncelik) "üye antrenörün profilini, puan ortalamasını ve yorumlarını görür" der; `docs/prompts/08` ise S16 ve S17'deki puan ortalaması ve yorumları ikinci öncelikli P-8.8'e bırakır ve P-8.8 uygulanmamıştır. Gereksinim kısmen karşılanıyor; tabloda "Kısmen" olarak işaretlendi ve açık sorunlara yazıldı. İki doküman çeliştiği için düzeltme yapılmadı; öğrencinin kararı bekleniyor. |
| **Sonuç** | Kabul edildi; commit atıldı. |
| **Doküman değişikliği** | `docs/test-report.md` tamamlandı; `docs/traceability.md` oluşturuldu; `docs/prompts/README.md` Bölüm 5 güncellendi. |

### G-092 — Teslim paketi (P-14.5)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Teslim |
| **Prompt** | P-14.5 (`docs/prompts/14-testing.md`) |
| **Verilen komut** | Küme 14'ün son promptu. |
| **Çıktı** | Yayın APK'sı: `build/app/outputs/flutter-apk/app-release.apk` (76,5 MB; `build/` klasörü depoya girmez). `README.md`: doğrulama sayıları, ekran görüntüleri bölümü, test hesaplarının rolleri (şifresiz), kural testi ve yayın derlemesi komutları, yeni iki dokümanın haritaya eklenmesi, yapılmayan ikinci öncelikli promptların listesi. `docs/02`: ikinci öncelikli on beş gereksinimin teslimdeki durumu öncelik sütununa yazıldı. `docs/05` Bölüm 8: S43 işaretlendi ve ekran kataloğunun teslimdeki durumu eklendi. `docs/test-report.md` ve `docs/traceability.md` yeniden üretildi. |
| **Doğrulama** | `flutter build apk --release` başarıyla bitti (306 saniye). `flutter analyze`: 0 sorun. `flutter test`: tüm testler geçti. APK sanal cihaza ya da telefona kurulup açılmadı (AC-14.10 "elle"; öğrencide). Derleme çıktısında bir uyarı vardı: Cupertino simge yazı tipi bekleniyor ama bulunamıyor. Uygulama yalnızca Material simgelerini kullanır ve `cupertino_icons` paketi bilinçli olarak kaldırılmıştır (`docs/03`, Bölüm 9); uyarı derlemeyi durdurmaz, ancak herhangi bir ekranda eksik simge olup olmadığı yalnızca cihazda görülür. Ekran görüntüleri eklenmedi; README'de yerleri ve dosya adları hazırdır, görüntüleri öğrenci cihazdan alacaktır. |
| **Tasarım notları** | İkinci öncelikli gereksinimler tek tek incelendi, topluca "yapılmadı" yazılmadı: on beşinden on dördü uygulanmamıştır; FR-GYM-14 (askıdaki salon) uygulanmıştır, çünkü salonun listeden çıkarılması ve kurallar önceki kümelerde, askı bandı küme 13'te yazılmıştı. Ekran kataloğunu okuyan test, öncelik hücresine eklenen durum notuna dayanıklı hâle getirildi. |
| **Karşılaşılan sorun** | Bu kaydın commit'inde (`bea52fc`) üretilen test raporuna yanlış bir satır girdi: tutarlılık denetimi "`route_names.dart` ↔ `docs/05` Bölüm 8: 1 fark" diyordu. Fark gerçek değildi: `docs/05`'te S43 satırının öncelik hücresine eklenen "yapılmadı" notu, denetim betiğinin o satırı tanımasını engellemişti. Betik düzeltildi, rapor yeniden üretildi ve düzeltme ayrı bir commit'le gönderildi; rota karşılaştırmasında fark yoktur (43 ekran). |
| **Sonuç** | Küme 14'ün beş promptu uygulandı. Öğrencide kalanlar: elle testler (`docs/test-report.md`, Bölüm 8), P-14.2'deki farkın kararı, FR-APT-04 kararı, yeni dizinin gerçek Firebase projesine yüklenmesi, ekran görüntüleri. |
| **Doküman değişikliği** | `README.md`, `docs/02-functional-requirements.md`, `docs/05-ui-ux-guidelines.md`, `docs/test-report.md`, `docs/traceability.md`, `docs/prompts/README.md` Bölüm 5. |

### G-093 — Elle testte bulunan hata: yeni kayıtta "kurulum tamamlanmadı" ekranı (P-14.3)

| | |
|---|---|
| **Tarih** | 2027-01-02 |
| **Aşama** | Elle test ve düzeltme |
| **Prompt** | P-14.3 (`docs/prompts/14-testing.md`): "Ben denedikçe sonuçları sana bildireceğim; bulduğum hataları düzelt." |
| **Verilen komut** | Öğrencinin bildirimi: platform yöneticisi atanmış ve roller yüklüyken başka bir cihazdan yeni hesap açılınca "Sistem kurulumu henüz tamamlanmadı" ekranı çıkıyor ve öyle kalıyor. Platform yöneticisi ise kurulum ekranını değil ana sayfayı görüyor. |
| **Bulunan kusur** | Hata gerçekti ve küme 03'ün kodundaydı. Kayıt sırasında uygulama `users` kaydını yazar; Firestore bu yazmayı sunucuya ulaşmadan önce yerel olarak bildirir. Uygulama o anda kullanıcıyı "hazır" sayıp rol kaydını (`roles/member`) dinlemeye başlıyordu. Security Rules ise her istekte kullanıcının sunucudaki kaydına bakar; kayıt henüz sunucuda olmadığı için okuma reddediliyordu. Kurulum kapısı bu okuma hatasını "rol kaydı yok" sanıyor ve kurulum mesajını gösteriyordu; reddedilen dinleme yeniden denenmediği için ekran öyle kalıyordu. Uygulama kapatılıp açılınca (kayıt artık sunucuda olduğu için) sorun görünmüyordu. Sahte veritabanı kural uygulamadığı ve gecikme üretmediği için hiçbir otomatik test bunu yakalamamıştı; 30 Aralık'taki ilk denemede de roller henüz yüklü olmadığından aynı ekran "doğru" görünmüştü. |
| **Çıktı** | `lib/repositories/user_repository.dart`: `watchUser`, yeni oluşturulan kaydı sunucu onaylayana kadar yaymaz (`UserSnapshotFilter`). `lib/screens/auth/setup_screen.dart`: rol kaydı okunamadığında kurulum ekranı gösterilmez. Test: `test/unit/auth/user_snapshot_filter_test.dart`, `test/widget/auth/app_session_test.dart` (AC-3.18), `firestore-tests/tests/05-app-flows.test.js` (kayıt anı senaryosu). |
| **Doğrulama** | Emülatörde kuralın davranışı kanıtlandı: sunucuda `users` kaydı olmayan oturumun rol kaydı okuması reddediliyor, kayıt yazılınca kabul ediliyor (98 kural testi geçti). AC-3.18 testi düzeltme geri alınarak çalıştırıldı ve düştü; düzeltmeyle geçti. `flutter analyze`: 0 sorun; `flutter test`: tüm testler geçti. Gerçek cihazda yeni bir hesapla kayıt, yeni sürüm telefona kurulduktan sonra öğrenci tarafından denenecek (TC-AUTH-15). |
| **Karşılaşılan sorun** | (1) Tarayıcı eklentisi bağlı olmadığı için Firebase konsoluna bakılamadı; neden, kod ve kurallar okunarak ve emülatörde denenerek bulundu. (2) Bu düzeltme sırasında kendi yaptığım bir bozukluk fark edildi: P-13.1 ve P-14.1'de dört dosyanın ilk satırına prompt numarası eklerken aralık gösterimi ("P-4.1 – P-4.3" gibi) yanlış yerden bölünmüştü (`user_repository.dart`, `membership_repository.dart`, `appointment_repository.dart`, `gym_repository.dart`). Başlıklar düzeltildi. |
| **Sonuç** | Düzeltildi; commit atıldı. Yeni yayın APK'sı üretilip telefona kurulacak. |
| **Doküman değişikliği** | `docs/modules/auth.md`: BR-AUTH-09 ve TC-AUTH-15 eklendi. `docs/prompts/03-authentication.md`: P-3.1'e `watchUser` notu, AC-3.17 ve AC-3.18 eklendi. |
