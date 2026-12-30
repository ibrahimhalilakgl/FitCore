# 05 – Salon Yönetimi

**Amaç:** Bir salonun başvuru ve onayla sisteme girmesi, salon yöneticisinin salonunu özelleştirmesi ve kullanıcıların bir salona katılması.

**Bağlam:** P-3.1 `GymRepository`, P-3.2 `currentGymProvider`, P-2.2 `Gym` ve `GymApplication` modelleri, P-2.7 `gyms` ve `gym_applications` kuralları, P-2.6 toplu yazma yardımcıları, P-1.3 tema. Dayanılan dokümanlar: `modules/gym-management.md` (tamamı), `docs/01` Bölüm 4, `docs/04` Bölüm 4.4 ve 4.5, `docs/06` Bölüm 6.2, 6.3 ve 7.1, `docs/05` Bölüm 2.

**Karşılanan gereksinimler:** FR-GYM-01 – FR-GYM-14. **Ekranlar:** S11, S12, S13, S30, S39, S40.

## Promptlar

### P-5.1 – Salon başvurusu
```text
lib/repositories/gym_application_repository.dart: kullanıcının başvurusunu canlı dinleme
(kayıt kimliği kullanıcının uid'si; bir kullanıcının tek başvurusu olur, BR-GYM-02),
submit(...), resubmit(...), withdraw().
- Başvuruyu yalnızca bir salona bağlı olmayan kullanıcı yapabilir (BR-GYM-01).
- Reddedilen başvuru aynı kayıt üzerinden yeniden gönderilir: durum "pending" olur, ret
  nedeni temizlenir; bekleyen başvuru geri çekilince kayıt silinir (BR-GYM-03).
S13 Salon başvurusu ekranını modules/gym-management.md Bölüm 4'teki duruma göre değişen
tabloya göre yaz: başvuru yoksa form; bekliyorsa özet ve "Başvuruyu geri çek"; reddedildiyse
ret nedeni ve dolu form. Şehir, app_constants.dart'taki il listesinden seçilir. Doğrulama
kuralları aynı dokümanın Bölüm 6'sındadır.
test/widget/gym/ altında başvuru formu testini yaz.
```

### P-5.2 – Başvuruların incelenmesi
```text
GymApplicationRepository'ye duruma göre başvuru listesi, approve(application) ve
reject(application, reason) ekle.
- approve tek toplu yazmadır (BR-GYM-05; docs/06 Bölüm 7.1): gyms kaydı GymSettings.defaults(),
  varsayılan tema rengi, her gün 07:00–23:00 çalışma saati ve currentOccupancy 0 ile
  oluşturulur; başvuru "approved" yapılır; başvuranın users kaydında role = gym_owner ve
  gymId yazılır; başvurana gym_application_result bildirimi; gym.approved işlem kaydı.
- reject (BR-GYM-06): başvuru "rejected" ve ret nedeni; bildirim; gym.rejected işlem kaydı.
- Başvuru bu arada sonuçlandıysa işlem yapılmaz: "Bu başvuru zaten sonuçlandırılmış."
S39 Salon başvuruları ekranını yaz: Bekleyen / Onaylanan / Reddedilen süzgeci; satırda salon
adı, şehir, başvuran ve tarih; ayrıntıda "Onayla" (onay penceresi) ve "Reddet" (neden
zorunlu).
```

### P-5.3 – Salon listesi, detayı ve salona katılma
```text
GymRepository'ye etkin salonların listesi, ada göre önek araması ve şehre göre süzme ekle.
UserRepository'ye joinGym(gymId) ekle (BR-GYM-11): kullanıcının gymId alanı boş ve salon
"active" olmalı; bekleyen salon başvurusu olan kullanıcı katılamaz (BR-GYM-04).
S11 Salon listesi: arama, şehir süzgeci; satırda salonun tema renginde baş harf avatarı, ad,
şehir, bugünkü çalışma saatleri.
S12 Salon detayı: ad, açıklama, adres, telefon, haftalık çalışma saatleri, paketler (paket
listesi P-6.2'de bağlanacak; şimdilik boş durum göster). Kullanıcının salonu yoksa "Bu salona
katıl" (onay penceresi); bu salona bağlıysa "Salonunuz" etiketi; başka salona bağlıysa
"Başka bir salona bağlısınız." notu.
```

### P-5.4 – Salon ayarları ve tema rengi
```text
GymRepository'ye updateSettings(gym) ekle. İstek ownerId, status ve applicationId alanlarını
içermez; ad değişince nameLower da güncellenir (BR-GYM-14).
S30 Salon ayarları ekranını tek form, dört bölüm olarak yaz: Profil; Görünüm (sekiz hazır
renk, seçilen renk bu ekranda anında önizlenir; BR-GYM-08); Çalışma saatleri (her gün için
açılış, kapanış ve "kapalı" anahtarı; BR-GYM-09); Kurallar (kapasite, dondurma hakkı, randevu
iptal süresi, ders süresi). Sınırlar modules/gym-management.md Bölüm 6'dadır. "Kaydet" tüm
bölümleri birlikte kaydeder. Kural değişikliği geriye dönük uygulanmaz: mevcut randevuların
süresi değişmez (BR-GYM-10).
lib/app.dart: tohum rengi currentGymProvider'dan al; salon yoksa varsayılan renk. Salonun rengi
değişince uygulama, salonun tüm kullanıcılarında yeniden giriş gerektirmeden yeniden
renklensin (FR-GYM-07).
Çalışma saati doğrulaması için saf işlev yaz: "HH:mm" metinleri dakikaya çevrilerek
karşılaştırılır.
```

### P-5.5 – Salonlar ve askıya alma
```text
GymRepository'ye tüm salonların (etkin ve askıda) listesi, suspend(gymId) ve
reactivate(gymId) ekle; ikisi de işlem kaydıyla (gym.suspended, gym.reactivated) aynı toplu
yazmada yapılır.
S40 Salonlar ekranını yaz: ada göre arama; satırda ad, şehir, durum etiketi; ayrıntıda salon
bilgileri, yöneticisinin adı ve e-postası, kayıt tarihi; "Askıya al" / "Yeniden aç" (onay
penceresi).
Askıdaki salon S11'de görünmez (BR-GYM-07).
```

### P-5.6 – Modüller, salondan ayrılma ve askı bandı (Ö2)
```text
- S30'a "Modüller" bölümü ekle: PT randevu ve takviye anahtarları. Kapalı modülün menü
  öğeleri ve ana sayfa kartları salonun kullanıcılarından gizlenir; veriler silinmez
  (FR-GYM-09, BR-GYM-13).
- Salondan ayrılma (FR-GYM-13, BR-GYM-12): S05'e "Salondan ayrıl" işlemi. Etkin ya da
  dondurulmuş üyeliği veya bekleyen ya da onaylı, gelecekteki randevusu olan üye ayrılamaz.
  Ayrılırken etkin antrenör ilişkileri aynı toplu yazmada sonlandırılır.
- Askıdaki salonun kullanıcılarına ana sayfada "Salonunuz geçici olarak askıya alınmıştır."
  bandı (FR-GYM-14).
```

## Kabul Kriterleri

- **AC-5.1** Salonsuz kullanıcı geçerli bilgilerle başvurunca kayıt `pending` olur ve S13 durum kartını gösterir (TC-GYM-01). — elle
- **AC-5.2** Başvuru formu eksik ya da geçersiz alanlarla gönderilince alan altında hata görünür ve kayıt oluşmaz (TC-GYM-02). — widget testi
- **AC-5.3** Bekleyen başvuru geri çekilince kayıt silinir; reddedilen başvuru yeniden gönderilince aynı kayıt `pending` olur ve ret nedeni temizlenir (TC-GYM-03, TC-GYM-06). — birim testi
- **AC-5.4** Onay toplu yazması beş kaydı birlikte yazar: `gyms`, `gym_applications`, `users`, `notifications`, `audit_logs` (BR-GYM-05). — birim testi
- **AC-5.5** Onaylanan kullanıcı yeniden giriş yapmadan salon yöneticisi ana sayfasına geçer (TC-GYM-04). — elle
- **AC-5.6** Nedensiz ret engellenir; nedenle retten sonra başvuran nedeni görür (TC-GYM-05). — widget testi, elle
- **AC-5.7** Yeni salonun ayarları `docs/04` Bölüm 4.4'teki varsayılanlarla, her gün 07:00–23:00 çalışma saatiyle ve doluluk 0 ile oluşur. — birim testi
- **AC-5.8** Çalışma saati doğrulaması: kapanış açılıştan önceyse hata; "kapalı" günde saat denetlenmez (BR-GYM-09). — birim testi
- **AC-5.9** Kural alanları sınır dışı değerle kaydedilemez (TC-GYM-08). — widget testi
- **AC-5.10** Salon yöneticisi tema rengini değiştirince kendi ekranı ve salonun üyesinin açık oturumu yeni renge döner (TC-GYM-07). — widget testi, elle
- **AC-5.11** Üye salon arar, şehre göre süzer ve bir salona katılır; `gymId` atanır (TC-GYM-09). — elle
- **AC-5.12** Bir salona bağlı üye başka salonun detayında "Bu salona katıl" düğmesini görmez (TC-GYM-10). — widget testi
- **AC-5.13** Askıya alınan salon S11'de görünmez (TC-GYM-11). — birim testi
- **AC-5.14** Kural testleri: askıdaki salonda üyelik oluşturma; salon yöneticisinin `status` ya da `ownerId` alanını değiştirmesi; başka salonun kaydını güncellemesi; başkası adına başvuru oluşturma — hepsi reddedilir (TC-GYM-12 – TC-GYM-15). Ayrıca uygulamanın salon listesi, salona katılma, salon ayarları ve askıya alma işlemlerinde yaptığı yazma ve sorgular emülatörde kurallardan geçer (olumlu senaryolar, `firestore-tests/tests/05-app-flows.test.js`). — kural testi

## Kapsam Dışı

- Salon logosu ya da fotoğraf yükleme, salon silme, şubeler, harita ve konum.
- Paketlerin yönetimi (küme 06).

## Çıktılar

`lib/repositories/gym_application_repository.dart`, `lib/repositories/gym_repository.dart` (ek), `lib/repositories/user_repository.dart` (ek), `lib/providers/gym/*`, `lib/screens/member/gym_list_screen.dart`, `lib/screens/member/gym_detail_screen.dart`, `lib/screens/member/gym_application_screen.dart`, `lib/screens/gym/gym_settings_screen.dart`, `lib/screens/admin/gym_applications_screen.dart`, `lib/screens/admin/gyms_screen.dart`, `lib/app.dart` (tema bağlantısı), `test/unit/gym/*`, `test/widget/gym/*`
