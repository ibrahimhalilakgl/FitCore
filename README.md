# YeniFit – Prompt Driven Development (PDD)

Spor Salonu ve Kişisel Antrenör (PT) Yönetim Sistemi. Birden fazla spor salonunun kendi üyelerini, antrenörlerini ve günlük işleyişini aynı mobil uygulama üzerinden yönettiği bir platform.

Uygulama **Prompt Driven Development** yöntemiyle geliştirilmiştir: her özellik `docs/prompts/` klasöründeki numaralı bir prompt kümesinden türetilir. Kod dosyalarının başındaki `// P-x.y` açıklamaları hangi prompttan üretildiklerini, test adlarının başındaki `AC-x.y` kodları hangi kabul kriterini doğruladıklarını gösterir.

- **Teknoloji:** Flutter, Dart, Firebase (Authentication, Cloud Firestore, Security Rules)
- **Platform:** Android
- **Roller:** Platform yöneticisi, salon yöneticisi, antrenör, üye
- **Kapsam:** 24 koleksiyon, 43 ekran (42'si yazıldı), 37 yetki kodu
- **Doğrulama (2 Ocak 2027):** `flutter analyze` 0 sorun; 670 Flutter testi ve 97 Security Rules testi geçiyor. Uygulama üzerinde elle yapılacak testlerin listesi ve sonuçları: [docs/test-report.md](docs/test-report.md), Bölüm 8

## Özellikler

| Özellik | Prompt kümesi |
|---|---|
| Katmanlı mimari, tema, ortak bileşenler, Firebase bağlantısı | [01](docs/prompts/01-project-setup.md) |
| 24 koleksiyonun modelleri, Security Rules, kural testleri, başlangıç verisi | [02](docs/prompts/02-database-implementation.md) |
| Kayıt, giriş, oturum, yetkiye dayalı yönlendirme, role göre menü | [03](docs/prompts/03-authentication.md) |
| Profil, kullanıcı yönetimi, rol yetkilerinin düzenlenmesi, antrenör atama | [04](docs/prompts/04-user-role-management.md) |
| Salon başvurusu ve onayı, salon ayarları ve tema rengi, salona katılma | [05](docs/prompts/05-gym-management.md) |
| Paketler, üyelik verme, dondurma, iptal, kalan süre, ödeme kaydı | [06](docs/prompts/06-membership.md) |
| QR kodla giriş-çıkış, girişte üyelik denetimi, anlık doluluk | [07](docs/prompts/07-check-in.md) |
| Antrenör müsaitliği, randevu talebi ve onayı, çift randevu kilidi, öğrenci ilişkisi | [08](docs/prompts/08-trainer-appointment.md) |
| Egzersiz kataloğu, kişiye özel antrenman programı | [09](docs/prompts/09-workout.md) |
| Takviye kataloğu, kişiye özel takviye planı | [10](docs/prompts/10-supplement.md) |
| Vücut ölçümleri ve gelişim grafiği | [11](docs/prompts/11-measurement.md) |
| Uygulama içi bildirimler, salon ve sistem duyuruları | [12](docs/prompts/12-notification.md) |
| Dört role özgü ana sayfa, salon raporları | [13](docs/prompts/13-dashboard-reporting.md) |
| Bütünleşik test, doküman–kod tutarlılığı, teslim paketi | [14](docs/prompts/14-testing.md) |

Kümelerin güncel durumu ve prompt ↔ dosya ↔ test eşleşmesi: [docs/prompts/README.md](docs/prompts/README.md), Bölüm 5. Gereksinim ↔ ekran ↔ prompt ↔ kod ↔ kabul kriteri zinciri: [docs/traceability.md](docs/traceability.md).

İkinci öncelikli dokuz prompt uygulanmamıştır: şifre değiştirme (P-3.7); işlem kayıtları ekranı (P-4.5); modüller ve salondan ayrılma (P-5.6; bu prompttaki askı bandı küme 13'te yazıldı); kapasite uyarısı ve açık kayıtların kapatılması (P-7.5); değerlendirme ve salonun randevu görünümü (P-8.8); antrenman kaydı ve geçmiş (P-9.5); takviyede modül anahtarına göre gizleme (P-10.5); ölçüm fark özeti (P-11.4); bildirimden ekrana geçiş ve sistem duyurusu (P-12.5). Ayrıntılı liste [docs/test-report.md](docs/test-report.md) Bölüm 7.2'dedir.

## Ekran görüntüleri

Ekran görüntüleri `docs/screenshots/` klasörüne eklenir ve aşağıdaki tabloya bağlanır. Görüntüler uygulama sanal cihazda ya da telefonda çalışırken alınır; henüz eklenmemiştir.

| Ekran | Rol | Dosya |
|---|---|---|
| Giriş (S02) | — | `docs/screenshots/login.png` |
| Üye ana sayfası (S10) | Üye | `docs/screenshots/member-home.png` |
| QR kodum (S15) | Üye | `docs/screenshots/member-qr.png` |
| Ölçümlerim ve gelişim grafiği (S21) | Üye | `docs/screenshots/member-measurements.png` |
| Antrenör ana sayfası (S22) | Antrenör | `docs/screenshots/trainer-home.png` |
| Program düzenleyici (S27) | Antrenör | `docs/screenshots/program-editor.png` |
| Salon ana sayfası (S29) | Salon yöneticisi | `docs/screenshots/gym-home.png` |
| Giriş-çıkış (S35) | Salon yöneticisi | `docs/screenshots/check-in.png` |
| Salon raporları (S37) | Salon yöneticisi | `docs/screenshots/gym-reports.png` |
| Yönetici ana sayfası (S38) | Platform yöneticisi | `docs/screenshots/admin-home.png` |
| Roller ve yetkiler (S42) | Platform yöneticisi | `docs/screenshots/roles.png` |

## Test hesapları

Test hesapları uygulamadan kayıt olunarak oluşturulur; şifreler hiçbir dosyaya yazılmaz. İkinci salon, bir salonun verisinin diğerinden görünmediğini göstermek içindir.

| Hesap | Rol | Salon |
|---|---|---|
| Platform yöneticisi | `super_admin` | — |
| Salon yöneticisi A | `gym_owner` | Salon A |
| Salon yöneticisi B | `gym_owner` | Salon B |
| Antrenör A | `trainer` | Salon A |
| Üye A1, Üye A2 | `member` | Salon A |
| Üye B1 | `member` | Salon B |
| Salonsuz üye | `member` | — |

İlk platform yöneticisi: hesap uygulamadan kayıt edilir, Firebase konsolunda `users/{uid}` kaydının `role` alanı `super_admin` yapılır; uygulama açıldığında "Varsayılan rolleri yükle" adımı dört rolü yetkileriyle oluşturur (`docs/06-authentication-authorization.md`, Bölüm 8). Diğer roller uygulamanın içinden verilir: salon yöneticisi salon başvurusunun onaylanmasıyla, antrenör salon yöneticisinin atamasıyla.

## Dokümanlar

```
docs/
  01 – 06            proje tanımı, gereksinimler, mimari, veritabanı, arayüz, yetkilendirme
  modules/           11 modülün ekranları, iş kuralları ve test senaryoları
  prompts/           PDD prompt kümeleri (tek doğruluk kaynağı), yöntem ve prompt günlüğü
  test-report.md     test sonuçları, açık sorunlar, kapsam dışı bırakılanlar, elle test listesi
  traceability.md    gereksinim → ekran → prompt → kod → kabul kriteri
CLAUDE.md            yapay zekâ aracının her oturumda uyduğu kalıcı kurallar
```

| Doküman | İçerik |
|---|---|
| [01 – Proje Genel Bakış](docs/01-project-overview.md) | Amaç, roller, kapsam, modüller, ödev kriterlerinin karşılanma planı |
| [02 – Fonksiyonel Gereksinimler](docs/02-functional-requirements.md) | Rollerin işleri, numaralı gereksinimler, kullanıcı akışları |
| [03 – Teknik Mimari](docs/03-technical-architecture.md) | Katmanlar, klasör yapısı, kodlama standartları, mimari kararlar |
| [04 – Veritabanı Tasarımı](docs/04-database-design.md) | 24 koleksiyon, alanlar, ilişkiler, bütünlük kuralları |
| [05 – Arayüz ve Kullanıcı Deneyimi](docs/05-ui-ux-guidelines.md) | Tema, ortak bileşenler, 43 ekranın listesi |
| [06 – Kimlik Doğrulama ve Yetkilendirme](docs/06-authentication-authorization.md) | Roller, yetkiler, Security Rules tasarımı |
| [Prompt günlüğü](docs/prompts/prompt-log.md) | Yapay zekâya hangi aşamada hangi komutun verildiği ve sonucu |
| [Test raporu](docs/test-report.md) | Otomatik test sonuçları, her kabul kriterinin durumu, bulunan hatalar, açık sorunlar, elle test listesi |
| [İzlenebilirlik](docs/traceability.md) | Her gereksinimi karşılayan ekran, prompt, kod ve kabul kriterleri |

## Kalite kapısı

Her prompttan sonra:

```bash
flutter analyze
flutter test
```

Security Rules ya da uygulamanın yazma ve sorguları değiştiyse ayrıca kural testleri (Firestore emülatöründe çalışır; Node.js 20 ve Java gerekir):

```bash
cd firestore-tests
npm install
npm test
```

Flutter testlerindeki sahte veritabanı Security Rules uygulamaz; bu yüzden uygulamanın her kümedeki gerçek yazma ve sorguları `firestore-tests/tests/05-app-flows.test.js` içinde emülatörde de denenir.

## Kurulum ve çalıştırma

Gerekenler (geliştirmede kullanılan sürümler `docs/03-technical-architecture.md` Bölüm 10'dadır):

- Flutter 3.50 (Dart 3.14) ve Android SDK
- Bir Android cihaz ya da sanal cihaz (Android 7.0 ve üstü)
- Kuralları yüklemek ve kural testlerini çalıştırmak için Node.js 20 ve Firebase CLI

Adımlar:

```bash
git clone https://github.com/ibrahimhalilakgl/FitCore
cd FitCore
flutter pub get
flutter run
```

Uygulama `yenifit-4b11b` Firebase projesine bağlıdır. Bağlantı ayarları (`lib/firebase_options.dart`, `android/app/google-services.json`) depoda bulunur; bunlar gizli anahtar değil proje tanımlayıcısıdır, verilere erişim Security Rules ile korunur. Uygulamayı çalıştırmak için ek ayar gerekmez.

Başka bir Firebase projesiyle çalıştırmak için:

```bash
firebase login
flutterfire configure --project=<proje-kimliği> --platforms=android --android-package-name=com.yenifit.app
firebase deploy --only firestore --project=<proje-kimliği>
```

Projede Authentication'ın "E-posta/Şifre" yöntemi açık ve Cloud Firestore veritabanı oluşturulmuş olmalıdır. İlk platform yöneticisinin tanımlanması: `docs/06-authentication-authorization.md`, Bölüm 8.

| İş | Komut |
|---|---|
| Statik analiz | `flutter analyze` |
| Testler | `flutter test` |
| Sanal cihazı açma | `flutter emulators --launch <cihaz adı>` |
| Kural testleri | `cd firestore-tests && npm test` |
| Kuralları ve dizinleri yükleme | `firebase deploy --only firestore` |
| Yayın APK'sı | `flutter build apk --release` (çıktı: `build/app/outputs/flutter-apk/app-release.apk`) |
