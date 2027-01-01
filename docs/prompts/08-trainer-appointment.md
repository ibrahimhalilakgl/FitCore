# 08 – Antrenör ve Randevu

**Amaç:** Antrenörün kendini tanıtıp müsaitliğini belirlemesi; üyenin boş saatten randevu istemesi; randevunun onayı, iptali ve tamamlanması; antrenör ile öğrencisi arasındaki ilişkinin kurulması.

**Bağlam:** P-2.4 antrenör ve randevu modelleri, P-2.8 ilgili kurallar (kilit kaydı, durum geçişleri, iptal süresi), P-4.4 `TrainerProfileRepository` ve S36, P-6.1 geçerli üyelik, P-4.1 S05 profil. Dayanılan dokümanlar: `modules/trainer-appointment.md` (tamamı), `docs/04` Bölüm 4.10–4.15 ve Bölüm 5'teki randevu durum şeması, `docs/06` Bölüm 6.2 ve 6.4, `docs/03` Bölüm 13 (K-10).

**Karşılanan gereksinimler:** FR-APT-01 – FR-APT-16. **Ekranlar:** S16, S17, S18, S23, S24, S25, S26; S05 ve S36'ya eklemeler.

## Promptlar

### P-8.1 – Saat hesapları
```text
lib/core/utils/slot_utils.dart: saf işlevler; "şimdi" değeri parametre olarak verilir.
- generateSlots({date, availabilities, sessionMinutes, takenSlotKeys, now}): seçilen günün
  haftanın gününe ait etkin aralıkları alır; her aralığı başından itibaren ders süresi kadar
  dilimlere böler (aralığa tam sığmayan son dilim atılır); kilit kaydı olan ve başlangıcı
  şimdiden önce olan dilimleri çıkarır (BR-APT-02).
- slotKeyFor(startAt): başlangıcın UTC karşılığı, "yyyyMMddHHmm" (BR-APT-05).
- overlapsAvailability(candidate, others): aynı gündeki aralıkların çakışması (BR-APT-01).
- canMemberCancel(appointment, cancelHours, now) (BR-APT-10).
- canMarkOutcome(appointment, now): başlangıç saati geçtiyse true (BR-APT-11).
- allowedTransitions(status, actor): docs/04 Bölüm 5'teki randevu durum şemasına göre
  üyenin, antrenörün ve salon yöneticisinin yapabileceği geçişler.
test/unit/appointment/slot_utils_test.dart dosyasını yaz.
```

### P-8.2 – Antrenör profili ve müsaitlik
```text
TrainerProfileRepository'ye updateOwnProfile ekle: bio, specialties, experienceYears,
isAcceptingClients (FR-APT-01).
lib/repositories/trainer_availability_repository.dart: antrenörün aralıklarını canlı dinleme,
ekleme, düzenleme, silme; kaydetmeden önce çakışma denetimi (BR-APT-01).
S05 Profil ekranına, kullanıcı antrenörse "Antrenör profili" bölümünü ekle: tanıtım yazısı,
uzmanlık alanları (çoklu seçim, en fazla 5), deneyim yılı, "Yeni öğrenci kabul ediyorum".
S23 Müsaitlik ekranını yaz: haftanın yedi günü başlık; her günün altında aralıklar; "Aralık
ekle" ve düzenleme alt sayfada (gün, başlangıç, bitiş, etkin anahtarı); üstte "Randevular {n}
dakikalık dilimler hâlinde açılır." bilgisi. Doğrulama kuralları
modules/trainer-appointment.md Bölüm 6'dadır.
```

### P-8.3 – Antrenör listesi ve detayı
```text
TrainerProfileRepository'ye salonun etkin antrenörlerini listeleme, ada göre arama ve
uzmanlığa göre süzme ekle.
S16 Antrenörler ekranını yaz: satırda avatar, ad, uzmanlık alanları; yeni öğrenci kabul
etmiyorsa "Yeni öğrenci almıyor" etiketi.
S17 Antrenör detayı ekranını yaz: profil (ad, tanıtım yazısı, uzmanlık alanları, deneyim
yılı) ve randevu alma bölümü — bugünden başlayan 14 günlük yatay gün seçici; seçilen günün
boş saatleri generateSlots ile üretilip düğme olarak gösterilir. Dolu saatler
appointment_slots koleksiyonundan o gün için okunur. Ders süresi salon ayarından alınır;
süre değişse de mevcut randevuların bitiş saati değişmez (BR-APT-16). Boş saat yoksa "Bu gün için boş saat
yok." Üyenin geçerli üyeliği yoksa saatler yerine "Randevu isteyebilmek için geçerli bir
üyeliğiniz olmalı." bandı.
Üyeler antrenörün users kaydını okuyamaz; ad ve profil trainer_profiles kaydından alınır.
```

### P-8.4 – Randevu talebi ve çift randevu kilidi
```text
lib/repositories/appointment_repository.dart: requestAppointment(...) — tek toplu yazma
(BR-APT-06): appointments kaydı ("pending"), aynı toplu yazmada
appointment_slots/{trainerId}_{slotKey} kilit kaydı ve antrenöre appointment_requested
bildirimi.
- Kilit kaydı zaten varsa kurallar toplu yazmanın tamamını reddeder; bu durumda
  ConflictFailure("Bu saat az önce doldu. Lütfen başka bir saat seçin.") döndür. Yalnızca
  istemcideki boş saat listesine güvenme (K-10).
- Öncesinde denetle (BR-APT-03, BR-APT-04): geçerli üyelik ve üyeliğin randevu gününde
  bitmemiş olması; antrenörün yeni öğrenci kabul etmesi ya da üyenin zaten etkin öğrencisi
  olması; üyenin aynı saatte başka randevusunun olmaması; en fazla 5 açık randevu.
S17'de saat seçilince onay alt sayfası açılsın: gün, saat, süre, isteğe bağlı not —
"Randevu iste".
```

### P-8.5 – Antrenörün randevuları
```text
AppointmentRepository'ye ekle; her biri tek toplu yazma:
- approve (BR-APT-07): randevu "approved"; trainer_clients/{trainerId}_{memberId} yoksa
  source "appointment" ve sourceAppointmentId ile oluşturulur, "ended" ise yeniden "active"
  yapılır; üyeye appointment_approved bildirimi.
- reject (BR-APT-08): randevu "rejected"; kilit silinir; üyeye bildirim.
- cancelByTrainer(reason) (BR-APT-09): "cancelled"; kilit silinir; üyeye bildirim; neden
  zorunlu.
- markCompleted ve markNoShow (BR-APT-11): yalnızca başlangıç saati geçtiyse; kilit silinmez.
- rejectExpiredRequests (BR-APT-12): başlangıcı geçmiş bekleyen talepler "Süresi içinde
  yanıtlanmadı" notuyla reddedilir.
S24 Randevular ekranını yaz: Talepler, Yaklaşan ve Geçmiş sekmeleri; talepte "Onayla" ve
"Reddet"; yaklaşanda "İptal et"; saati geçmiş onaylı randevular Geçmiş sekmesinin üstünde
"İşaretlenmeyi bekliyor" başlığı altında "Tamamlandı" ve "Gelmedi" düğmeleriyle. Ekran
açıldığında rejectExpiredRequests çalıştırılır. Yalnızca allowedTransitions'ın izin verdiği
düğmeler gösterilir.
```

### P-8.6 – Üyenin randevuları
```text
AppointmentRepository'ye cancelByMember ekle (BR-APT-09, BR-APT-10): "cancelled"; kilit
silinir; antrenöre appointment_cancelled bildirimi; neden isteğe bağlı. İptal süresi
geçmişse ValidationFailure("Randevuya {n} saatten az kaldığı için iptal edilemiyor.").
S18 Randevularım ekranını yaz: Yaklaşan ve Geçmiş sekmeleri; satırda antrenör adı, gün ve
saat, durum etiketi; yaklaşan randevuda "İptal et", iptal süresi geçmişse düğme yerine
"İptal süresi doldu" notu.
Boş durum (Yaklaşan): "Yaklaşan randevunuz yok" — "Antrenör bul".
```

### P-8.7 – Öğrenciler
```text
lib/repositories/trainer_client_repository.dart: antrenörün etkin öğrencilerini canlı
dinleme ve ada göre arama; salondaki ilişkiler; assignClient (source "assigned"),
endRelationship (BR-APT-13).
S25 Öğrencilerim ekranını yaz: satırda avatar, ad, ilişkinin başlangıç tarihi.
Boş durum: "Henüz öğrenciniz yok" — "Bir üyenin randevusunu onayladığınızda o üye öğrenciniz
olur."
S26 Öğrenci detayı ekranının çerçevesini yaz: üstte ad, telefon, başlangıç tarihi; menüde
"Öğrenci ilişkisini sonlandır"; sekmeler Program, Takviye, Ölçümler ve Randevular. Bu
promptta yalnızca Randevular sekmesi yazılır; diğer üçü P-9.3, P-10.3 ve P-11.3'te
yazılacak, şimdilik yer tutucu içerik gösterir.
S36 Antrenör yönetimi ekranındaki antrenör ayrıntısına öğrencileri, "Öğrenci ata" (salonun
üyeleri arasında arama) ve "İlişkiyi sonlandır" işlemlerini ekle (FR-APT-12).
```

### P-8.8 – Değerlendirme, salonun randevu görünümü, modül anahtarı (Ö2)
```text
- lib/repositories/trainer_review_repository.dart: addReview (kayıt kimliği randevu
  kimliği; antrenöre review_received bildirimi; BR-APT-14), antrenörün yorumları, toplama
  sorgusuyla puan ortalaması ve sayısı (BR-APT-15).
- S18'de tamamlanmış ve değerlendirilmemiş randevuda "Değerlendir" (1–5 yıldız, yorum).
  S17'de son 5 yorum; S16 ve S17'de puan ortalaması, yoksa "Henüz değerlendirme yok".
- S36'da antrenörün yaklaşan randevuları ve "İptal et" (neden zorunlu) (FR-APT-15).
- Salon PT randevu modülünü kapattıysa S16, S17, S18, S23 ve S24 menülerden gizlenir
  (BR-APT-17).
```

## Kabul Kriterleri

- **AC-8.1** 09:00–12:00 aralığı ve 60 dakikalık süreyle 09:00, 10:00, 11:00 üretilir; 09:00–11:30 aralığında 11:00 üretilmez (BR-APT-02, TC-APT-01). — birim testi
- **AC-8.2** Kilit kaydı olan ve başlangıcı geçmiş dilimler listede yer almaz (TC-APT-02). — birim testi
- **AC-8.3** `slotKeyFor` aynı an için cihaz saat diliminden bağımsız aynı anahtarı üretir (BR-APT-05, TC-APT-03). — birim testi
- **AC-8.4** Çakışan müsaitlik aralığı reddedilir, bitişik aralık kabul edilir (BR-APT-01, TC-APT-04). — birim testi
- **AC-8.5** `canMemberCancel`: iptal süresi 12 saatken 13 saat kala true, 11 saat kala false (BR-APT-10). — birim testi
- **AC-8.6** `allowedTransitions` yalnızca `docs/04` Bölüm 5'teki şemadaki geçişleri verir; üye için `approved` → `completed` yoktur. — birim testi
- **AC-8.7** Talep toplu yazması üç kaydı birlikte yazar: `appointments`, `appointment_slots`, `notifications` (BR-APT-06). — birim testi
- **AC-8.8** Kilit kaydı varken ikinci talep "Bu saat az önce doldu…" hatası verir (TC-APT-08). — birim testi
- **AC-8.9** İki üye aynı saati iki ayrı oturumdan istediğinde yalnızca biri başarılı olur (TC-APT-08). — elle
- **AC-8.10** Onay toplu yazması randevuyu `approved` yapar ve öğrenci ilişkisini oluşturur ya da yeniden etkinleştirir (BR-APT-07, TC-APT-10). — birim testi
- **AC-8.11** Ret ve iptalde kilit kaydı silinir; saat yeniden boş görünür (TC-APT-11, TC-APT-12). — birim testi
- **AC-8.12** Geçerli üyeliği olmayan üye S17'de saatler yerine bilgi bandını görür (TC-APT-09). — widget testi, elle
- **AC-8.13** İptal süresi geçtikten sonra üyenin ekranında "İptal et" yerine "İptal süresi doldu" görünür (TC-APT-13). — birim testi, widget testi, elle
- **AC-8.14** Antrenör saati geçmiş randevuyu "Tamamlandı" ya da "Gelmedi" olarak işaretler; saati gelmemiş randevuda bu düğmeler görünmez (TC-APT-14). — birim testi, widget testi, elle
- **AC-8.15** İlişki sonlandırılınca üye S25'ten kalkar (TC-APT-16). — birim testi, widget testi, elle
- **AC-8.16** Kural testleri RT-10, RT-11, RT-12, RT-13, RT-14, RT-15, RT-18 geçer (TC-APT-17). Ayrıca uygulamanın antrenör profili, müsaitlik, randevu ve öğrenci ilişkisi işlemlerinde yaptığı toplu yazmalar ve sorgular emülatörde kurallardan geçer (olumlu senaryolar, `firestore-tests/tests/05-app-flows.test.js`). — kural testi
- **AC-8.17** Antrenör S05'te tanıtım yazısını, uzmanlık alanlarını (en fazla 5), deneyim yılını ve yeni öğrenci kabulünü kaydeder; S23'te müsaitlik aralığı ekler, düzenler ve siler; bir ders süresinden kısa ya da bitişi başlangıcından önce olan aralık kaydedilmez (FR-APT-01, FR-APT-02, TC-APT-05). — birim testi, widget testi
- **AC-8.18** S16'da antrenörler ada göre aranır ve uzmanlığa göre süzülür; yeni öğrenci almayan antrenör etiketle gösterilir. S17'de seçilen günün boş saatleri gösterilir; dolu saat görünmez; boş saat yoksa "Bu gün için boş saat yok." yazar (TC-APT-06, TC-APT-07). — birim testi, widget testi

## Kapsam Dışı

- Tek seferlik izin günü, tekrarlayan randevu, PT ders kredisi, grup dersleri, otomatik hatırlatma.
- S26'nın Program, Takviye ve Ölçümler sekmelerinin içeriği (küme 09–11); randevu raporu (küme 13).

## Çıktılar

`lib/core/utils/slot_utils.dart`, `lib/repositories/trainer_availability_repository.dart`, `lib/repositories/appointment_repository.dart`, `lib/repositories/trainer_client_repository.dart`, `lib/repositories/trainer_review_repository.dart`, `lib/repositories/trainer_profile_repository.dart` (ek), `lib/providers/appointment/*`, `lib/screens/member/trainers_screen.dart`, `lib/screens/member/trainer_detail_screen.dart`, `lib/screens/member/appointments_screen.dart`, `lib/screens/trainer/availability_screen.dart`, `lib/screens/trainer/appointments_screen.dart`, `lib/screens/trainer/clients_screen.dart`, `lib/screens/trainer/client_detail_screen.dart`, `lib/screens/common/profile_screen.dart` (ek), `lib/screens/gym/trainers_screen.dart` (ek), `test/unit/appointment/*`
