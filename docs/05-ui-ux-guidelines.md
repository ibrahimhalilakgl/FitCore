# 05 – Arayüz ve Kullanıcı Deneyimi Kuralları

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `01-project-overview.md`, `02-functional-requirements.md`, `03-technical-architecture.md` |

Bu doküman tüm ekranların uyacağı görsel ve davranışsal kuralları ve 43 ekranın listesini tanımlar. Amaç, farklı zamanlarda üretilen ekranların tek elden çıkmış gibi görünmesi ve davranmasıdır.

## 1. Tasarım ilkeleri

1. **Önce en sık yapılan iş.** Her ana sayfa, o rolün günde en çok yaptığı işi tek dokunuşla açar: üye için QR kodu, salon yöneticisi için giriş-çıkış, antrenör için bugünkü randevular.
2. **Durum her zaman görünür.** Üyelik durumu, randevu durumu, kalan gün gibi bilgiler renkli etiketle ve metinle birlikte gösterilir.
3. **Hiçbir ekran boş kalmaz.** Veri yoksa kullanıcıya ne yapabileceği söylenir.
4. **Geri alınamayan iş onay ister.** İptal, silme, rol değişikliği ve askıya alma onay penceresiyle yapılır.
5. **Yetkisi olmayan görmez.** Kullanıcının yapamayacağı işlemin düğmesi pasif gösterilmez, hiç gösterilmez.

## 2. Tema

Material 3 kullanılır. Renk şeması tek bir tohum renkten (`ColorScheme.fromSeed`) üretilir.

### 2.1 Tema rengi

Kullanıcı bir salona bağlıysa tohum renk salonun `themeColor` değeridir; değilse varsayılan renk kullanılır. Salon yöneticisi aşağıdaki hazır renklerden birini seçer:

| Ad | Kod |
|---|---|
| Turuncu (varsayılan) | `#F4511E` |
| Kırmızı | `#D32F2F` |
| Pembe | `#C2185B` |
| Mor | `#7B1FA2` |
| Lacivert | `#303F9F` |
| Mavi | `#1976D2` |
| Turkuaz | `#00897B` |
| Yeşil | `#388E3C` |

Açık ve koyu tema desteklenir; kullanıcı Ayarlar ekranından "sistem", "açık" ya da "koyu" seçer. Renkler kod içinde doğrudan yazılmaz; `Theme.of(context).colorScheme` üzerinden alınır.

### 2.2 Durum renkleri

Durum etiketleri (`StatusChip`) her zaman metin içerir; anlam yalnızca renkle verilmez.

| Anlam | Renk | Kullanıldığı durumlar |
|---|---|---|
| Olumlu | Yeşil | Üyelik "Etkin", randevu "Onaylandı", salon "Etkin" |
| Bekliyor / dikkat | Amber | Randevu "Bekliyor", başvuru "Bekliyor", üyelik "7 gün kaldı" ve altı |
| Bilgi | Mavi | Üyelik "Donduruldu", randevu "Tamamlandı", program "Taslak" |
| Olumsuz | Kırmızı | Üyelik "İptal edildi", randevu "Reddedildi", randevu "Gelmedi", salon "Askıda" |
| Pasif | Gri | Üyelik "Süresi doldu", randevu "İptal edildi", "Arşivlendi", "Pasif" |

### 2.3 Yazı, boşluk ve köşe

| Konu | Kural |
|---|---|
| Yazı | Material 3 `TextTheme`; ekran başlığı `titleLarge`, bölüm başlığı `titleMedium`, gövde `bodyMedium`, yardımcı metin `bodySmall` |
| Boşluk | Yalnızca 4, 8, 12, 16, 24, 32 dp (`core/theme/spacing.dart`) |
| Ekran kenar boşluğu | 16 dp |
| Kart | 12 dp köşe yarıçapı, 16 dp iç boşluk |
| Simge | Material Icons; aynı kavram her ekranda aynı simgeyle gösterilir |

## 3. Gezinme yapısı

Her rolün kendi alt menüsü vardır. Alt menüye sığmayan ekranlar "Menü" sekmesinde listelenir. Menü öğeleri kullanıcının yetkilerine göre süzülür; yetkisi olmayan öğeyi görmez.

| Rol | Alt menü sekmeleri | "Menü" sekmesindekiler |
|---|---|---|
| Üye | Ana Sayfa, Program, QR Kodum, Randevular, Menü | Üyeliğim, Antrenörler, Takviye Planım, Ölçümlerim, Duyurular, Salonlar, Salon Başvurusu, Profil, Ayarlar |
| Antrenör | Ana Sayfa, Randevular, Öğrenciler, Menü | Müsaitlik, Katalog, Duyurular, Profil, Ayarlar |
| Salon yöneticisi | Ana Sayfa, Üyeler, Giriş-Çıkış, Raporlar, Menü | Paketler, Antrenörler, Salon Ayarları, Katalog, Duyurular, Profil, Ayarlar |
| Platform yöneticisi | Ana Sayfa, Başvurular, Salonlar, Kullanıcılar, Menü | Roller ve Yetkiler, Katalog, Duyurular, İşlem Kayıtları, Profil, Ayarlar |

Ek kurallar:

- Bildirimler ekranı, her ana sayfanın üst çubuğundaki zil simgesinden açılır; okunmamış bildirim sayısı rozet olarak gösterilir.
- Salonu olmayan üyenin alt menüsünde yalnızca Ana Sayfa ve Menü bulunur; ana sayfası salon seçmeye yönlendirir.
- Salonun kapattığı modüle ait öğeler (PT randevu, takviye) o salonun kullanıcılarına gösterilmez.
- Ayrıntı ve form ekranları alt menüsüz, geri okuyla açılır.
- "Menü" sekmesi ayrı bir ekran değil, gezinme öğesidir; Bölüm 8'deki 43 ekrana dahil değildir. Rotaları: `/member/menu`, `/trainer/menu`, `/gym/menu`, `/admin/menu`; her biri yalnızca kendi rolüne açıktır.
- Bir üyenin salonu yoksa "Menü" sekmesinde salona bağlı öğeler (Üyeliğim, Antrenörler, Takviye Planım) gösterilmez.

## 4. Ortak bileşenler

Aşağıdaki bileşenler `lib/widgets/` altında bir kez yazılır ve tüm ekranlarda kullanılır. Bir ekran bu bileşenlerin işini kendi içinde yeniden yazmaz.

| Bileşen | İşi |
|---|---|
| `AsyncValueView` | `AsyncValue`'yu açar; yükleniyor, hata, boş ve veri durumlarından uygun olanı gösterir |
| `LoadingView` | Ortalanmış ilerleme göstergesi |
| `ErrorState` | Hata simgesi, mesaj ve "Yeniden dene" düğmesi |
| `EmptyState` | Simge, başlık, açıklama ve isteğe bağlı işlem düğmesi |
| `PermissionGate` | İçeriğini yalnızca kullanıcıda verilen yetki varsa gösterir |
| `AppTextField`, `AppDropdown`, `AppDateField` | Etiketli, doğrulamalı form alanları |
| `PrimaryButton`, `SecondaryButton` | İşlem düğmeleri; işlem sürerken ilerleme göstergesi gösterir ve tıklanamaz |
| `StatusChip` | Renkli durum etiketi (Bölüm 2.2) |
| `StatCard` | Ana sayfa ve raporlardaki sayı kartı: simge, değer, etiket |
| `SectionHeader` | Bölüm başlığı ve isteğe bağlı "Tümünü gör" bağlantısı |
| `InfoBanner` | Ekran üstü bilgi ya da uyarı bandı |
| `UserAvatar` | Ad baş harflerinden oluşan yuvarlak avatar |
| `SearchField` | Yazma durduktan 400 ms sonra arama yapan arama alanı |
| `FilterChipsBar` | Yatay kaydırılan süzgeç etiketleri |
| `ConfirmDialog` | Başlık, açıklama, "Vazgeç" ve işlem düğmesinden oluşan onay penceresi |

Bir modüle özgü olup birden fazla ekranda kullanılan bileşenler de bu klasörde durur ve ilgili prompt kümesinin "Çıktılar" bölümünde listelenir: ölçüm görünümü ve formu (`MeasurementView`, S21 ve S26), bildirim zili (`NotificationBell`, dört ana sayfa), ana sayfa kartı ve kart ızgarası (`DashboardCard`, `AsyncDashboardCard`, `DashboardGrid`, `SuspendedGymBanner`; dört ana sayfa ve rapor ekranı), çubuk ve çizgi grafik (`SimpleBarChart`, `SimpleLineChart`; yönetici ana sayfası ve rapor ekranı).

## 5. Yükleniyor, hata ve boş durumlar

Veri gösteren her ekran bu üç durumu ele alır (NFR-01). Bunun için veri `AsyncValueView` ile gösterilir.

| Durum | Gösterim |
|---|---|
| Yükleniyor | İlk yüklemede `LoadingView`. Veri varken yenileniyorsa eski veri ekranda kalır. |
| Ana sayfa kartı | `AsyncValueView` küçük gösterimle (`compact`) kullanılır: yüklenirken küçük ilerleme göstergesi; hatada hata simgesi, mesaj ve "Yeniden dene". Böylece bir kartın hatası yalnızca o kartta görünür. |
| Hata | `ErrorState`: `03`, Bölüm 7'deki mesaj ve "Yeniden dene" düğmesi |
| Boş | `EmptyState`: ne olmadığını ve kullanıcının ne yapabileceğini söyleyen metin |
| Arama ya da süzgeç sonucu boş | "Aramanızla eşleşen kayıt bulunamadı." ve süzgeci temizleme düğmesi |

Boş durum metni örnekleri (her ekranın kendi metni modül dokümanında yazar):

| Ekran | Başlık | Açıklama ve işlem |
|---|---|---|
| Üye ana sayfası, salonu yok | "Henüz bir salona bağlı değilsiniz" | "Salonunuzu seçerek başlayın." — "Salon seç" |
| Üyeliğim, üyelik yok | "Etkin üyeliğiniz yok" | "Üyelik için salonunuzun yönetimine başvurun." |
| Randevular (antrenör), talep yok | "Bekleyen randevu talebi yok" | "Yeni talepler burada görünür." |
| Paketler, paket yok | "Henüz paket tanımlamadınız" | "Üyelik verebilmek için önce paket ekleyin." — "Paket ekle" |

Kullanıcı işlemi sırasında (kaydet, onayla): düğme ilerleme göstergesine döner ve form kilitlenir; başarıda kısa bir bilgi mesajı, hatada hata mesajı gösterilir.

## 6. Formlar ve doğrulama

1. Her alanın etiketi vardır; zorunlu olmayan alanların etiketinde "(isteğe bağlı)" yazar.
2. Doğrulama gönder düğmesine basıldığında yapılır; hata gösterildikten sonra alan değiştikçe yeniden doğrulanır.
3. Hata mesajı ilgili alanın altında gösterilir (NFR-03).
4. Alan türüne uygun klavye açılır (e-posta, sayı, telefon).
5. Tarih ve saat elle yazılmaz; seçiciyle seçilir.
6. Kaydedilmemiş değişiklik varken ekrandan çıkılmak istenirse onay sorulur.

Ortak doğrulama kuralları ve mesajları (`core/utils/validators.dart`):

| Kural | Mesaj |
|---|---|
| Zorunlu alan boş | "Bu alan zorunludur." |
| E-posta biçimi hatalı | "Geçerli bir e-posta adresi girin." |
| Şifre 8 karakterden kısa ya da harf ve rakam içermiyor | "Şifre en az 8 karakter olmalı, en az bir harf ve bir rakam içermelidir." |
| Şifre tekrarı farklı | "Şifreler eşleşmiyor." |
| Ad soyad 3 karakterden kısa | "Ad soyad en az 3 karakter olmalıdır." |
| Telefon 10 haneli değil | "Telefon numarasını başında 0 olmadan 10 hane olarak girin." |
| Sayı aralık dışında | "Değer {en az} ile {en çok} arasında olmalıdır." |
| Metin çok uzun | "En fazla {n} karakter girebilirsiniz." |
| Bitiş başlangıçtan önce | "Bitiş, başlangıçtan sonra olmalıdır." |

Alanlara özgü sınırlar modül dokümanlarında yazar.

## 7. Duyarlı tasarım

Uygulama 360 dp ile 840 dp arası genişliklerde ve hem dikey hem yatay konumda taşma olmadan çalışır (NFR-02).

| Kural | Uygulama |
|---|---|
| Kırılma noktası | 600 dp altı tek sütun; 600 dp ve üstü kart ızgaraları iki sütun |
| Form genişliği | Geniş ekranda formlar en fazla 560 dp genişliğinde ve ortalanmış |
| Kaydırma | Her ekranın gövdesi kaydırılabilir; klavye açıldığında alanlar görünür kalır |
| Sabit ölçü | Metin içeren kutulara sabit yükseklik verilmez |
| Uzun metin | Tek satırlık yerlerde üç nokta ile kesilir; satır içi öğeler `Expanded` ya da `Flexible` ile sarılır |
| Yazı ölçeği | Sistem yazı boyutu 1,3 katına çıkarıldığında taşma olmaz |
| Güvenli alan | Ekran gövdesi `SafeArea` içindedir |
| Izgara | Kart ızgaraları sütun sayısıyla değil en büyük kart genişliğiyle tanımlanır |

## 8. Ekran kataloğu

"Yetki" sütunu ekranı açmak için gereken yetki kodudur (`06`, Bölüm 4). "Rol" yazan satırlarda ekran yalnızca o rolün ana sayfasıdır. "Oturum" oturum açmış her kullanıcı, "Misafir" oturum açmamış kullanıcı demektir.

### 8.1 Ortak ekranlar

| No | Ekran | Rota | Yetki | Modül | Öncelik |
|---|---|---|---|---|---|
| S01 | Açılış | `/splash` | — | AUTH | Ö1 |
| S02 | Giriş | `/login` | Misafir | AUTH | Ö1 |
| S03 | Kayıt | `/register` | Misafir | AUTH | Ö1 |
| S04 | Şifre sıfırlama | `/forgot-password` | Misafir | AUTH | Ö1 |
| S05 | Profil | `/profile` | Oturum | USR | Ö1 |
| S06 | Bildirimler | `/notifications` | Oturum | NTF | Ö1 |
| S07 | Ayarlar | `/settings` | Oturum | AUTH | Ö1 |
| S08 | Duyurular | `/announcements` | Oturum | NTF | Ö1 |
| S09 | Katalog (egzersiz ve takviye) | `/catalog` | `catalog.manage_gym` ya da `catalog.manage_global` | WRK, SUP | Ö1 |

### 8.2 Üye ekranları

| No | Ekran | Rota | Yetki | Modül | Öncelik |
|---|---|---|---|---|---|
| S10 | Üye ana sayfası | `/member` | Rol: `member` | DSH | Ö1 |
| S11 | Salon listesi | `/gyms` | `gym.join` | GYM | Ö1 |
| S12 | Salon detayı | `/gyms/:gymId` | `gym.join` | GYM | Ö1 |
| S13 | Salon başvurusu | `/gym-application` | `gym.apply` | GYM | Ö1 |
| S14 | Üyeliğim | `/member/membership` | `membership.read_own` | MBR | Ö1 |
| S15 | QR kodum ve giriş geçmişi | `/member/qr` | `visit.read_own` | VIS | Ö1 |
| S16 | Antrenörler | `/member/trainers` | `appointment.create` | APT | Ö1 |
| S17 | Antrenör detayı ve randevu alma | `/member/trainers/:trainerId` | `appointment.create` | APT | Ö1 |
| S18 | Randevularım | `/member/appointments` | `appointment.create` | APT | Ö1 |
| S19 | Antrenman programım | `/member/program` | `program.read_own` | WRK | Ö1 |
| S20 | Takviye planım | `/member/supplements` | `supplement_plan.read_own` | SUP | Ö1 |
| S21 | Ölçümlerim | `/member/measurements` | `measurement.manage_own` | MSR | Ö1 |

### 8.3 Antrenör ekranları

| No | Ekran | Rota | Yetki | Modül | Öncelik |
|---|---|---|---|---|---|
| S22 | Antrenör ana sayfası | `/trainer` | Rol: `trainer` | DSH | Ö1 |
| S23 | Müsaitlik | `/trainer/availability` | `availability.manage_own` | APT | Ö1 |
| S24 | Randevular | `/trainer/appointments` | `appointment.respond` | APT | Ö1 |
| S25 | Öğrencilerim | `/trainer/clients` | `client.manage_own` | APT | Ö1 |
| S26 | Öğrenci detayı | `/trainer/clients/:memberId` | `client.manage_own` | APT, WRK, SUP, MSR | Ö1 |
| S27 | Program düzenleyici | `/trainer/clients/:memberId/programs/:programId` | `program.manage` | WRK | Ö1 |
| S28 | Takviye planı düzenleyici | `/trainer/clients/:memberId/supplement-plans/:planId` | `supplement_plan.manage` | SUP | Ö1 |

S27 ve S28 yeni kayıt için de kullanılır: `:programId` ya da `:planId` yerine `new` yazılır (`/trainer/clients/u1/programs/new`); kayıt ilk kez kaydedilince ekran o kayıtla çalışmaya devam eder.

### 8.4 Salon yöneticisi ekranları

| No | Ekran | Rota | Yetki | Modül | Öncelik |
|---|---|---|---|---|---|
| S29 | Salon ana sayfası | `/gym` | Rol: `gym_owner` | DSH | Ö1 |
| S30 | Salon ayarları | `/gym/settings` | `gym.manage_own` | GYM | Ö1 |
| S31 | Paketler | `/gym/packages` | `package.manage` | MBR | Ö1 |
| S32 | Üyeler | `/gym/members` | `membership.manage` | MBR | Ö1 |
| S33 | Üye detayı | `/gym/members/:memberId` | `membership.manage` | MBR, USR | Ö1 |
| S34 | Üyelik ve ödeme formu | `/gym/members/:memberId/membership` | `membership.manage` | MBR | Ö1 |
| S35 | Giriş-çıkış | `/gym/check-in` | `visit.manage` | VIS | Ö1 |
| S36 | Antrenör yönetimi | `/gym/trainers` | `trainer.assign` | USR, APT | Ö1 |
| S37 | Salon raporları | `/gym/reports` | `report.view_gym` | DSH | Ö1 |

### 8.5 Platform yöneticisi ekranları

| No | Ekran | Rota | Yetki | Modül | Öncelik |
|---|---|---|---|---|---|
| S38 | Yönetici ana sayfası | `/admin` | Rol: `super_admin` | DSH | Ö1 |
| S39 | Salon başvuruları | `/admin/applications` | `gym.review` | GYM | Ö1 |
| S40 | Salonlar | `/admin/gyms` | `gym.review` | GYM | Ö1 |
| S41 | Kullanıcı yönetimi | `/admin/users` | `user.manage_all` | USR | Ö1 |
| S42 | Roller ve yetkiler | `/admin/roles` | `role.manage` | USR | Ö1 |
| S43 | İşlem kayıtları | `/admin/audit-logs` | `audit.read` | USR | Ö2 – yapılmadı |

Teslimde (2 Ocak 2027) 43 ekranın 42'si yazılmıştır. İkinci öncelikli tek ekran olan S43 yazılmamıştır; rotası kayıtlıdır ve yer tutucu ekran gösterir. Birinci öncelikli ekranların içindeki ikinci öncelikli bölümler (ör. S18'de "Değerlendir", S19'da antrenman kaydı, S07'de şifre değiştirme, S30'da modül anahtarları) de yazılmamıştır; liste `test-report.md` Bölüm 7.2'dedir.

Ekleme ve düzenleme formlarının bir kısmı ayrı ekran değil, ilgili ekranın içinde açılan alt sayfadır (paket, müsaitlik aralığı, duyuru, ölçüm, katalog kaydı). Bunlar yukarıdaki sayıya dahil değildir. Her ekranın içeriği ve davranışı ilgili modül dokümanında tanımlanır.

## 9. Geri bildirim ve onay

| Durum | Gösterim |
|---|---|
| İşlem başarılı | Altta kısa bilgi mesajı: "Üyelik verildi." |
| İşlem başarısız | Altta hata mesajı; form açık ve dolu kalır |
| Geri alınamayan işlem | `ConfirmDialog`; işlem düğmesinde ne olacağı yazar ("Üyeliği iptal et"), "Evet" ya da "Tamam" yazmaz |
| Neden gerektiren işlem (ret, iptal) | Onay penceresinde zorunlu neden alanı |
| Uzun liste | Sona yaklaşıldığında sonraki sayfa yüklenir; altta ilerleme göstergesi |

## 10. Biçimler

| Veri | Biçim | Örnek |
|---|---|---|
| Tarih | Gün ay yıl | 9 Aralık 2026 |
| Kısa tarih | `dd.MM.yyyy` | 09.12.2026 |
| Ay | Kısa ay adı ve yıl (grafik ekseni) | Ara 2026 |
| Saat | 24 saat | 14:30 |
| Tarih ve saat | Gün ay, saat | 9 Aralık 14:30 |
| Para | Binlik nokta, ondalık virgül, sonda simge | 1.500,00 ₺ |
| Kalan süre | Gün sayısı | "12 gün kaldı", "Bugün bitiyor", "3 gün önce bitti" |
| Bildirim zamanı | Göreli: 1 dakikadan yeni "Az önce"; 1 saatten yeni dakika; aynı gün içinde saat; önceki gün "Dün"; daha eski gün ve ay (yıl farklıysa yıl da) | "Az önce", "5 dk önce", "3 sa önce", "Dün", "3 Aralık", "3 Aralık 2025" |
| Doluluk | Kişi / kapasite | 34 / 100 |
| Süre | Saat ve dakika; bir saatten kısaysa yalnızca dakika | "1 sa 25 dk", "45 dk" |
| Gün seçici | Kısa gün adı ve ayın günü | "Çar 20" |
| Ölçüm değeri | Değer ve birim; ondalık virgül; yüzde işareti başta | "72,5 kg", "%18,5", "94 cm" |
| Gün ve saat | Gün ay, kısa gün adı, saat | "20 Ocak Çar, 10:00" |

## 11. Erişilebilirlik

- Dokunma hedefleri en az 48×48 dp'dir (NFR-07).
- Yalnızca simgeden oluşan düğmelerin açıklama metni (`tooltip`) vardır.
- Durum bilgisi yalnızca renkle verilmez; metin de içerir.
- Metinler tema renk şemasının karşıt renkleriyle yazılır (`onSurface`, `onPrimary`).

## 12. Metin dili

- Arayüz Türkçedir; kullanıcıya "siz" diye hitap edilir.
- Düğme metinleri işi söyler: "Üyelik ver", "Randevu iste", "Kaydet".
- Hata mesajı ne olduğunu ve mümkünse ne yapılacağını söyler; teknik hata kodu gösterilmez.
- Rollerin arayüzdeki adları: Platform Yöneticisi, Salon Yöneticisi, Antrenör, Üye.
