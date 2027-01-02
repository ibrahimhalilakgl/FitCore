# 12 – Bildirim ve Duyuru

**Amaç:** Kullanıcıyı kendisini ilgilendiren olaylardan uygulama içinde haberdar etmek ve salonun ya da platformun duyurularını yayınlamak.

**Bağlam:** P-2.5 `AppNotification` ve `Announcement` modelleri, P-2.6 `NotificationRepository.addToBatch`, P-2.9 ilgili kurallar. Bildirimi doğuran işlemler önceki kümelerde yazıldı: P-4.4, P-5.2, P-6.4, P-6.5, P-8.4 – P-8.6, P-9.2, P-10.2. Dayanılan dokümanlar: `modules/notification.md` (tamamı), `docs/04` Bölüm 4.23 ve 4.24, `docs/06` Bölüm 6.2, `docs/05` Bölüm 3 ve 10.

**Karşılanan gereksinimler:** FR-NTF-01 – FR-NTF-07. **Ekranlar:** S06, S08.

## Promptlar

### P-12.1 – Bildirim metin şablonları
```text
lib/core/constants/notification_texts.dart: modules/notification.md Bölüm 5'teki her olay
için başlık ve metin üreten saf işlevler (ör. membershipGranted(packageName, endDate) →
başlık "Üyeliğiniz başladı", metin "{paket} üyeliğiniz {bitiş} tarihine kadar geçerli.").
Tarih ve saatler docs/05 Bölüm 10'daki biçimlerle yazılır.
Önceki kümelerde bildirim oluşturan her yerde düz yazılmış metinleri bu işlevlerle değiştir;
metinler artık tek yerde dursun (BR-NTF-02).
test/unit/notification/notification_texts_test.dart dosyasını yaz.
```

### P-12.2 – Bildirimler ekranı ve zil rozeti
```text
NotificationRepository'ye ekle: kullanıcının bildirimleri (sayfalı, yeniden eskiye);
okunmamış sayısını canlı dinleme (BR-NTF-06); markRead; markAllRead — okunmamışları tek toplu yazmada
günceller (BR-NTF-05); delete. Güncelleme isteği yalnızca isRead alanını içerir (BR-NTF-04).
S06 Bildirimler ekranını yaz: satırda türe özgü simge, başlık, metin, göreli zaman;
okunmamış bildirim kalın yazıyla ve nokta işaretiyle; dokununca okundu olur; üst çubukta
"Tümünü okundu yap"; satır yana kaydırılarak silinir.
Boş durum: "Bildiriminiz yok".
lib/widgets/notification_bell.dart: okunmamış sayısını rozet olarak gösteren ve S06'yı açan
üst çubuk düğmesi. Ana sayfalara küme 13'te yerleştirilecek.
```

### P-12.3 – Duyurular
```text
lib/repositories/announcement_repository.dart: kullanıcının salonunun ve sistemin ("global")
duyurularını birlikte okuma (sabitlenenler üstte, sonra yeniden eskiye); ekleme, düzenleme,
silme. Tek sorgu kurallarca kabul edilmiyorsa iki sorguyu birleştir.
Saf işlevler:
- visibleTo(announcements, viewer): üye yalnızca "all" ve "members", antrenör yalnızca "all"
  ve "trainers" duyurularını görür; duyuruyu yazabilen yöneticiler hepsini görür
  (BR-NTF-09).
- canPin(announcements): bir salonda en fazla 3 sabit duyuru (BR-NTF-10).
S08 Duyurular ekranını yaz: satırda başlık, metnin ilk iki satırı, yayın tarihi, yayınlayan;
sabitlenmişse iğne simgesi; sistem duyurusunda "Sistem" etiketi; dokununca tamamı açılır.
announcement.manage_gym yetkisi olan kullanıcıda "Duyuru ekle" ve kendi salonunun
duyurularında düzenleme ve silme (BR-NTF-08); form alt sayfada (başlık, metin, hedef kitle,
sabitle). Duyuru yayınlamak kullanıcılara ayrıca bildirim oluşturmaz (BR-NTF-11).
Boş durum: "Henüz duyuru yok".
```

### P-12.4 – Olay denetimi
```text
modules/notification.md Bölüm 5'teki tabloda yer alan ve Ö2 olarak işaretlenmemiş her olay
için şunları tek tek doğrula ve sonucu olay olay raporla:
1. Bildirim, olayı doğuran işlemle aynı toplu yazmada oluşturuluyor (BR-NTF-01).
2. Alıcı, tür, başlık ve metin tablodakiyle aynı.
3. İşlemi yapan kullanıcı kendi işlemi için bildirim almıyor (BR-NTF-03).
4. Gönderen ile alıcı aynı salonda; yalnızca platform yöneticisi her kullanıcıya bildirim
   gönderebiliyor (BR-NTF-07).
Eksik ya da farklı olanı ilgili işlem denetleyicisinde düzelt ve hangi dosyayı
değiştirdiğini raporda belirt.
```

### P-12.5 – Bildirimden ekrana geçiş ve sistem duyurusu (Ö2)
```text
- Bildirime dokununca ilgili ekran açılsın (FR-NTF-04); hedef ekranlar
  modules/notification.md Bölüm 5'teki "Açılan ekran" sütunundadır. İlgili kayıt artık yoksa
  "Bu kayıt artık mevcut değil." gösterilir.
- Platform yöneticisi S08'den sistem duyurusu (gymId "global") yayınlar, düzenler ve siler
  (FR-NTF-07).
```

## Kabul Kriterleri

- **AC-12.1** Her bildirim türü için başlık ve metin şablonu değişkenleri doğru yerleştirir (TC-NTF-01). — birim testi
- **AC-12.2** `visibleTo`: üye `trainers` duyurusunu, antrenör `members` duyurusunu görmez; salon yöneticisi hepsini görür (BR-NTF-09, TC-NTF-02). — birim testi
- **AC-12.3** `canPin`: üç sabit duyuru varken false döner (BR-NTF-10, TC-NTF-10). — birim testi
- **AC-12.4** `markAllRead` okunmamış bildirimleri tek toplu yazmada günceller (BR-NTF-05). — birim testi
- **AC-12.5** Üyeye üyelik verilince zil rozeti bir artar ve bildirim S06'da okunmamış görünür (TC-NTF-03). — widget testi, elle
- **AC-12.6** Bildirime dokununca okundu olur ve rozet azalır; "Tümünü okundu yap" rozeti kaldırır (TC-NTF-04, TC-NTF-05). — widget testi, elle
- **AC-12.7** Bildirim yana kaydırılarak silinir (TC-NTF-06). — widget testi, elle
- **AC-12.8** Yalnızca üyelere yönelik sabitlenmiş duyuruyu üyeler en üstte görür, antrenörler görmez (TC-NTF-07). — widget testi, elle
- **AC-12.9** Başka salonun üyesi bu salonun duyurusunu görmez (TC-NTF-09). — kural testi, elle
- **AC-12.10** Olay denetimi: Ö2 olmayan her olay doğru alıcıda, doğru tür, başlık ve metinle bildirim oluşturur; sonuç raporda olay olay listelenmiştir (TC-NTF-11). — birim testi, kural testi, elle
- **AC-12.11** Kural testleri: RT-20; başka salondaki kullanıcıya bildirim oluşturma; üyenin duyuru yazması; salon yöneticisinin sistem duyurusu yazması — hepsi reddedilir (TC-NTF-12). Ayrıca uygulamanın bildirim ve duyuru işlemlerinde yaptığı yazmalar ve sorgular emülatörde kurallardan geçer (olumlu senaryolar, `firestore-tests/tests/05-app-flows.test.js`). — kural testi

## Kapsam Dışı

- Push bildirim, e-posta, SMS, zamanlanmış bildirim.
- Zil rozetinin ve son duyuru kartının ana sayfalara yerleştirilmesi (küme 13).

## Çıktılar

`lib/core/constants/notification_texts.dart`, `lib/core/utils/announcement_utils.dart`, `lib/repositories/notification_repository.dart` (ek), `lib/repositories/announcement_repository.dart`, `lib/providers/notification/*`, `lib/widgets/notification_bell.dart`, `lib/screens/common/notifications_screen.dart`, `lib/screens/common/announcements_screen.dart`, `test/unit/notification/*`, `test/widget/notification/*`
