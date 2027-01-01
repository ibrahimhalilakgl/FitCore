# Modül: Antrenman (WRK)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.7, `04` Bölüm 4.16–4.19, `05`, `06` |
| **Prompt dokümanı** | `prompts/09-workout.md` |

## 1. Amaç ve kapsam

Egzersiz kataloğunun yönetilmesi; antrenörün öğrencisine özel antrenman programı hazırlaması; üyenin programını görmesi ve yaptığı antrenmanı kaydetmesi.

| Kapsam içi | Kapsam dışı |
|---|---|
| Ortak ve salona özel egzersiz kataloğu | Egzersiz görseli ya da video yükleme (yalnızca bağlantı) |
| Gün ve egzersiz satırlarından oluşan program | Hazır program şablonları |
| Taslak, etkin, arşiv durumları | Üyenin kendi programını hazırlaması |
| Antrenman kaydı (Ö2) | Set bazında ağırlık ve tekrar kaydı |

## 2. Gereksinimler

FR-WRK-01 – FR-WRK-09 (`02`, Bölüm 3.7).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `exercises` | Katalog; `gymId` salon kimliği ya da `"global"` |
| `workout_programs` | Program başlığı ve durumu |
| `program_exercises` | Programın gün ve egzersiz satırları |
| `workout_logs` | Üyenin antrenman kayıtları |
| `trainer_clients` | Antrenörün program yazabileceği üyeleri belirler |

## 4. Ekranlar

### S09 – Katalog, egzersiz sekmesi

- Ortak egzersizler ve kullanıcının salonuna özel egzersizler birlikte, ada göre listelenir. Salona özel kayıtlarda "Salona özel" etiketi bulunur.
- Arama: ada göre. Süzgeç: kas grubu.
- Satır: ad, kas grubu, ekipman, zorluk; pasifse "Pasif" etiketi.
- Satıra dokununca ayrıntı: açıklama ve varsa video bağlantısı.
- "Egzersiz ekle" ve düzenleme alt sayfada: ad, kas grubu, ekipman, zorluk, açıklama, video bağlantısı, etkin anahtarı. Kullanıcı yalnızca düzenleme yetkisi olan kayıtlarda düzenleme düğmesini görür (BR-WRK-03).
- Platform yöneticisinde ek işlem: "Örnek kataloğu yükle" (`04`, Bölüm 8); katalog boşken gösterilir.

### S26 – Öğrenci detayı, Program sekmesi

- Öğrencinin programları: etkin olan üstte, sonra taslaklar ve arşivlenenler. Satır: başlık, hedef, durum etiketi, tarih aralığı.
- "Yeni program" S27'yi boş açar; satıra dokununca S27 o programla açılır.
- Ö2: antrenman kayıtları listesi (tarih, gün başlığı, süre, tamamlanan/toplam egzersiz, zorluk).

### S27 – Program düzenleyici

- **Başlık bölümü:** başlık, hedef, haftalık gün sayısı, başlangıç ve bitiş tarihi, açıklama — "Kaydet".
- **Günler:** haftalık gün sayısı kadar sekme (Gün 1 … Gün N); her günün başlığı düzenlenebilir.
- **Günün egzersizleri:** sıralı liste; satırda egzersiz adı, set × tekrar, dinlenme, ağırlık. Satır yukarı ve aşağı taşınabilir, düzenlenebilir, silinebilir.
- "Egzersiz ekle": katalog seçici (arama ve kas grubu süzgeci, yalnızca etkin egzersizler); seçimden sonra set, tekrar, dinlenme, ağırlık ve not alt sayfası.
- Alt çubuk, duruma göre: taslakta "Yayınla"; etkin programda "Arşivle". Arşivlenmiş program salt okunurdur.
- Program ilk kez "Kaydet" ile taslak olarak oluşturulur; egzersiz satırları ancak bundan sonra eklenebilir. Satır ekleme, düzenleme ve silme anında kaydedilir.

### S19 – Antrenman programım

- Etkin programın başlığı, hedefi, antrenörü ve tarih aralığı.
- Gün seçici (Gün 1 … Gün N, başlıklarıyla); seçilen günün egzersiz kartları: ad, kas grubu, set × tekrar, dinlenme, ağırlık, antrenör notu.
- Ö2: "Antrenmanı tamamla" alt sayfası (süre, tamamlanan egzersiz sayısı, zorluk, not) ve "Geçmiş" bölümü (antrenman kayıtları, arşivlenmiş programlar).
- Boş durum: "Etkin programınız yok" — "Antrenörünüz program hazırladığında burada görünür."

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-WRK-01 | Katalogda kullanıcıya ortak kayıtlar ve kendi salonunun kayıtları gösterilir. Başka salonun kayıtları görünmez. |
| BR-WRK-02 | Egzersiz silinmez, pasifleştirilir. Pasif egzersiz yeni program satırında seçilemez; mevcut satırlar egzersizin adını kopyaladığı için etkilenmez. |
| BR-WRK-03 | Ortak egzersizi yalnızca platform yöneticisi; salona özel egzersizi o salonun yöneticisi ve antrenörleri ekler ve düzenler. |
| BR-WRK-04 | Program yalnızca antrenörün etkin öğrencisi için oluşturulabilir. |
| BR-WRK-05 | Durum geçişleri: `draft` → `active` (yayınla), `active` → `archived` (arşivle), `draft` → `archived`. Arşivlenmiş program değiştirilemez. Etkin program düzenlenebilir; değişiklik üyeye anında yansır. |
| BR-WRK-06 | Yayınlama koşulu: her günün başlığı dolu ve her günde en az bir egzersiz satırı var. |
| BR-WRK-07 | Bir üyenin tek etkin programı olur. Yayınlama tek toplu yazmadır: üyenin mevcut etkin programı `archived`, yeni program `active` yapılır ve üyeye `program_assigned` bildirimi oluşturulur. |
| BR-WRK-08 | Haftalık gün sayısı azaltılırsa, kaldırılan günlerin satırları onay alındıktan sonra silinir. |
| BR-WRK-09 | Satır sırası `orderIndex` ile tutulur; taşıma iki satırın sırasını tek toplu yazmada değiştirir. |
| BR-WRK-10 | Üye taslak programı göremez; program kaydı Security Rules tarafından da gizlenir. |
| BR-WRK-11 | Antrenman kaydı (Ö2) yalnızca etkin programın bir günü için oluşturulur. Üye kendi kaydını düzenleyebilir ve silebilir. |
| BR-WRK-12 | Ana sayfadaki "bugünün antrenmanı": son antrenman kaydındaki günden sonraki gün (son günden sonra yeniden Gün 1). Kayıt yoksa Gün 1. |
| BR-WRK-13 | Antrenör–öğrenci ilişkisi sonlanınca antrenör o üyenin programlarını göremez ve değiştiremez; üye programını görmeye devam eder. |

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Egzersiz adı | Zorunlu; 2–60 karakter | "Egzersiz adı 2 ile 60 karakter arasında olmalıdır." |
| Kas grubu, ekipman, zorluk | Zorunlu; listeden seçilir | "Bu alan zorunludur." |
| Açıklama | İsteğe bağlı; en fazla 500 karakter | "En fazla 500 karakter girebilirsiniz." |
| Video bağlantısı | İsteğe bağlı; `https://` ile başlar | "Geçerli bir bağlantı girin." |
| Program başlığı | Zorunlu; 3–60 karakter | "Başlık 3 ile 60 karakter arasında olmalıdır." |
| Haftalık gün sayısı | 1–7 | "Değer 1 ile 7 arasında olmalıdır." |
| Bitiş tarihi | İsteğe bağlı; başlangıçtan sonra | "Bitiş, başlangıçtan sonra olmalıdır." |
| Gün başlığı | Zorunlu; 2–40 karakter | "Gün başlığı 2 ile 40 karakter arasında olmalıdır." |
| Set | 1–10 | "Değer 1 ile 10 arasında olmalıdır." |
| Tekrar | Zorunlu; en fazla 10 karakter ("12", "8-12") | "Tekrar sayısını girin." |
| Dinlenme | 0–600 saniye | "Değer 0 ile 600 arasında olmalıdır." |
| Ağırlık | İsteğe bağlı; 0–500 kg | "Değer 0 ile 500 arasında olmalıdır." |
| Antrenman süresi | 1–300 dakika | "Değer 1 ile 300 arasında olmalıdır." |

## 7. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Kataloğu okuma | `exercises` okunur | Etkin oturum |
| Ortak egzersiz ekleme, düzenleme | `exercises` (`gymId: "global"`) | `catalog.manage_global` |
| Salona özel egzersiz ekleme, düzenleme | `exercises` (`gymId`: salon) | `catalog.manage_gym` |
| Örnek kataloğu yükleme | `exercises` (toplu) | `catalog.manage_global` |
| Program oluşturma, başlığını düzenleme | `workout_programs` | `program.manage`, etkin öğrenci |
| Satır ekleme, düzenleme, taşıma, silme | `program_exercises` | `program.manage`, etkin öğrenci |
| Yayınlama | `workout_programs` (yeni ve varsa eski), `notifications` | `program.manage`, etkin öğrenci |
| Arşivleme | `workout_programs` | `program.manage`, etkin öğrenci |
| Üyenin programını görmesi | `workout_programs`, `program_exercises` okunur | `program.read_own` |
| Antrenman kaydı ekleme, düzenleme, silme | `workout_logs` | `workout_log.manage_own` |
| Antrenörün kayıtları görmesi | `workout_logs` okunur | `workout_log.read_clients`, etkin öğrenci |

## 8. Yetkilendirme

- Koleksiyon kuralları: `06`, Bölüm 6.2.
- Antrenörün erişimi yetkiye ek olarak `isMyClient(memberId)` koşuluna bağlıdır.
- Salon yöneticisi programları ve antrenman kayıtlarını göremez.

## 9. Hata durumları

| Durum | Mesaj |
|---|---|
| Boş günü olan program yayınlanmak istenir | "Yayınlamadan önce her güne en az bir egzersiz ekleyin." |
| Katalogda etkin egzersiz yok | "Katalogda egzersiz yok. Önce katalogdan egzersiz ekleyin." |
| Ortak katalog doluyken örnek katalog yeniden yüklenmek istenir | "Ortak katalog zaten yüklü." |
| Kullanıcının egzersiz ekleyebileceği bir katalog yok (ortak katalog yetkisi ve salonu yok) | "Egzersiz ekleyebileceğiniz bir katalog yok." |
| Öğrenci ilişkisi bu arada sonlanmış | "Bu üye artık öğrenciniz değil." |
| Arşivlenmiş program düzenlenmek istenir | Düzenleme düğmeleri gösterilmez; istek yine de gelirse "Arşivlenmiş program değiştirilemez." |
| Program bu arada başka bir duruma geçmiş (ör. zaten yayınlanmış) | "Bu programın durumu değişti." |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| APT | Erişim `trainer_clients` kaydına bağlıdır; S26 bu modülün sekmesini barındırır |
| SUP | Katalog ekranı (S09) iki modül arasında ortaktır |
| NTF | Program yayınlanınca bildirim |
| DSH | Bugünün antrenmanı üye ana sayfasında gösterilir |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-WRK-01 | Birim testi: yayınlama koşulu (BR-WRK-06) | Boş günü olan program reddedilir |
| TC-WRK-02 | Birim testi: bugünün antrenmanı (BR-WRK-12) | Kayıt yokken Gün 1; son günden sonra yeniden Gün 1 |
| TC-WRK-03 | Platform yöneticisi örnek kataloğu yükler | Ortak egzersizler tüm salonlarda görünür |
| TC-WRK-04 | Antrenör salona özel egzersiz ekler | Kayıt yalnızca o salonun kullanıcılarına görünür |
| TC-WRK-05 | Antrenör ortak bir egzersizi açar | Düzenleme düğmesi görünmez |
| TC-WRK-06 | Antrenör öğrencisine taslak program oluşturur, iki güne egzersiz ekler, sıralar | Satırlar doğru sırada kaydedilir; üye programı henüz görmez |
| TC-WRK-07 | Bir günü boş program yayınlanmak istenir | Uyarı mesajı; durum `draft` kalır |
| TC-WRK-08 | Program yayınlanır | Durum `active` olur; üye bildirim alır ve S19'da programı görür |
| TC-WRK-09 | Etkin programı olan üyeye ikinci program yayınlanır | Eski program `archived`, yenisi `active` olur |
| TC-WRK-10 | Antrenör etkin programda bir satırın setini değiştirir | Üyenin ekranı yenileme gerektirmeden güncellenir |
| TC-WRK-11 | Üye antrenmanı tamamlar (Ö2) | Kayıt oluşur; antrenör S26'da görür; ana sayfada sonraki gün önerilir |
| TC-WRK-12 | Katalogda arama ve kas grubu süzgeci denenir | Yalnızca eşleşen egzersizler listelenir |
| TC-WRK-13 | Rules testleri: RT-16, RT-19; üyenin program yazması; salon yöneticisinin program okuması; üyenin taslak programı okuması | Tümü reddedilir |
