# 01 – Proje Kurulumu

**Amaç:** Yalnızca doküman içeren depoyu; katmanlı klasör yapısı, teması, ortak bileşenleri ve Firebase bağlantısı olan, emülatörde açılan bir Flutter iskeletine dönüştürmek.

**Bağlam:** Depoda `docs/`, `README.md` ve `CLAUDE.md` var; kod yok. Aşağıdaki ön koşullar tamamlanmış olmalı. Dayanılan dokümanlar: `docs/03` (tamamı), `docs/05` (tamamı), `docs/06` Bölüm 4.1 (yetki kodları).

**Karşılanan gereksinimler:** NFR-01, NFR-02, NFR-03, NFR-06, NFR-07.

## Ön koşullar

Geliştirme ortamı 20 Aralık 2026'da kuruldu ve bir deneme uygulaması sanal cihazda çalıştırılarak doğrulandı (prompt günlüğü G-007; sürümler: `docs/03`, Bölüm 10):

- [x] Flutter SDK kurulu; `flutter doctor` Android için hata göstermiyor.
- [x] Android SDK ve bir Android sanal cihazı (`YeniFit_Pixel_8`) hazır.
- [x] Firebase CLI ve FlutterFire CLI kurulu.

Öğrencinin kendi Google hesabıyla yapacakları:

- [x] Terminalde `firebase login` ile giriş yapıldı (27 Aralık 2026).
- [x] Firebase konsolunda Spark planında bir proje oluşturuldu: "YeniFit", proje kimliği `yenifit-4b11b` (27 Aralık 2026, prompt günlüğü G-010).
- [x] Projede Authentication açıldı ve "E-posta/Şifre" yöntemi etkinleştirildi.
- [x] Projede Cloud Firestore veritabanı üretim modunda oluşturuldu (konum `europe-west3`, Frankfurt).

## Promptlar

### P-1.1 – Proje, paketler ve klasör yapısı
```text
Depo kökünde Flutter projesi oluştur: proje adı "yenifit", kuruluş "com.yenifit", yalnızca
Android platformu. Mevcut docs/, README.md ve CLAUDE.md dosyalarına dokunma.
- Android uygulama kimliğini "com.yenifit.app", uygulama adını "YeniFit" yap.
- Varsayılan sayaç örneğini kaldır.
- docs/03 Bölüm 9'daki paketleri ekle; listede olmayan paket ekleme.
- analysis_options.yaml: flutter_lints; avoid_print, prefer_const_constructors ve
  require_trailing_commas kurallarını aç.
- docs/03 Bölüm 3'teki lib/ ve test/ klasörlerini oluştur.
- .gitignore dosyasına şunları ekle: firestore-tests/node_modules/, *service-account*.json,
  .claude/settings.local.json, android/.kotlin/
```

### P-1.2 – Sabitler ve hata türleri
```text
lib/core/constants/ altında:
- collections.dart: docs/04 Bölüm 3'teki 24 koleksiyon adı (static const).
- permissions.dart: docs/06 Bölüm 4.1'deki 37 yetki kodu; her birinin aynı tablodaki Türkçe
  açıklaması; dört gruba (platform, salon, antrenör, üye) göre listeler; altı platform
  yetkisinin ayrı listesi.
- app_constants.dart: "global" sabiti, sayfa boyutu (20), 81 il listesi.
- app_strings.dart: ortak düğme metinleri ("Kaydet", "Vazgeç", "Yeniden dene"...), ortak hata
  mesajları (docs/03 Bölüm 7) ve doğrulama mesajları (docs/05 Bölüm 6).

lib/core/errors/ altında:
- app_failure.dart: docs/03 Bölüm 7'deki yedi AppFailure türü; her biri kullanıcıya
  gösterilecek Türkçe mesajı taşır.
- failure_mapper.dart: FirebaseAuthException ve FirebaseException hatalarını AppFailure'a
  çevirir. Authentication kodlarının mesajları docs/06 Bölüm 2.5'teki tabloyla aynı olsun;
  permission-denied → PermissionFailure, unavailable ve network hataları → NetworkFailure.
```

### P-1.3 – Tema ve biçimlendirme
```text
lib/core/theme/ altında:
- app_theme.dart: verilen tohum renkten (ColorScheme.fromSeed) açık ve koyu Material 3
  ThemeData üreten işlev.
- spacing.dart: 4, 8, 12, 16, 24, 32 dp sabitleri.
- theme_colors.dart: sekiz hazır tema rengi ve varsayılan renk (docs/05 Bölüm 2.1); beş durum
  anlamı (olumlu, dikkat, bilgi, olumsuz, pasif) için açık ve koyu temada okunabilir renkler
  (docs/05 Bölüm 2.2).

lib/core/utils/ altında:
- formatters.dart: para ("1.500,00 ₺"), doluluk ("34 / 100"), kalan gün metni.
- date_utils.dart: docs/05 Bölüm 10'daki tarih, kısa tarih, saat, tarih-saat ve göreli zaman
  biçimleri. Biçimler cihaz diline göre değil her zaman tr_TR'ye göre üretilir.
```

### P-1.4 – Doğrulayıcılar
```text
lib/core/utils/validators.dart: yalnızca static metotlardan oluşan Validators sınıfı.
Her metot String? alır; geçerliyse null, değilse docs/05 Bölüm 6'daki Türkçe mesajı
döndürür (TextFormField.validator ile doğrudan uyumlu).
- requiredField, email, password (en az 8 karakter, en az bir harf ve bir rakam),
  confirmPassword(value, other), fullName (3–60 karakter), phone (isteğe bağlı; girilirse
  başında 0 olmadan 10 hane), numberRange(value, min, max, {isRequired}), maxLength(value, n),
  minLength(value, n, message).
- parseDecimal(String) → double?: virgül ve noktayı ondalık ayırıcı olarak kabul eder.
test/unit/core/validators_test.dart dosyasını yaz.
```

### P-1.5 – Ortak bileşenler
```text
lib/widgets/ altında docs/05 Bölüm 4'teki tabloda yer alan bileşenlerin tamamını yaz:
AsyncValueView, LoadingView, ErrorState, EmptyState, PermissionGate, AppTextField,
AppDropdown, AppDateField, PrimaryButton, SecondaryButton, StatusChip, StatCard,
SectionHeader, InfoBanner, UserAvatar, SearchField, FilterChipsBar, ConfirmDialog.
- AsyncValueView<T>: AsyncValue<T> alır; yükleniyor → LoadingView, hata → ErrorState
  ("Yeniden dene" geri çağrısıyla), boş → EmptyState, veri → builder. "Boş mu" koşulunu
  çağıran verir; liste olmayan veriler için de kullanılabilir.
- PermissionGate(permission, child): şimdilik Set<String> döndüren geçici bir provider'ı
  okur; yetki varsa child'ı, yoksa hiçbir şey göstermez. Gerçek provider P-3.2'de bağlanır.
- PrimaryButton: isLoading true iken ilerleme göstergesi gösterir ve tıklanamaz.
- StatusChip: metin ve beş durum anlamından biri; rengi theme_colors.dart'tan alır.
- SearchField: yazma durduktan 400 ms sonra onChanged çağırır.
- Renk, boşluk ve metinleri düz değer olarak yazma; tema, spacing.dart ve app_strings.dart
  kullan.
test/widget/common/ altında AsyncValueView, EmptyState, ErrorState, StatusChip ve
PermissionGate testlerini yaz.
```

### P-1.6 – Firebase bağlantısı ve uygulama girişi
```text
- flutterfire configure ile lib/firebase_options.dart dosyasını üret (Firebase proje
  kimliğini bana sor).
- lib/main.dart: Firebase'i başlat, tr_TR tarih verisini yükle, uygulamayı ProviderScope ile
  sar.
- lib/app.dart: MaterialApp.router; varsayılan tema rengi (turuncu), açık ve koyu tema,
  Türkçe yerelleştirme, debug bandı kapalı, başlık "YeniFit". Yönlendirici şimdilik yalnızca
  logo ve ilerleme göstergesi içeren geçici bir açılış ekranı içersin.
- firebase.json, .firebaserc, her isteği reddeden geçici bir firestore.rules ve boş bir
  firestore.indexes.json oluştur.
- AndroidManifest.xml: internet ve kamera izinleri. En düşük SDK sürümünü paketlerin
  gerektirdiği değere ayarla.
- README.md dosyasına kurulum ve çalıştırma adımlarını ekle.
```

## Kabul Kriterleri

- **AC-1.1** `flutter analyze` 0 sorun, `flutter test` yeşil. — komut
- **AC-1.2** Uygulama emülatörde açılır, Firebase başlatılır ve açılış ekranı görünür. — elle
- **AC-1.3** `lib/` klasör yapısı `docs/03` Bölüm 3 ile aynıdır. — elle
- **AC-1.4** `collections.dart` 24 koleksiyon adını, `permissions.dart` 37 yetki kodunu ve 6 platform yetkisini içerir; adlar dokümanlarla harfi harfine aynıdır. — birim testi
- **AC-1.5** `pubspec.yaml` içinde `docs/03` Bölüm 9'daki liste dışında paket yoktur. — elle
- **AC-1.6** `Validators.email('a@b')` hata, `'a@b.com'` null döner (TC-AUTH-13). — birim testi
- **AC-1.7** `Validators.password('abc12')` ve `'abcdefgh'` hata, `'abcd1234'` null döner (TC-AUTH-13). — birim testi
- **AC-1.8** `Validators.phone('')` null, `'5321234567'` null, `'05321234567'` hata döner. — birim testi
- **AC-1.9** `parseDecimal('72,5')` ve `parseDecimal('72.5')` aynı değeri döndürür. — birim testi
- **AC-1.10** 1500 değeri "1.500,00 ₺" olarak; 9 Aralık 2026 tarihi "9 Aralık 2026" ve "09.12.2026" olarak biçimlenir; saat, tarih-saat, kalan süre, doluluk ve göreli zaman `docs/05` Bölüm 10'daki örneklerle aynı biçimdedir. — birim testi
- **AC-1.11** Authentication hata kodları `docs/06` Bölüm 2.5'teki mesajlara; Firestore'un `permission-denied` kodu `PermissionFailure`, `unavailable` kodu `NetworkFailure` türüne çevrilir. — birim testi
- **AC-1.12** `AsyncValueView` dört durumda doğru bileşeni gösterir: yükleniyor, hata ("Yeniden dene" düğmesiyle), boş, veri. — widget testi
- **AC-1.13** `PermissionGate` yetki varken içeriğini gösterir, yokken hiçbir şey göstermez. — widget testi
- **AC-1.14** Tema, sekiz hazır rengin her biriyle açık ve koyu modda üretilir. — birim testi
- **AC-1.15** Depoda servis hesabı anahtarı ya da şifre yoktur. — elle
- **AC-1.16** `requiredField`, `confirmPassword`, `fullName`, `numberRange`, `maxLength` ve `minLength` doğrulayıcıları geçerli değerde null, geçersiz değerde `docs/05` Bölüm 6'daki mesajı döndürür. — birim testi
- **AC-1.17** `EmptyState` başlık, açıklama ve işlem düğmesini; `ErrorState` mesajı ve "Yeniden dene" düğmesini gösterir ve düğmeler geri çağrıyı tetikler; `StatusChip` metnini anlamına karşılık gelen renkle gösterir. — widget testi

## Kapsam Dışı

- Modeller, repository'ler ve Security Rules içeriği (küme 02).
- Giriş ekranları ve gerçek yönlendirme (küme 03).

## Çıktılar

`pubspec.yaml`, `analysis_options.yaml`, `lib/main.dart`, `lib/app.dart`, `lib/firebase_options.dart`, `lib/core/constants/*`, `lib/core/errors/*`, `lib/core/theme/*`, `lib/core/utils/validators.dart`, `lib/core/utils/formatters.dart`, `lib/core/utils/date_utils.dart`, `lib/widgets/*`, `firebase.json`, `.firebaserc`, `firestore.rules` (geçici), `firestore.indexes.json` (boş), `test/unit/core/*`, `test/widget/common/*`
