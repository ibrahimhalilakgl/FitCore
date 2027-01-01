# Modül: Antrenör ve Randevu (APT)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.6, `04` Bölüm 4.10–4.15 ve Bölüm 5, `05`, `06` Bölüm 6.4 |
| **Prompt dokümanı** | `prompts/08-trainer-appointment.md` |

## 1. Amaç ve kapsam

Antrenörün kendini tanıtması ve müsaitliğini belirlemesi; üyenin antrenör bulup boş saatten randevu istemesi; randevunun onaylanması, iptali ve tamamlanması; antrenör ile öğrencisi arasındaki ilişkinin kurulması; antrenörün değerlendirilmesi.

| Kapsam içi | Kapsam dışı |
|---|---|
| Antrenör profili ve haftalık müsaitlik | Tek seferlik izin günü ya da tatil tanımlama |
| Boş saat üretimi, randevu talebi | Tekrarlayan (haftalık sabit) randevu |
| Onay, ret, iptal, tamamlandı, gelmedi | PT ders kredisi ve ücret takibi |
| Aynı saate çift randevunun engellenmesi | Grup dersleri |
| Antrenör–öğrenci ilişkisi | Randevu öncesi otomatik hatırlatma |
| Değerlendirme ve puan ortalaması | |

## 2. Gereksinimler

FR-APT-01 – FR-APT-16 (`02`, Bölüm 3.6).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `trainer_profiles` | Antrenörün herkese görünen profili |
| `trainer_availability` | Haftalık müsaitlik aralıkları |
| `appointments` | Randevular |
| `appointment_slots` | Dolu saatlerin kilidi (`03`, K-10) |
| `trainer_clients` | Antrenör–öğrenci ilişkisi |
| `trainer_reviews` | Değerlendirmeler |
| `gyms` | `settings.sessionDurationMinutes`, `settings.appointmentCancelHours`, `settings.modules.ptAppointments` okunur |
| `memberships` | Talep sırasında geçerli üyelik aranır |

Boş saat üretimi `core/utils/slot_utils.dart` içinde saf işlev olarak yazılır ve birim testleriyle doğrulanır.

## 4. Ekranlar

### S05 – Profil, antrenör bölümü

Antrenörün profil ekranında ek bölüm: tanıtım yazısı, uzmanlık alanları (çoklu seçim), deneyim yılı, "Yeni öğrenci kabul ediyorum" anahtarı.

### S23 – Müsaitlik

- Haftanın yedi günü başlık olarak; her günün altında o günün aralıkları (başlangıç–bitiş).
- "Aralık ekle" ve aralığa dokununca düzenleme alt sayfada açılır: gün, başlangıç saati, bitiş saati, etkin anahtarı. Aralık silinebilir.
- Ekranın üstünde salonun ders süresi bilgi olarak gösterilir: "Randevular {n} dakikalık dilimler hâlinde açılır."
- Boş durum: "Müsaitlik tanımlamadınız" — "Üyelerin randevu isteyebilmesi için müsait olduğunuz saatleri ekleyin." — "Aralık ekle".

### S16 – Antrenörler

- Salonun etkin antrenörleri ada göre listelenir.
- Arama: ada göre. Süzgeç: uzmanlık alanı.
- Satır: avatar, ad, uzmanlık alanları, puan ortalaması ve değerlendirme sayısı; yeni öğrenci kabul etmiyorsa "Yeni öğrenci almıyor" etiketi.
- Boş durum: "Salonunuzda henüz antrenör yok".

### S17 – Antrenör detayı ve randevu alma

- Profil: ad, tanıtım yazısı, uzmanlık alanları, deneyim yılı, puan ortalaması.
- Yorumlar: son 5 değerlendirme (Ö2).
- Randevu alma: bugünden başlayan 14 günlük yatay gün seçici; seçilen günün boş saatleri düğme olarak gösterilir (BR-APT-02).
- Saat seçilince onay alt sayfası açılır: gün, saat, süre ve isteğe bağlı not alanı — "Randevu iste".
- Seçilen günde boş saat yoksa: "Bu gün için boş saat yok."
- Üyenin geçerli üyeliği yoksa saatler yerine bilgi bandı gösterilir: "Randevu isteyebilmek için geçerli bir üyeliğiniz olmalı."

### S18 – Randevularım

- İki sekme: Yaklaşan (bekleyen ve onaylı, gelecekteki) ve Geçmiş.
- Satır: antrenör adı, gün ve saat, durum etiketi.
- Yaklaşan randevuda "İptal et"; iptal süresi geçmişse düğme yerine "İptal süresi doldu" notu.
- Tamamlanmış ve değerlendirilmemiş randevuda "Değerlendir" (Ö2): 1–5 yıldız ve yorum.
- Boş durum (Yaklaşan): "Yaklaşan randevunuz yok" — "Antrenör bul".

### S24 – Randevular (antrenör)

- Üç sekme: Talepler (bekleyen), Yaklaşan (onaylı, gelecekteki), Geçmiş.
- Talep satırı: üye adı, gün ve saat, üyenin notu; "Onayla" ve "Reddet" (not isteğe bağlı).
- Yaklaşan satırı: "İptal et" (neden zorunlu).
- Saati geçmiş onaylı randevu Geçmiş sekmesinin üstünde "İşaretlenmeyi bekliyor" başlığı altında gösterilir: "Tamamlandı" ve "Gelmedi".
- Boş durum (Talepler): "Bekleyen randevu talebi yok".

### S25 – Öğrencilerim

- Antrenörün etkin öğrencileri ada göre listelenir. Arama: ada göre.
- Satır: avatar, ad, ilişkinin başlangıç tarihi.
- Boş durum: "Henüz öğrenciniz yok" — "Bir üyenin randevusunu onayladığınızda o üye öğrenciniz olur."

### S26 – Öğrenci detayı

- Üst bölüm: öğrencinin adı, telefonu, ilişkinin başlangıç tarihi; menüde "Öğrenci ilişkisini sonlandır". (Ad ve başlangıç tarihi `trainer_clients` kaydından, telefon üyenin `users` kaydından gelir; telefonu görmek `user.read_gym` yetkisi ister ve bu yetki antrenörün varsayılan yetkileri arasındadır, `06` Bölüm 4.2. Üye telefon girmediyse satır gösterilmez.)
- Sekmeler: Program (`modules/workout.md`), Takviye (`modules/supplement.md`), Ölçümler (`modules/measurement.md`), Randevular (bu öğrenciyle geçmiş ve yaklaşan randevular).
- Üye antrenörün etkin öğrencisi değilse üst bölüm ve sekmeler gösterilmez: ilişki sonlanmışsa "Bu üye artık öğrenciniz değil.", hiç ilişki kurulmamışsa "Bu üye öğrenciniz değil" yazar. Ekran açıkken ilişki sonlanırsa içerik kendiliğinden bu metne döner.

### S36 – Antrenör yönetimi, öğrenci ve randevu bölümü

Antrenör ayrıntısında (ekranın geri kalanı: `modules/user-role-management.md`):

- Öğrencileri: liste; "Öğrenci ata" (salonun üyeleri arasında arama) ve satırda "İlişkiyi sonlandır".
- Randevuları (Ö2): yaklaşan randevular; satırda "İptal et" (neden zorunlu).

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-APT-01 | Bir antrenörün aynı gündeki müsaitlik aralıkları çakışamaz. Bitiş saati başlangıçtan sonra olmalıdır. |
| BR-APT-02 | Boş saat üretimi: seçilen günün haftanın gününe ait etkin aralıklar alınır; her aralık başından itibaren salonun ders süresi kadar dilimlere bölünür (aralığa tam sığmayan son dilim atılır); `appointment_slots` içinde kaydı olan ve başlangıcı şu andan önce olan dilimler çıkarılır. Randevu bugün ile bugün + 13 gün arasında istenebilir. |
| BR-APT-03 | Randevu talebi için: üyenin geçerli üyeliği olmalı ve bu üyelik randevu gününde bitmemiş olmalı; salonun PT randevu modülü açık olmalı; antrenör yeni öğrenci kabul ediyor olmalı ya da üye zaten onun etkin öğrencisi olmalı. |
| BR-APT-04 | Üye aynı başlangıç saatine iki randevu isteyemez (farklı antrenörlerle de). Üyenin aynı anda en fazla 5 açık (bekleyen ya da onaylı, gelecekteki) randevusu olabilir. |
| BR-APT-05 | `slotKey`, başlangıç zamanının UTC karşılığının `yyyyMMddHHmm` biçimidir. Kilit kaydının kimliği `{trainerId}_{slotKey}`'dir. |
| BR-APT-06 | Randevu talebi tek toplu yazmadır: `appointments` (`pending`), `appointment_slots`, antrenöre `appointment_requested` bildirimi. Kilit kaydı zaten varsa toplu yazmanın tamamı reddedilir ve "Bu saat az önce doldu. Lütfen başka bir saat seçin." mesajı gösterilir. |
| BR-APT-07 | Onay tek toplu yazmadır: randevu `approved` yapılır; `trainer_clients/{trainerId}_{memberId}` yoksa oluşturulur (`source: appointment`), `ended` ise yeniden `active` yapılır; üyeye `appointment_approved` bildirimi. |
| BR-APT-08 | Ret tek toplu yazmadır: randevu `rejected` yapılır, kilit silinir, üyeye `appointment_rejected` bildirimi. |
| BR-APT-09 | İptal tek toplu yazmadır: randevu `cancelled` yapılır, `cancelledBy` ve `cancelReason` yazılır, kilit silinir, karşı tarafa `appointment_cancelled` bildirimi. Üyenin iptalinde neden isteğe bağlıdır; antrenörün ve salon yöneticisinin iptalinde zorunludur. |
| BR-APT-10 | Üye, randevunun başlangıcına salonun iptal süresinden az zaman kaldıysa iptal edemez. Bu kural Security Rules'ta da uygulanır. Antrenör ve salon yöneticisi için süre sınırı yoktur. |
| BR-APT-11 | "Tamamlandı" ve "Gelmedi" yalnızca randevunun başlangıç saati geçtikten sonra işaretlenebilir. Kilit kaydı silinmez. |
| BR-APT-12 | Antrenör S24'ü açtığında, başlangıç saati geçmiş bekleyen talepler "Süresi içinde yanıtlanmadı" notuyla reddedilir (BR-APT-08). |
| BR-APT-13 | Öğrenci ilişkisi iki yolla kurulur: randevu onayıyla (BR-APT-07) ya da salon yöneticisinin atamasıyla (`source: assigned`). İlişkiyi antrenör, salon yöneticisi ya da üye sonlandırabilir. İlişki sonlandığında antrenör o üyenin programına, takviye planına, ölçümlerine ve antrenman kayıtlarına erişemez. |
| BR-APT-14 | Değerlendirme (Ö2) yalnızca `completed` randevu için, o randevunun üyesi tarafından, bir kez yapılır. Kaydın kimliği randevu kimliğidir. Değerlendirme, antrenöre `review_received` bildirimi oluşturur. |
| BR-APT-15 | Puan ortalaması ve değerlendirme sayısı `trainer_reviews` üzerinde toplama sorgusuyla hesaplanır; değerlendirme yoksa "Henüz değerlendirme yok" gösterilir. |
| BR-APT-16 | Salonun ders süresi değişirse mevcut randevuların bitiş saati değişmez; yeni dilimler yeni süreye göre üretilir. |
| BR-APT-17 | Salon PT randevu modülünü kapatırsa S16, S17, S18, S23 ve S24 menülerden gizlenir; mevcut randevular silinmez. |

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Tanıtım yazısı | İsteğe bağlı; en fazla 500 karakter | "En fazla 500 karakter girebilirsiniz." |
| Uzmanlık alanları | En fazla 5 seçim | "En fazla 5 uzmanlık alanı seçebilirsiniz." |
| Deneyim yılı | 0–50 | "Değer 0 ile 50 arasında olmalıdır." |
| Müsaitlik bitiş saati | Başlangıçtan sonra | "Bitiş, başlangıçtan sonra olmalıdır." |
| Müsaitlik aralığı | Aynı gündeki başka aralıkla çakışmaz | "Bu aralık, aynı gündeki başka bir aralıkla çakışıyor." |
| Müsaitlik aralığı | En az bir ders süresi kadar uzun | "Aralık en az {n} dakika olmalıdır." |
| Randevu notu | İsteğe bağlı; en fazla 200 karakter | "En fazla 200 karakter girebilirsiniz." |
| İptal nedeni (antrenör, salon) | Zorunlu; 5–200 karakter | "İptal nedeni en az 5 karakter olmalıdır." |
| Puan | Zorunlu; 1–5 | "Lütfen bir puan seçin." |
| Yorum | İsteğe bağlı; en fazla 500 karakter | "En fazla 500 karakter girebilirsiniz." |

## 7. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Antrenör profilini düzenleme | `trainer_profiles` | `trainer_profile.manage_own` |
| Müsaitlik ekleme, düzenleme, silme | `trainer_availability` | `availability.manage_own` |
| Antrenörleri ve boş saatleri görme | `trainer_profiles`, `trainer_availability`, `appointment_slots`, `trainer_reviews` okunur | Etkin oturum, aynı salon |
| Randevu talebi | `appointments`, `appointment_slots`, `notifications` | `appointment.create` |
| Onay | `appointments`, `trainer_clients`, `notifications` | `appointment.respond`, `client.manage_own` |
| Ret | `appointments`, `appointment_slots` (silme), `notifications` | `appointment.respond` |
| İptal (üye) | `appointments`, `appointment_slots` (silme), `notifications` | `appointment.create` |
| İptal (antrenör) | Aynı | `appointment.respond` |
| İptal (salon yöneticisi) | Aynı | `appointment.manage_gym` |
| Tamamlandı, gelmedi | `appointments` | `appointment.respond` |
| Öğrenci atama, ilişkiyi sonlandırma (salon) | `trainer_clients` | `client.manage_gym` |
| İlişkiyi sonlandırma (antrenör) | `trainer_clients` | `client.manage_own` |
| Değerlendirme | `trainer_reviews`, `notifications` | `review.create` |

## 8. Yetkilendirme

- Koleksiyon kuralları: `06`, Bölüm 6.2. Randevu durum geçişleri ve iptal süresi: `06`, Bölüm 6.4.
- Üye başka bir üye adına randevu oluşturamaz; antrenör başka bir antrenörün randevusunu değiştiremez.
- Antrenörün randevu onayıyla ilişki kaydı oluşturabilmesi için kayıttaki `sourceAppointmentId`, o antrenör ile o üyenin randevusunu göstermelidir.
- Üyeler antrenörlerin `users` kaydını okuyamaz; yalnızca `trainer_profiles` kaydını okur.

## 9. Hata durumları

| Durum | Mesaj |
|---|---|
| Seçilen saat bu arada dolmuş | "Bu saat az önce doldu. Lütfen başka bir saat seçin." |
| Geçerli üyelik yok | "Randevu isteyebilmek için geçerli bir üyeliğiniz olmalı." |
| Üyelik randevu gününden önce bitiyor | "Üyeliğiniz bu tarihten önce bitiyor." |
| Antrenör yeni öğrenci almıyor | "Bu antrenör şu anda yeni öğrenci kabul etmiyor." |
| Üyenin aynı saatte başka randevusu var | "Bu saatte başka bir randevunuz var." |
| Açık randevu sınırı dolmuş | "En fazla 5 açık randevunuz olabilir." |
| Seçilen saat bu arada geçmiş ya da 14 günlük aralığın dışında | "Bu saat için randevu istenemiyor. Lütfen başka bir saat seçin." |
| Salonun PT randevu modülü kapalı | "Bu salonda PT randevusu alınamıyor." |
| Antrenör başka bir salonda ya da antrenörlükten çıkarılmış | "Bu antrenörden randevu alınamıyor." |
| İptal süresi geçmiş | "Randevuya {n} saatten az kaldığı için iptal edilemiyor." |
| Ders saati gelmeden tamamlandı işaretlenmek istenir | "Randevu saati henüz gelmedi." |
| Randevu bu arada başka bir duruma geçmiş (ör. üye iptal etmiş) | "Bu randevunun durumu değişti." |
| Salon yöneticisi, zaten o antrenörün etkin öğrencisi olan üyeyi atamak ister | "Bu üye zaten bu antrenörün öğrencisi." |
| Atanmak istenen kullanıcı salonun üyesi değil ya da antrenör başka salonda | "Yalnızca kendi salonunuzdaki bir üyeyi öğrenci olarak atayabilirsiniz." |
| Sonlandırılmak istenen ilişki zaten sonlanmış | "Bu öğrenci ilişkisi zaten sonlanmış." |
| Aynı randevuya ikinci değerlendirme | "Bu randevuyu zaten değerlendirdiniz." |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| USR | Antrenör atama `trainer_profiles` kaydını oluşturur; çıkarma ilişkileri sonlandırır |
| GYM | Ders süresi, iptal süresi ve modül anahtarı salon ayarlarından okunur |
| MBR | Geçerli üyelik tanımı (BR-MBR-07) kullanılır |
| WRK, SUP, MSR | Antrenörün bu modüllerdeki erişimi `trainer_clients` kaydına bağlıdır; S26 bu modüllerin sekmelerini barındırır |
| NTF | Randevu ve değerlendirme bildirimleri |
| DSH | Sıradaki randevu üye ana sayfasında; bugünkü randevular ve bekleyen talep sayısı antrenör ana sayfasında; antrenör başına randevu sayısı raporlarda |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-APT-01 | Birim testi: boş saat üretimi (BR-APT-02) | 09:00–12:00 aralığı ve 60 dakikalık süreyle 09:00, 10:00, 11:00 üretilir; 09:00–11:30 aralığında 11:00 üretilmez |
| TC-APT-02 | Birim testi: dolu ve geçmiş saatlerin çıkarılması | Kilit kaydı olan ve geçmiş dilimler listede yoktur |
| TC-APT-03 | Birim testi: `slotKey` üretimi (BR-APT-05) | Aynı an için cihaz saat diliminden bağımsız aynı anahtar |
| TC-APT-04 | Birim testi: müsaitlik çakışma denetimi (BR-APT-01) | Çakışan aralık reddedilir; bitişik aralık kabul edilir |
| TC-APT-05 | Antrenör müsaitlik aralığı ekler, düzenler, siler | S23 güncellenir; üyenin gördüğü boş saatler değişir |
| TC-APT-06 | Üye antrenörleri uzmanlığa göre süzer ve ada göre arar | Yalnızca eşleşen antrenörler listelenir |
| TC-APT-07 | Geçerli üyeliği olan üye boş saatten randevu ister | Randevu `pending` olur; saat diğer üyelerin listesinden kalkar; antrenör bildirim alır |
| TC-APT-08 | İki üye aynı saati aynı anda ister (iki cihaz) | Yalnızca biri başarılı olur; diğeri "Bu saat az önce doldu…" mesajını görür |
| TC-APT-09 | Geçerli üyeliği olmayan üye S17'yi açar | Saatler yerine bilgi bandı görünür |
| TC-APT-10 | Antrenör talebi onaylar | Durum `approved` olur; üye bildirim alır; üye antrenörün S25 listesinde görünür |
| TC-APT-11 | Antrenör talebi reddeder | Durum `rejected` olur; saat yeniden boş görünür |
| TC-APT-12 | Üye iptal süresi içinde randevusunu iptal eder | Durum `cancelled` olur; saat boşalır; antrenör bildirim alır |
| TC-APT-13 | Üye iptal süresi geçtikten sonra iptal etmek ister | Düğme görünmez; "İptal süresi doldu" notu görünür |
| TC-APT-14 | Antrenör, saati geçmiş randevuyu "Tamamlandı" ve bir başkasını "Gelmedi" olarak işaretler | Durumlar değişir; randevular Geçmiş sekmesine geçer |
| TC-APT-15 | Üye tamamlanan randevuyu değerlendirir, sonra yeniden değerlendirmeyi dener | İlki kaydedilir ve ortalama değişir; ikincisi için düğme görünmez |
| TC-APT-16 | Salon yöneticisi antrenöre öğrenci atar ve ilişkiyi sonlandırır | Öğrenci S25'te görünür, sonra kaybolur; antrenör o üyenin verisine erişemez |
| TC-APT-17 | Rules testleri: RT-10, RT-11, RT-12, RT-13, RT-14, RT-15, RT-18 | Tümü reddedilir |
