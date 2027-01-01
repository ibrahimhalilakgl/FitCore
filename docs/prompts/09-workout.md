# 09 – Antrenman

**Amaç:** Egzersiz kataloğunu yönetmek; antrenörün öğrencisine özel antrenman programı hazırlaması; üyenin programını görmesi ve yaptığı antrenmanı kaydetmesi.

**Bağlam:** P-2.5 `Exercise`, `WorkoutProgram`, `ProgramExercise`, `WorkoutLog` modelleri, P-2.9 ilgili kurallar (`isMyClient`), P-2.11 `exercises.json`, P-8.7 `TrainerClientRepository` ve S26 çerçevesi. Dayanılan dokümanlar: `modules/workout.md` (tamamı), `docs/04` Bölüm 4.16–4.19 ve 8, `docs/06` Bölüm 4.3 ve 6.2.

**Karşılanan gereksinimler:** FR-WRK-01 – FR-WRK-09. **Ekranlar:** S09 (egzersiz sekmesi), S19, S27; S26'ya Program sekmesi.

## Promptlar

### P-9.1 – Egzersiz kataloğu
```text
lib/repositories/exercise_repository.dart: ortak ("global") ve kullanıcının salonuna özel
egzersizleri birlikte okuma; ada göre arama; kas grubuna göre süzme; ekleme; düzenleme;
etkinliği değiştirme; seedSampleCatalog() — assets/seed/exercises.json kayıtlarını gymId
"global" ile yükler.
- Kullanıcıya ortak kayıtlar ve kendi salonunun kayıtları gösterilir; başka salonunkiler
  gösterilmez (BR-WRK-01).
- Egzersiz silinmez, pasifleştirilir (BR-WRK-02).
- canEdit(exercise, permissions, userGymId): ortak kaydı yalnızca catalog.manage_global,
  salona özel kaydı o salonda catalog.manage_gym yetkisi olan düzenler (BR-WRK-03).
- Ortak ve salona özel kayıtlar tek sorguyla okunamıyorsa iki sorguyu birleştir ve raporda
  hangisini kullandığını belirt.
S09 Katalog ekranını iki sekmeli olarak kur ve "Egzersizler" sekmesini yaz: arama, kas grubu
süzgeci; satırda ad, kas grubu, ekipman, zorluk; salona özel kayıtta "Salona özel", pasifte
"Pasif" etiketi; ayrıntıda açıklama ve video bağlantısı; "Egzersiz ekle" ve düzenleme alt
sayfada. Düzenleme düğmesi yalnızca canEdit true ise görünür. Platform yöneticisine, katalog
boşken "Örnek kataloğu yükle" düğmesi gösterilir. "Takviyeler" sekmesi P-10.1'de yazılacak.
```

### P-9.2 – Program verisi ve kuralları
```text
lib/repositories/workout_program_repository.dart: öğrencinin programları; program ve satırları
(programId, dayNumber, orderIndex sırasıyla); program oluşturma ve başlığını düzenleme;
satır ekleme, düzenleme, silme; iki satırın sırasını tek toplu yazmada değiştirme
(BR-WRK-09); publish ve archive.
- Program yalnızca antrenörün etkin öğrencisi için oluşturulabilir (BR-WRK-04).
- Durum geçişleri: draft → active, active → archived, draft → archived; arşivlenmiş program
  değiştirilemez, etkin program düzenlenebilir (BR-WRK-05).
- program_exercises kayıtları gymId, trainerId ve memberId alanlarını programdan kopyalar;
  egzersizin adını ve kas grubunu katalogdan kopyalar.
- publish tek toplu yazmadır (BR-WRK-07): üyenin mevcut etkin programı "archived", yeni
  program "active", üyeye program_assigned bildirimi.
- Üyenin program sorgusu taslakları dışarıda bırakan durum süzgecini içerir (BR-WRK-10).
Saf işlevler:
- canPublish(program, rows): her günün başlığı dolu ve her günde en az bir satır (BR-WRK-06).
- todaysDayNumber(daysPerWeek, lastLoggedDay): son kaydedilen günden sonraki gün; son günden
  sonra yeniden 1; kayıt yoksa 1 (BR-WRK-12).
test/unit/workout/ altında bu işlevlerin ve canEdit'in testlerini yaz.
```

### P-9.3 – Program düzenleyici
```text
S26 Öğrenci detayına "Program" sekmesini yaz: öğrencinin programları (etkin üstte, sonra
taslaklar ve arşivlenenler); satırda başlık, hedef, durum etiketi, tarih aralığı; "Yeni
program".
S27 Program düzenleyici ekranını modules/workout.md Bölüm 4'e göre yaz:
- Başlık bölümü: başlık, hedef, haftalık gün sayısı, başlangıç ve bitiş tarihi, açıklama —
  "Kaydet". Program ilk kez kaydedilince taslak olarak oluşur; satırlar ancak bundan sonra
  eklenebilir.
- Günler: haftalık gün sayısı kadar sekme; her günün başlığı düzenlenebilir.
- Günün satırları: egzersiz adı, set × tekrar, dinlenme, ağırlık; yukarı ve aşağı taşıma,
  düzenleme, silme. Satır işlemleri anında kaydedilir.
- "Egzersiz ekle": katalog seçici (arama, kas grubu süzgeci, yalnızca etkin egzersizler),
  sonra set, tekrar, dinlenme, ağırlık ve not alt sayfası.
- Alt çubuk: taslakta "Yayınla" (canPublish false ise "Yayınlamadan önce her güne en az bir
  egzersiz ekleyin."), etkin programda "Arşivle". Arşivlenmiş program salt okunur.
- Haftalık gün sayısı azaltılırsa kaldırılan günlerin satırları onaydan sonra silinir
  (BR-WRK-08).
Öğrenci ilişkisi sonlanmışsa antrenör programı göremez ve değiştiremez; "Bu üye artık
öğrenciniz değil." gösterilir. Üye programını görmeye devam eder (BR-WRK-13).
```

### P-9.4 – Üyenin programı
```text
S19 Antrenman programım ekranını yaz: etkin programın başlığı, hedefi, antrenörü ve tarih
aralığı; gün seçici (Gün 1 … Gün N, başlıklarıyla); seçilen günün egzersiz kartları (ad, kas
grubu, set × tekrar, dinlenme, ağırlık, antrenör notu). Program canlı dinlenir; antrenörün
değişikliği yenileme gerektirmeden yansır.
Boş durum: "Etkin programınız yok" — "Antrenörünüz program hazırladığında burada görünür."
```

### P-9.5 – Antrenman kaydı ve geçmiş (Ö2)
```text
lib/repositories/workout_log_repository.dart: üyenin kayıtları; ekleme, düzenleme, silme;
antrenör için öğrencinin kayıtları (BR-WRK-11).
- S19'a "Antrenmanı tamamla" alt sayfası (süre, tamamlanan egzersiz sayısı, zorluk 1–5, not)
  ve "Geçmiş" bölümü (antrenman kayıtları ve arşivlenmiş programlar; FR-WRK-09).
- S26'nın Program sekmesine öğrencinin antrenman kayıtları listesi (FR-WRK-08).
- todaysDayNumber hesabına son antrenman kaydını bağla.
```

## Kabul Kriterleri

- **AC-9.1** `canPublish`: boş günü ya da başlıksız günü olan program için false, her günü dolu program için true döner (BR-WRK-06, TC-WRK-01). — birim testi
- **AC-9.2** `todaysDayNumber`: kayıt yokken 1; 3 günlük programda son kayıt 3. günse yine 1 (BR-WRK-12, TC-WRK-02). — birim testi
- **AC-9.3** `canEdit`: antrenör ortak egzersizi düzenleyemez, kendi salonunun egzersizini düzenleyebilir, başka salonunkini düzenleyemez (BR-WRK-03). — birim testi
- **AC-9.4** Satır taşıma iki satırın `orderIndex` değerini yer değiştirir (BR-WRK-09). — birim testi
- **AC-9.5** Yayınlama toplu yazması eski etkin programı `archived`, yenisini `active` yapar ve bildirim ekler (BR-WRK-07, TC-WRK-09). — birim testi
- **AC-9.6** Platform yöneticisi örnek kataloğu yükleyince ortak egzersizler her salonda görünür (TC-WRK-03). — elle
- **AC-9.7** Antrenörün eklediği salona özel egzersiz yalnızca o salonda görünür (TC-WRK-04). — elle
- **AC-9.8** Antrenör ortak egzersizde düzenleme düğmesini görmez (TC-WRK-05). — widget testi
- **AC-9.9** Taslak program üyeye görünmez; yayınlanınca üye bildirim alır ve S19'da görür (TC-WRK-06, TC-WRK-08). — widget testi, elle
- **AC-9.10** Bir günü boş program yayınlanamaz; uyarı mesajı görünür (TC-WRK-07). — widget testi
- **AC-9.11** Antrenör etkin programda bir satırı değiştirince üyenin ekranı yenileme gerektirmeden güncellenir (TC-WRK-10). — widget testi, elle
- **AC-9.12** Katalogda arama ve kas grubu süzgeci yalnızca eşleşen egzersizleri gösterir (TC-WRK-12). — birim testi
- **AC-9.13** Kural testleri: RT-16, RT-19; üyenin program yazması; salon yöneticisinin program okuması; üyenin taslak programı okuması — hepsi reddedilir (TC-WRK-13). Ayrıca uygulamanın katalog ve program işlemlerinde yaptığı toplu yazmalar ve sorgular emülatörde kurallardan geçer (olumlu senaryolar, `firestore-tests/tests/05-app-flows.test.js`). — kural testi
- **AC-9.14** S27'de program "Kaydet" ile taslak olarak oluşur; güne egzersiz eklenir, satır taşınır; bütün günler dolunca yayınlanır ve alt çubuk "Arşivle" olur; arşivlenmiş programda düzenleme düğmeleri görünmez; ilişkisi sonlanmış üyede "Bu üye artık öğrenciniz değil." görünür. S26'nın Program sekmesi programları etkin, taslak, arşivlenmiş sırasıyla listeler (TC-WRK-06, TC-WRK-08). — widget testi

## Kapsam Dışı

- Egzersiz görseli ya da video yükleme, hazır program şablonları, set bazında kayıt.
- Takviye kataloğu ve planı (küme 10); bugünün antrenmanının ana sayfada gösterilmesi (küme 13).

## Çıktılar

`lib/repositories/exercise_repository.dart`, `lib/repositories/workout_program_repository.dart`, `lib/repositories/workout_log_repository.dart`, `lib/providers/workout/*`, `lib/screens/common/catalog_screen.dart`, `lib/screens/trainer/program_editor_screen.dart`, `lib/screens/trainer/client_detail_screen.dart` (Program sekmesi), `lib/screens/member/program_screen.dart`, `test/unit/workout/*`, `test/widget/workout/*`
