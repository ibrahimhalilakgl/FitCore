# 06 – Üyelik ve Ödeme

**Amaç:** Salonun paket tanımlaması, üyelerine üyelik vermesi ve üyeliğin ömrünü (yenileme, dondurma, iptal, sürenin dolması) yönetmesi; ödemelerin kaydı; üyenin kalan süresini görmesi.

**Bağlam:** P-2.3 `MembershipPackage`, `Membership`, `Payment` modelleri, P-2.8 ilgili kurallar, P-2.6 toplu yazma yardımcıları, P-3.2 `currentGymProvider`, P-5.3 S12 salon detayı. Dayanılan dokümanlar: `modules/membership.md` (tamamı), `docs/04` Bölüm 4.6–4.8 ve Bölüm 5'teki üyelik durum şeması, `docs/06` Bölüm 6.2 ve 6.4.

**Karşılanan gereksinimler:** FR-MBR-01 – FR-MBR-13. **Ekranlar:** S14, S31, S32, S33, S34.

## Promptlar

### P-6.1 – Üyelik hesapları
```text
lib/core/utils/membership_utils.dart: arayüzden ve Firebase'den bağımsız saf işlevler. Her
işlev "şimdi" değerini parametre olarak alır (test edilebilirlik için).
- endDateFor(startDate, durationDays): başlangıç + süre − 1 gün, günün son anı (BR-MBR-03).
- isCurrentlyValid(membership, now): status active ve start ≤ now ≤ end (BR-MBR-07).
- remainingDays(membership, now): tam güne yukarı yuvarlanır; dondurulmuş üyelikte dondurma
  başlangıcındaki değer (BR-MBR-08). remainingLabel(membership, now): "12 gün kaldı",
  "Bugün bitiyor", "3 gün önce bitti".
- isExpiringSoon(membership, now): geçerli ve kalan gün ≤ 7 (BR-MBR-18).
- renewalStartDate(current, now): mevcut bitişi izleyen gün; bitmişse bugün (BR-MBR-06).
- overlaps(start, end, existingMemberships): active ve frozen üyeliklerle tarih çakışması
  (BR-MBR-05).
- remainingFreezeDays(membership, freezeMaxDays) ve resumeResult(membership, now,
  freezeMaxDays): eklenecek gün, yeni bitiş, yeni frozenDaysUsed (BR-MBR-09, BR-MBR-10).
- displayStatus(memberships, now): etkin, yakında bitecek, dondurulmuş, süresi dolmuş,
  üyeliği yok (sıra: modules/membership.md Bölüm 5'teki "Durum etiketi" paragrafı).
test/unit/membership/membership_utils_test.dart dosyasını yaz.
```

### P-6.2 – Paketler
```text
lib/repositories/membership_package_repository.dart: salonun paketlerini canlı dinleme, etkin
paketler, ekleme, düzenleme, etkinliği değiştirme. Paket silinmez (BR-MBR-01); aynı salonda
aynı adla iki etkin paket olamaz (BR-MBR-02).
S31 Paketler ekranını yaz: etkin paketler üstte; satırda ad, süre, fiyat, pasifse "Pasif"
etiketi; "Paket ekle" ve düzenleme alt sayfada (ad, açıklama, süre, fiyat, etkin anahtarı).
Doğrulama kuralları modules/membership.md Bölüm 6'dadır.
S12 Salon detayındaki paket bölümünü bu repository'ye bağla.
```

### P-6.3 – Üyeler listesi
```text
lib/repositories/membership_repository.dart: salonun active, frozen ve expired üyeliklerini
canlı dinleme; bir üyenin üyelik geçmişi; süresi dolanları toplu olarak "expired" yapma
(BR-MBR-13); dondurma hakkı dolan dondurulmuş üyelikleri devam ettirme (BR-MBR-11). Toplu
güncellemeler bir toplu yazmanın kayıt sınırını aşmayacak biçimde parçalara bölünür.
UserRepository'ye salonun üyelerini (rolü member, en fazla 500) ada göre listeleme ve arama
ekle.
S32 Üyeler ekranını yaz: ada göre arama; süzgeçler Tümü, Etkin, Yakında bitecek,
Dondurulmuş, Süresi dolmuş, Üyeliği yok; satırda avatar, ad, durum etiketi ve etkin üyelikte
kalan gün. Üyenin durumu, üyelik listesiyle istemcide eşleştirilip displayStatus ile
belirlenir. Ekran açıldığında iki toplu güncelleme ekranı bekletmeden çalıştırılır.
```

### P-6.4 – Üyelik verme ve yenileme
```text
MembershipRepository'ye grantMembership(...) ekle: tek toplu yazma (BR-MBR-14) —
memberships kaydı (paketin adı, süresi ve fiyatı kopyalanır); "Ödeme al" açıksa payments
kaydı; üyeye membership_granted bildirimi; membership.created işlem kaydı.
- Öncesinde çakışma denetlenir (BR-MBR-05): "Üyenin bu tarihlerde zaten bir üyeliği var."
- Başlangıç tarihi bugün ya da en fazla 30 gün sonrası (BR-MBR-04).
- Yenilemede başlangıç renewalStartDate ile belirlenir ve değiştirilemez (BR-MBR-06).
S34 Üyelik ve ödeme formunu yaz: paket (etkin paketler), başlangıç tarihi, hesaplanan bitiş
tarihi (salt okunur), "Ödeme al" anahtarı; açıkken tutar (varsayılan paket fiyatı), yöntem,
not. Etkin paket yoksa form yerine "Üyelik verebilmek için önce etkin bir paket tanımlayın."
test/widget/membership/ altında form testini yaz.
```

### P-6.5 – Üye detayı: dondurma, iptal, hatırlatma
```text
MembershipRepository'ye freeze, resume, cancel(reason) ve sendReminder ekle. Her biri üyeye
bildirim ve işlem kaydıyla aynı toplu yazmada yapılır (BR-MBR-20).
- freeze: yalnızca geçerli üyelik; kalan dondurma hakkı sıfırsa "Bu üyeliğin dondurma hakkı
  kalmadı." (BR-MBR-09).
- resume: resumeResult ile bitiş ileri alınır (BR-MBR-10).
- cancel: neden zorunlu; geri alınamaz (BR-MBR-12).
- sendReminder: yalnızca bitişine 7 gün ya da az kalan geçerli üyelik; aynı üyelik için 24
  saatte bir; lastReminderAt güncellenir (BR-MBR-17).
S33 Üye detayı ekranını yaz: üst bölüm (ad, e-posta, telefon); üyelik kartı ve duruma göre
işlemler (modules/membership.md Bölüm 4'teki tablo); geçmiş üyelikler; "Antrenör yap"
(P-4.4'teki assignTrainer). "Son girişler" bölümü P-7.2'de bağlanacak; ödemeler P-6.6'da.
```

### P-6.6 – Ödemeler
```text
lib/repositories/payment_repository.dart: üyenin ödemeleri, salonun tarih aralığındaki
ödemeleri, addPayment(...) ve voidPayment(payment, reason).
- Tutar sıfırdan büyük olmalı (BR-MBR-15).
- Ödeme silinemez ve tutarı değiştirilemez; iptal yalnızca status, voidReason ve voidedAt
  alanlarını yazar ve payment.voided işlem kaydı oluşturur (BR-MBR-16).
S33'e Ödemeler bölümünü ekle: yeniden eskiye liste; "Ödeme ekle" alt sayfası (tür, tutar,
yöntem, not); satırda "İptal et" (neden zorunlu). İptal edilen ödeme üstü çizili ve "İptal
edildi" etiketiyle gösterilir.
```

### P-6.7 – Üyeliğim
```text
S14 Üyeliğim ekranını yaz: etkin üyelik kartı (paket adı, halka göstergeyle büyük kalan gün,
başlangıç ve bitiş tarihi, durum etiketi); bitişine 7 gün ya da az kaldıysa "Üyeliğiniz {n}
gün sonra bitiyor." bandı; dondurulmuşsa "Üyeliğiniz {tarih} tarihinde donduruldu."; altında
geçmiş üyelikler ve ödemeler.
Boş durum: "Etkin üyeliğiniz yok" — "Üyelik için salonunuzun yönetimine başvurun."
Geçerlilik her zaman membership_utils ile belirlenir; yalnızca status alanına bakılmaz
(FR-MBR-13).
```

## Kabul Kriterleri

- **AC-6.1** 1 Ocak'ta başlayan 30 günlük üyelik 30 Ocak'ın son anında biter (BR-MBR-03, TC-MBR-01). — birim testi
- **AC-6.2** Kalan gün: etkin, bugün biten, dondurulmuş ve süresi dolmuş üyelikte doğru değeri verir (BR-MBR-08, TC-MBR-02). — birim testi
- **AC-6.3** Durumu `active` ama bitişi geçmiş üyelik geçerli sayılmaz (BR-MBR-07, TC-MBR-03). — birim testi
- **AC-6.4** Devam ettirmede bitiş dondurulan gün kadar ileri alınır; dondurma hakkı aşılmaz (BR-MBR-10, TC-MBR-04). — birim testi
- **AC-6.5** Çakışan tarih aralığı reddedilir, bitişik aralık kabul edilir (BR-MBR-05, TC-MBR-05). — birim testi
- **AC-6.6** Yenileme başlangıcı mevcut bitişi izleyen gündür; mevcut üyelik bitmişse bugündür (BR-MBR-06). — birim testi
- **AC-6.7** Pasif paket S34'te seçilemez; aynı adla ikinci etkin paket eklenemez (TC-MBR-06). — birim testi
- **AC-6.8** Üyelik verme toplu yazması, "Ödeme al" açıkken dört kaydı (`memberships`, `payments`, `notifications`, `audit_logs`), kapalıyken ödeme kaydı olmadan üç kaydı yazar (TC-MBR-07, TC-MBR-08). — birim testi
- **AC-6.9** S34'te paket seçilince bitiş tarihi hesaplanır; "Ödeme al" kapalıyken ödeme alanları gizlenir. — widget testi
- **AC-6.10** Etkin üyeliği olan üyeye çakışan tarihle üyelik verilemez: "Üyenin bu tarihlerde zaten bir üyeliği var." (TC-MBR-09). — birim testi, elle
- **AC-6.11** Dondurma hakkı sıfırken dondurma "Bu üyeliğin dondurma hakkı kalmadı." mesajını verir (TC-MBR-12). — birim testi
- **AC-6.12** Üyelik nedensiz iptal edilemez; nedenle iptalden sonra durum `cancelled` olur (TC-MBR-13). — widget testi, elle
- **AC-6.13** İptal edilen ödeme silinmez, "İptal edildi" görünür (TC-MBR-14). — birim testi, widget testi, elle
- **AC-6.14** Bitişi geçmiş `active` üyelik varken S32 açılınca üyelik `expired` olur (TC-MBR-15). — birim testi
- **AC-6.15** Aynı üyeliğe 24 saat içinde ikinci hatırlatma gönderilemez (TC-MBR-16). — birim testi
- **AC-6.16** S32'deki her süzgeç yalnızca eşleşen üyeleri gösterir (TC-MBR-17). — birim testi
- **AC-6.17** Üye S14'te yalnızca kendi üyeliğini, geçmişini ve ödemelerini görür (TC-MBR-18). — widget testi, elle
- **AC-6.18** Kural testleri RT-06, RT-07, RT-08, RT-25 geçer (TC-MBR-19). Ayrıca uygulamanın paket, üyelik ve ödeme işlemlerinde yaptığı toplu yazmalar ve sorgular emülatörde kurallardan geçer (olumlu senaryolar, `firestore-tests/tests/05-app-flows.test.js`). — kural testi

## Kapsam Dışı

- Çevrimiçi ödeme, taksit, fatura, para iadesi, zamanlanmış otomatik hatırlatma.
- Giriş-çıkış (küme 07); gelir raporu (küme 13).

## Çıktılar

`lib/core/utils/membership_utils.dart`, `lib/repositories/membership_package_repository.dart`, `lib/repositories/membership_repository.dart`, `lib/repositories/payment_repository.dart`, `lib/providers/membership/*`, `lib/screens/gym/packages_screen.dart`, `lib/screens/gym/members_screen.dart`, `lib/screens/gym/member_detail_screen.dart`, `lib/screens/gym/membership_form_screen.dart`, `lib/screens/member/membership_screen.dart`, `test/unit/membership/*`, `test/widget/membership/*`
