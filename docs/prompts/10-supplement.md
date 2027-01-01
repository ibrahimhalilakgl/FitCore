# 10 – Takviye

**Amaç:** Takviye kataloğunu yönetmek ve antrenörün öğrencisine özel takviye kullanım planı hazırlaması.

**Bağlam:** P-2.5 `Supplement` ve `SupplementPlan` modelleri, P-2.9 ilgili kurallar, P-2.11 `supplements.json`, P-9.1 iki sekmeli katalog ekranı (S09), P-8.7 `TrainerClientRepository` ve S26 çerçevesi. Dayanılan dokümanlar: `modules/supplement.md` (tamamı), `docs/04` Bölüm 4.20 ve 4.21, `docs/06` Bölüm 4.3 ve 6.2.

**Karşılanan gereksinimler:** FR-SUP-01 – FR-SUP-06. **Ekranlar:** S09 (takviye sekmesi), S20, S28; S26'ya Takviye sekmesi.

## Promptlar

### P-10.1 – Takviye kataloğu
```text
lib/repositories/supplement_repository.dart: ortak ("global") ve salona özel takviyeleri
birlikte okuma; ada göre arama; kategoriye göre süzme; ekleme; düzenleme; etkinliği
değiştirme; seedSampleCatalog() — assets/seed/supplements.json kayıtlarını yükler.
Takviye silinmez, pasifleştirilir (BR-SUP-01). Düzenleme yetkisi P-9.1'deki canEdit ile aynı
kurala bağlıdır (BR-SUP-02).
S09 Katalog ekranının "Takviyeler" sekmesini yaz: arama, kategori süzgeci; satırda ad,
kategori, önerilen doz; ayrıntıda açıklama ve uyarı metni; ekleme ve düzenleme alt sayfada
(ad, kategori, açıklama, önerilen doz, uyarı metni, etkin anahtarı).
İki sekme aynı arama, süzgeç ve liste bileşenlerini kullansın; kodu yineleme.
"Örnek kataloğu yükle" işlemi takviyeleri de yüklesin.
```

### P-10.2 – Takviye planı verisi ve kuralları
```text
lib/repositories/supplement_plan_repository.dart: öğrencinin planları; üyenin etkin planı
(canlı); createPlan, updatePlan, archive.
- Plan yalnızca antrenörün etkin öğrencisi için oluşturulabilir (BR-SUP-03); ilişki
  sonlanınca antrenör planı göremez ve değiştiremez, üye görmeye devam eder (BR-SUP-10).
- Kalemler ayrı koleksiyon değildir; planın items dizisinde tutulur ve planla birlikte tek
  kayıt olarak yazılır. Kalem takviyenin adını kopyalar; uyarı metni kopyalanmaz (BR-SUP-07).
- createPlan tek toplu yazmadır (BR-SUP-05): üyenin mevcut etkin planı "archived", yeni plan
  "active", üyeye supplement_plan_assigned bildirimi. Taslak durumu yoktur.
- Arşivlenmiş plan değiştirilemez (BR-SUP-06).
Saf işlevler:
- hasDuplicateItem(items, candidate): aynı takviye aynı kullanım zamanıyla iki kez eklenemez
  (BR-SUP-04).
- groupByTiming(items): kalemleri kullanım zamanına göre, Sabah, Antrenman öncesi, Antrenman
  sonrası, Yemekle, Akşam sırasıyla gruplar.
test/unit/supplement/ altında testleri yaz.
```

### P-10.3 – Plan düzenleyici
```text
S26 Öğrenci detayına "Takviye" sekmesini yaz: öğrencinin planları (etkin üstte); satırda
başlık, kalem sayısı, tarih aralığı, durum etiketi; "Yeni plan".
S28 Takviye planı düzenleyici ekranını yaz: başlık, başlangıç ve bitiş tarihi, genel not;
kalem listesi (takviye adı, doz, kullanım zamanı; düzenleme ve silme); "Kalem ekle" —
katalog seçici (yalnızca etkin takviyeler), sonra doz (varsayılan: önerilen doz), kullanım
zamanı ve not. Bir plan 1–10 kalem içerir. "Kaydet" planı ve kalemlerini birlikte kaydeder;
etkin planda "Arşivle"; arşivlenmiş plan salt okunur.
Ekranın üstünde kapatılamayan uyarı bandı: "Takviye kullanmadan önce hekiminize danışın."
(BR-SUP-08). Ekran metinlerinde tıbbi tavsiye dili kullanma; doz, antrenörün yazdığı metin
olarak gösterilir.
```

### P-10.4 – Üyenin takviye planı
```text
S20 Takviye planım ekranını yaz: etkin planın başlığı, antrenörü, tarih aralığı ve genel
notu; kalemler groupByTiming ile gruplanmış; her kalemde takviye adı, doz, not ve katalogdaki
güncel uyarı metni (varsa). Üstte kapatılamayan hekim uyarısı bandı.
Boş durum: "Etkin takviye planınız yok" — "Antrenörünüz plan hazırladığında burada görünür."
```

### P-10.5 – Modül anahtarına göre gizleme (Ö2)
```text
Salonun takviye modülü kapalıyken S20, S28 ve S26'daki Takviye sekmesi gizlenir; S09'daki
Takviyeler sekmesi yalnızca platform yöneticisine görünür (BR-SUP-09). P-5.6'daki modül
anahtarı yazıldıktan sonra uygulanır.
```

## Kabul Kriterleri

- **AC-10.1** `items` dizisi modele ve modelden veriye dönüştürülürken kalemler eksiksiz ve aynı sırada kalır (TC-SUP-01). — birim testi
- **AC-10.2** `hasDuplicateItem`: aynı takviye ve aynı zaman için true, aynı takviye farklı zaman için false döner (BR-SUP-04, TC-SUP-02). — birim testi
- **AC-10.3** `groupByTiming` kalemleri belirtilen sırayla gruplar; boş grup üretmez. — birim testi
- **AC-10.4** Plan oluşturma toplu yazması eski etkin planı `archived`, yenisini `active` yapar ve bildirim ekler (BR-SUP-05, TC-SUP-05). — birim testi
- **AC-10.5** Kalemsiz plan kaydedilemez: "Plana en az bir takviye ekleyin." (TC-SUP-06). — widget testi
- **AC-10.6** Antrenörün eklediği salona özel takviye yalnızca o salonda görünür (TC-SUP-03). — elle
- **AC-10.7** Antrenör üç kalemli plan hazırlayınca üye bildirim alır ve S20'de kalemleri zamana göre gruplanmış görür (TC-SUP-04). — widget testi, elle
- **AC-10.8** Antrenör etkin planda bir dozu değiştirince üyenin ekranı güncellenir (TC-SUP-07). — widget testi, elle
- **AC-10.9** Hekim uyarısı S20 ve S28'de her zaman görünür (BR-SUP-08, TC-SUP-08). — widget testi
- **AC-10.10** Uyarı metni olan takviye plandaysa üye S20'de o kalemin altında uyarıyı görür (TC-SUP-09). — widget testi, elle
- **AC-10.11** Kural testleri: RT-16, RT-19; üyenin plan yazması; salon yöneticisinin plan okuması — hepsi reddedilir (TC-SUP-10). Ayrıca uygulamanın takviye kataloğu ve planı işlemlerinde yaptığı toplu yazmalar ve sorgular emülatörde kurallardan geçer (olumlu senaryolar, `firestore-tests/tests/05-app-flows.test.js`). — kural testi

## Kapsam Dışı

- Takviye satışı, stok takibi, beslenme planı, üyenin kullanım takibi.

## Çıktılar

`lib/repositories/supplement_repository.dart`, `lib/repositories/supplement_plan_repository.dart`, `lib/providers/supplement/*`, `lib/screens/common/catalog_screen.dart` (Takviyeler sekmesi), `lib/screens/trainer/supplement_plan_editor_screen.dart`, `lib/screens/trainer/client_detail_screen.dart` (Takviye sekmesi), `lib/screens/member/supplement_plan_screen.dart`, `test/unit/supplement/*`, `test/widget/supplement/*`
