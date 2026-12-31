# 07 – Giriş-Çıkış

**Amaç:** Üyenin salona girişini ve çıkışını QR kodla ya da elle kaydetmek, girişte üyeliğini denetlemek ve salonun anlık doluluğunu göstermek.

**Bağlam:** P-2.3 `GymVisit` modeli, P-2.8 `gym_visits` kuralları (`hasValidMembership`), P-6.1 `membership_utils` (geçerli üyelik, kalan gün), P-6.3 `MembershipRepository`, P-6.5 S33 üye detayı. Dayanılan dokümanlar: `modules/check-in.md` (tamamı), `docs/04` Bölüm 4.4 ve 4.9, `docs/06` Bölüm 6.2 ve 6.4.

**Karşılanan gereksinimler:** FR-VIS-01 – FR-VIS-10. **Ekranlar:** S15, S35.

## Promptlar

### P-7.1 – QR ve giriş değerlendirme mantığı
```text
lib/core/utils/visit_utils.dart: saf işlevler.
- buildQrContent(uid) → "yenifit:member:{uid}"; parseQrContent(text) → uid ya da null
  (BR-VIS-01).
- evaluateVisit({member, staffGymId, memberships, openVisit, now}) → üç sonuçtan biri:
  giriş (geçerli üyelikle), çıkış (açık kayıtla) ya da ret (nedeniyle).
  * Üye görevlinin salonuna bağlı değilse ret: "Bu kullanıcı salonunuzun üyesi değil."
    (BR-VIS-02)
  * Açık kaydı varsa çıkış; yoksa giriş denenir (BR-VIS-03).
  * Girişte geçerli üyelik yoksa ret; neden üyeliklerin durumundan belirlenir: "Üyeliği
    yok", "Üyeliğinin süresi dolmuş", "Üyeliği dondurulmuş", "Üyeliği henüz başlamamış"
    (BR-VIS-04).
- occupancyLevel(current, capacity) → sakin (< %60), normal (%60–85), yoğun (> %85)
  (BR-VIS-12).
test/unit/visit/visit_utils_test.dart dosyasını yaz.
```

### P-7.2 – Giriş-çıkış deposu
```text
lib/repositories/gym_visit_repository.dart:
- checkIn(...): tek toplu yazma — gym_visits kaydı oluşturulur ve gyms.currentOccupancy
  FieldValue.increment(1) ile artırılır (BR-VIS-05). method "qr" ya da "manual" (BR-VIS-08).
- checkOut(visit): tek toplu yazma — checkOutAt yazılır, sayaç bir azaltılır.
- İçeridekileri ve bugünün kayıtlarını canlı dinleme; üyenin açık kaydı; üyenin geçmişi
  (sayfalı); açık kayıt sayısı.
- reconcileOccupancy(gymId): açık kayıt sayısı sayaçtan farklıysa sayacı gerçek sayıya
  eşitler (BR-VIS-11).
Geçerli üyelik Security Rules'ta da denetlenir (BR-VIS-13). Kurallar girişi reddederse
genel yetki mesajı yerine "Üyeliği geçerli değil." gösterilecek biçimde hatayı çevir.
S33 Üye detayındaki "Son girişler" bölümünü bu repository'ye bağla (son 10 kayıt).
```

### P-7.3 – QR kodum ve giriş geçmişi
```text
S15 ekranını yaz: üstte üyenin adı ve qr_flutter ile çizilmiş büyük QR kod (içerik
buildQrContent ile). Altında üyelik durumu; geçerli üyelik yoksa "Geçerli üyeliğiniz yok.
Girişte reddedilirsiniz." bandı. Onun altında giriş-çıkış geçmişi: tarih, giriş ve çıkış
saati, kalış süresi; çıkışı olmayan kayıtta "İçeride" etiketi.
Boş durum (geçmiş): "Henüz giriş kaydınız yok".
```

### P-7.4 – Giriş-çıkış ekranı
```text
S35 ekranını modules/check-in.md Bölüm 4'e göre yaz: üstte doluluk kartı (içerideki kişi /
kapasite ve doluluk etiketi; gyms kaydı canlı dinlenir), altında dört sekme.
- "QR Okut": mobile_scanner ile kamera; okunan içerik parseQrContent → evaluateVisit →
  checkIn ya da checkOut. Aynı kod 5 saniye içinde yeniden okunursa yok sayılır (BR-VIS-07).
  Kamera yalnızca bu sekme görünürken açık olsun. Kamera izni yoksa açıklama ve "Elle giriş
  yap" bağlantısı.
- "Elle": ada göre üye arama (en az 2 karakter); seçilen üye için aynı akış.
- "İçeridekiler": çıkışı yapılmamış kayıtlar; satırda "Çıkış yap".
- "Bugün": bugünün kayıtları, yeniden eskiye.
Her işlemden sonra sonuç kartı gösterilir: giriş (yeşil; ad, paket, kalan gün), çıkış (mavi;
ad, kalış süresi), ret (kırmızı; ad ve neden). Üyenin adı her zaman görünür (BR-VIS-06).
Ekran açıldığında reconcileOccupancy çalıştırılır.
```

### P-7.5 – Kapasite uyarısı ve açık kayıtların kapatılması (Ö2)
```text
- Kapasite dolmuşken girişte onay sorulur: "Salon kapasitesi dolu ({n}/{kapasite}). Yine de
  giriş yapılsın mı?" Giriş engellenmez (BR-VIS-09).
- S35 açıldığında, girişinin üzerinden 12 saat geçmiş ve çıkışı yapılmamış kayıtlar
  kapatılır: checkOutAt = checkInAt + 12 saat, autoClosed = true; sayaç buna göre azaltılır
  (BR-VIS-10).
```

## Kabul Kriterleri

- **AC-7.1** QR içeriği geçerli biçimde `uid` döndürür; farklı biçim `null` döndürür (BR-VIS-01, TC-VIS-01). — birim testi
- **AC-7.2** Doluluk etiketi sınır değerlerde doğrudur: %59 sakin, %60 normal, %85 normal, %86 yoğun (BR-VIS-12, TC-VIS-02). — birim testi
- **AC-7.3** Geçerli üyeliği olan ve içeride olmayan üye için sonuç giriştir (TC-VIS-03). — birim testi, widget testi
- **AC-7.4** Açık kaydı olan üye için sonuç çıkıştır (TC-VIS-04). — birim testi, widget testi
- **AC-7.5** Süresi dolmuş, dondurulmuş, henüz başlamamış üyelikte ve hiç üyelik yokken ret, doğru nedenle döner (TC-VIS-05, TC-VIS-06). — birim testi, widget testi
- **AC-7.6** Başka salonun üyesi için sonuç "Bu kullanıcı salonunuzun üyesi değil." retidir (TC-VIS-07). — birim testi, widget testi
- **AC-7.7** Giriş ve çıkış, sayaç değişikliğiyle aynı toplu yazmada yapılır (BR-VIS-05). — birim testi
- **AC-7.8** Giriş ve çıkıştan sonra `gyms.currentOccupancy`, açık kayıt sayısına eşittir. — widget testi, elle
- **AC-7.9** Aynı kod 5 saniye içinde iki kez okununca tek işlem yapılır (TC-VIS-09). — birim testi, widget testi
- **AC-7.10** Elle giriş ve çıkış QR ile aynı sonucu verir; kayıtta `method: manual` yazar (TC-VIS-10). — widget testi, elle
- **AC-7.11** Doluluk, giriş ve çıkıştan sonra ekranlarda yenileme gerektirmeden değişir (TC-VIS-12). — elle
- **AC-7.12** Kamera izni reddedilince açıklama ve elle giriş bağlantısı görünür; uygulama çökmez (TC-VIS-14). — widget testi (açıklama ve bağlantı), elle (gerçek izin penceresi)
- **AC-7.13** Kural testleri: RT-06, RT-09; üyenin kendi adına giriş kaydı oluşturması; çıkışta `memberId` alanının değiştirilmesi — hepsi reddedilir (TC-VIS-15). Ayrıca uygulamanın giriş ve çıkışta yaptığı toplu yazmalar ile giriş-çıkış ekranlarının sorguları emülatörde kurallardan geçer (olumlu senaryolar, `firestore-tests/tests/05-app-flows.test.js`). — kural testi
- **AC-7.14** S15'te QR kodun içeriği oturumdaki üyenin kimliğini taşır; geçerli üyelik yokken uyarı bandı, geçmiş boşken boş durum görünür; geçmiş yeniden eskiye listelenir ve çıkışı olmayan kayıtta "İçeride" yazar. — widget testi

Emülatörde kamera yoksa QR senaryoları elle girişle doğrulanır ve bu, raporda belirtilir.

## Kapsam Dışı

- Turnike donanımı, süreli QR kod, üyenin kendi kendine girişi, misafir girişi.
- Doluluğun ana sayfalarda gösterilmesi ve giriş raporu (küme 13).

## Çıktılar

`lib/core/utils/visit_utils.dart`, `lib/repositories/gym_visit_repository.dart`, `lib/providers/visit/*`, `lib/screens/member/qr_screen.dart`, `lib/screens/gym/check_in_screen.dart`, `lib/screens/gym/member_detail_screen.dart` (son girişler), `test/unit/visit/*`
