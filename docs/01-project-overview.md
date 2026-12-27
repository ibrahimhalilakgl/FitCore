# 01 – Proje Genel Bakış

| | |
|---|---|
| **Proje** | YeniFit – Spor Salonu ve Kişisel Antrenör (PT) Yönetim Sistemi |
| **Depo** | https://github.com/ibrahimhalilakgl/FitCore |
| **Doküman sürümü** | 0.3 |
| **Son güncelleme** | 2026-12-20 |
| **Değişiklik** | 0.1 tek salon içindi; 0.2 ile çok salonlu yapıya geçildi, roller yeniden tanımlandı (bkz. prompt günlüğü G-004, G-005). 0.3: kimlik numaraları dersin örnek projesindeki prompt (`P-x.y`) ve kabul kriteri (`AC-x.y`) biçimine uyarlandı (G-006). |

Bu doküman projenin ne olduğunu, kimler için yapıldığını ve neyi kapsayıp neyi kapsamadığını tanımlar. Diğer tüm dokümanlar buradaki kararlara dayanır.

## 1. Amaç

YeniFit, birden fazla spor salonunun aynı mobil uygulama üzerinden kendi üyelerini, antrenörlerini ve günlük işleyişini yönettiği bir platformdur. Her salon sistemi kendine göre özelleştirir ve yalnızca kendi verisini görür.

Uygulama beş ana ihtiyacı karşılar:

- **Üyelik yönetimi:** paketler, üyelik verme, yenileme, dondurma, kalan süre takibi, ödeme kaydı
- **Giriş-çıkış kontrolü:** üyenin QR koduyla salona giriş ve çıkış, girişte üyelik geçerlilik kontrolü, anlık doluluk
- **Birebir antrenör (PT) randevuları:** müsaitlik, randevu talebi, onay, iptal
- **Kişiye özel antrenman ve takviye programları**
- **Vücut ölçüm geçmişi ve gelişim takibi**

## 2. Çözülen problem

| Bugünkü durum | YeniFit ile |
|---|---|
| Üyelik bitiş tarihleri ve ödemeler defterde veya Excel'de tutuluyor; gözden kaçıyor | Üyelik durumu ve ödemeler merkezi olarak kayıtlı; kalan gün ve yakında bitecek üyelikler görünür |
| Üyeliği bitmiş kişi salona girebiliyor; kimin içeride olduğu bilinmiyor | Girişte QR okutulur, üyelik otomatik kontrol edilir; içerideki kişi sayısı anlık görünür |
| PT randevuları telefon veya mesajla ayarlanıyor; çakışma ve unutma oluyor | Antrenör müsaitliğini tanımlar, üye boş saatten randevu ister, aynı saate ikinci randevu alınamaz |
| Programlar kâğıtla veya mesajla veriliyor; geçmişi kayboluyor | Her üyenin programı uygulamada; eski programlar saklanır |
| Ölçümler düzenli kaydedilmiyor; gelişim görülemiyor | Ölçümler tarihli kaydedilir, grafikle gösterilir |
| Her salon ayrı bir yazılım arıyor | Salon başvurur, onaylanır, kendi ayarlarıyla aynı uygulamayı kullanır |

## 3. Roller

| Rol | Kod | Kim | Sorumluluğu |
|---|---|---|---|
| Platform yöneticisi | `super_admin` | Sistemin sahibi | Salon başvurularını onaylar, salonları ve tüm kullanıcıları yönetir, rollerin yetkilerini düzenler, ortak katalogları yönetir |
| Salon yöneticisi | `gym_owner` | Salon sahibi ya da yöneticisi | Kendi salonunu özelleştirir; paket, üyelik, ödeme, giriş-çıkış, antrenör ataması, duyuru ve salon raporları |
| Antrenör | `trainer` | Salonda çalışan kişisel antrenör | Müsaitlik ve randevular; kendi öğrencilerinin programı, takviye planı ve ölçümleri |
| Üye | `member` | Uygulamaya kayıt olan kullanıcı | Salon seçer; üyeliğini, QR kodunu, randevularını, programlarını ve ölçümlerini yönetir |

Her rolün yaptığı işlerin tam listesi: `02-functional-requirements.md`, Bölüm 2.

Rol kuralları:

- Uygulamadan kayıt olan her kullanıcı `member` rolüyle başlar.
- Salon yöneticisi olmak için kullanıcı salon başvurusu yapar; platform yöneticisi onaylayınca rolü `gym_owner` olur.
- Antrenör rolünü, salon yöneticisi kendi salonundaki bir kullanıcıya verir.
- Hiçbir kullanıcı kendi rolünü değiştiremez.
- Bir kullanıcının aynı anda tek rolü vardır ve tek salona bağlıdır.
- Her yetki iki yerde uygulanır: arayüzde (ekran ve menü görünürlüğü) ve Firestore Security Rules'ta.

Ayrıntı: `06-authentication-authorization.md`.

## 4. Çok salonlu yapı ve özelleştirme

Her salon bir "kiracı"dır. Salona ait her kayıt `gymId` alanını taşır ve Security Rules bir kullanıcının yalnızca kendi salonunun kayıtlarına erişmesine izin verir.

Salon yöneticisinin özelleştirebildikleri:

| Alan | İçerik |
|---|---|
| Salon profili | Ad, açıklama, şehir, adres, telefon, çalışma saatleri |
| Görünüm | Tema rengi; salonun üyeleri ve antrenörleri uygulamayı bu renkte görür |
| Paketler | Salona özel üyelik paketleri, süreleri ve fiyatları |
| Kurallar | Salon kapasitesi, üyelik dondurma hakkı (gün), randevu iptal süresi (saat), ders süresi (dakika) |
| Modüller | PT randevu ve takviye modüllerini açıp kapatma |
| Katalog | Ortak kataloğa ek olarak salona özel egzersiz ve takviye kayıtları |

## 5. Kapsam

### 5.1 Kapsam içi

Bölüm 6'daki on bir modülün tamamı.

### 5.2 Kapsam dışı

| Konu | Yerine ne yapılıyor |
|---|---|
| Gerçek ödeme (sanal POS) entegrasyonu | Ödemeyi salon yöneticisi elle kaydeder |
| Turnike donanım entegrasyonu | QR kod telefon kamerasıyla okutulur; kamera yoksa elle giriş yapılır |
| Görsel yükleme (logo, profil fotoğrafı) | Ad baş harfleri ve tema rengi kullanılır (bkz. Bölüm 9) |
| Push bildirim (FCM) | Bildirimler uygulama içinde gösterilir |
| PT ders kredisi takibi | Randevular ders hakkından düşülmez; PT ücreti ödeme kaydı olarak girilebilir |
| Bir kullanıcının aynı anda birden fazla salona üyeliği | Kullanıcı tek salona bağlıdır; salon değiştirebilir |
| Anlık mesajlaşma | Yok |
| Beslenme planı ve kalori takibi | Yok (yalnızca takviye planı var) |
| Web yönetim paneli | Yok; tüm roller mobil uygulamayı kullanır |

## 6. Modüller

| # | Modül | Kod | Kapsam | Koleksiyonlar | Modül dokümanı |
|---|---|---|---|---|---|
| 1 | Kimlik doğrulama | AUTH | Kayıt, giriş, çıkış, şifre sıfırlama, oturum yönetimi | `users` | `modules/auth.md` |
| 2 | Kullanıcı ve rol yönetimi | USR | Profil, kullanıcı yönetimi, rol atama, rol yetkileri, işlem kayıtları | `users`, `roles`, `audit_logs` | `modules/user-role-management.md` |
| 3 | Salon yönetimi | GYM | Salon başvurusu ve onayı, salon profili, özelleştirme, salona katılma | `gyms`, `gym_applications` | `modules/gym-management.md` |
| 4 | Üyelik ve ödeme | MBR | Paketler, üyelik verme/yenileme/dondurma/iptal, kalan süre, ödeme kaydı | `membership_packages`, `memberships`, `payments` | `modules/membership.md` |
| 5 | Giriş-çıkış | VIS | QR ile giriş ve çıkış, üyelik kontrolü, doluluk, giriş geçmişi | `gym_visits` | `modules/check-in.md` |
| 6 | Antrenör ve randevu | APT | Antrenör profili, müsaitlik, randevu, öğrenci ilişkisi, değerlendirme | `trainer_profiles`, `trainer_availability`, `trainer_clients`, `appointments`, `appointment_slots`, `trainer_reviews` | `modules/trainer-appointment.md` |
| 7 | Antrenman | WRK | Egzersiz kataloğu, kişiye özel program, antrenman kaydı | `exercises`, `workout_programs`, `program_exercises`, `workout_logs` | `modules/workout.md` |
| 8 | Takviye | SUP | Takviye kataloğu, kişiye özel takviye planı | `supplements`, `supplement_plans` | `modules/supplement.md` |
| 9 | Vücut ölçümü | MSR | Ölçüm girişi, geçmiş, gelişim grafiği | `body_measurements` | `modules/measurement.md` |
| 10 | Bildirim ve duyuru | NTF | Uygulama içi bildirimler, salon ve sistem duyuruları | `notifications`, `announcements` | `modules/notification.md` |
| 11 | Ana sayfa ve raporlama | DSH | Role göre ana sayfa, salon ve sistem raporları | Diğer modüllerin koleksiyonlarını okur | `modules/dashboard-reporting.md` |

Toplam 24 koleksiyon ve 43 ekran. Koleksiyonların alanları ve ilişkileri: `04-database-design.md`. Ekran listesi: `05-ui-ux-guidelines.md`, Bölüm 8.

## 7. Teknoloji özeti

| Katman | Teknoloji |
|---|---|
| Mobil uygulama | Flutter, Dart |
| Durum yönetimi | Riverpod |
| Sayfa yönlendirme | go_router |
| Kimlik doğrulama | Firebase Authentication (e-posta ve şifre) |
| Veritabanı | Cloud Firestore |
| Yetkilendirme | Firestore Security Rules; yetkiler `roles` koleksiyonundan okunur |
| Hedef platform | Android |
| Sürüm kontrol | Git, GitHub |
| Geliştirme yaklaşımı | Prompt Driven Development (PDD) |

Mimari, klasör yapısı ve paket seçimleri: `03-technical-architecture.md`.

## 8. Ödev kriterleri ve karşılanma planı

| Kriter | Bu projedeki hedef | Ayrıntı |
|---|---|---|
| En az 15 tablo veya koleksiyon | 24 koleksiyon | `04` |
| En az 15 ekran | 43 ekran | `05`, Bölüm 8 |
| Online backend, mock veri yok | Tüm veri Firebase üzerinde | `03` |
| Authentication | Firebase Authentication | `06`, Bölüm 2 |
| Authorization, backend'de de uygulanmış | Firestore Security Rules | `06`, Bölüm 6 |
| Çoklu rol | 4 rol; role göre farklı ana sayfa ve menü | `06`, Bölüm 3–4 |
| Merkezi rol ve yetki yönetimi | Yetkiler `roles` koleksiyonunda; hem uygulama hem Security Rules aynı kaydı okur | `06`, Bölüm 4 |
| İşlem bazında yetkilendirme (CRUD) | Koleksiyon ve işlem bazında kural tablosu | `06`, Bölüm 6 |
| Loading, error ve empty state | Her veri ekranında zorunlu ortak bileşenler | `05`, Bölüm 5 |
| Android veya iOS | Android | `03` |
| PDD dokümantasyonu | `docs/` klasörünün tamamı | Bölüm 11 |
| Prompt'ların takip edilebilmesi | `prompts/` dokümanları, `prompts/prompt-log.md` ve izlenebilirlik tablosu | Bölüm 11 |

## 9. Varsayımlar ve kısıtlar

- Firebase'in ücretsiz (Spark) planı kullanılır. Bunun iki sonucu vardır:
  - Cloud Functions yoktur. İş kuralları uygulama katmanında ve Security Rules'ta uygulanır; zamanlanmış işler (örneğin süresi dolan üyeliğin kapatılması) ilgili kullanıcı uygulamayı açtığında yapılır.
  - Cloud Storage kullanılamaz (ücretli plan gerektirir). Bu yüzden görsel yükleme yoktur.
- Uygulama internet bağlantısıyla çalışır; çevrimdışı kullanım hedeflenmez.
- Arayüz dili Türkçedir. Kod, koleksiyon adları ve alan adları İngilizcedir.
- Dokümanların içeriği Türkçe, dosya adları İngilizcedir.
- Geliştirme Windows üzerinde yapıldığı için iOS derlemesi test edilmez.

## 10. Geliştirme önceliği

Gereksinimler iki önceliğe ayrılır (`02`, her gereksinimin yanında yazar):

- **Ö1 (çekirdek):** Önce bunlar geliştirilir. Ö1 tamamlandığında ödevin tüm zorunlu kriterleri karşılanmış olur.
- **Ö2 (ikinci öncelik):** Ö1 bittikten sonra, süre kalırsa geliştirilir. Örnekler: antrenör değerlendirmesi, antrenman kaydı, işlem kayıtları ekranı, modül açıp kapatma.

## 11. Doküman haritası

```
docs/
├── 01-project-overview.md               Projenin tanımı, roller, kapsam
├── 02-functional-requirements.md        Rol işleri ve numaralı gereksinimler
├── 03-technical-architecture.md         Mimari, klasör yapısı, kodlama standartları
├── 04-database-design.md                24 koleksiyon, alanlar, ilişkiler
├── 05-ui-ux-guidelines.md               Tasarım kuralları ve 43 ekranın listesi
├── 06-authentication-authorization.md   Kimlik doğrulama, yetkiler, Security Rules tasarımı
├── modules/                             Modül başına bir doküman (Bölüm 6)
└── prompts/
    ├── README.md                        Yöntem, prompt şablonu, genel kurallar, izlenebilirlik tablosu
    ├── 01-…  –  14-….md                 14 prompt kümesi: numaralı promptlar ve kabul kriterleri
    └── prompt-log.md                    Verilen her komutun kaydı
```

Kimlik numaraları:

| Önek | Anlamı | Tanımlandığı yer |
|---|---|---|
| `FR-<MODÜL>-nn` | Fonksiyonel gereksinim | `02` |
| `NFR-nn` | Fonksiyonel olmayan gereksinim | `02` |
| `S-nn` | Ekran | `05` |
| `BR-<MODÜL>-nn` | İş kuralı | Modül dokümanları |
| `TC-<MODÜL>-nn` | Test senaryosu | Modül dokümanları |
| `RT-nn` | Security Rules test senaryosu | `06`, Bölüm 9 |
| `P-x.y` | Prompt: yapay zekâya verilen komut (x: küme, y: sıra) | `prompts/` |
| `AC-x.y` | Kabul kriteri: promptun sonucunun nasıl doğrulanacağı | `prompts/` |
| `G-nnn` | Prompt günlüğü kaydı | `prompts/prompt-log.md` |

Çalışma kuralları:

1. Bir modülün kodu, o modülün `modules/` ve `prompts/` dokümanı yazılıp onaylanmadan üretilmez.
2. Kod üretimi için yapay zekâya verilen komutlar, ilgili `prompts/` dokümanındaki numaralı promptlardır (`P-x.y`); sırayla, birer birer verilir.
3. Kod ile doküman çelişirse önce doküman güncellenir, sonra kod.
4. Yapay zekâya verilen her komut ve sonucu `prompts/prompt-log.md` dosyasına işlenir.
5. Her kod dosyasının ilk satırında üretildiği promptun numarası, her testin adında doğruladığı kabul kriterinin kodu yer alır. Böylece koddan prompta, prompttan gereksinime gidilebilir.
