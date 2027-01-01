# Modül: Takviye (SUP)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.8, `04` Bölüm 4.20–4.21, `05`, `06` |
| **Prompt dokümanı** | `prompts/10-supplement.md` |

## 1. Amaç ve kapsam

Takviye kataloğunun yönetilmesi ve antrenörün öğrencisine özel takviye kullanım planı hazırlaması.

| Kapsam içi | Kapsam dışı |
|---|---|
| Ortak ve salona özel takviye kataloğu | Takviye satışı ve stok takibi |
| Kalemlerden oluşan kişiye özel plan | Beslenme ve diyet planı |
| Sağlık uyarılarının gösterilmesi | Üyenin kullanım takibi (alındı/alınmadı) |

## 2. Gereksinimler

FR-SUP-01 – FR-SUP-06 (`02`, Bölüm 3.8).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `supplements` | Katalog; `gymId` salon kimliği ya da `"global"` |
| `supplement_plans` | Plan ve içindeki kalemler (`items` dizisi) |
| `trainer_clients` | Antrenörün plan yazabileceği üyeleri belirler |
| `gyms` | `settings.modules.supplements` okunur |

## 4. Ekranlar

### S09 – Katalog, takviye sekmesi

- Ortak ve salona özel takviyeler birlikte, ada göre listelenir. Salona özel kayıtlarda "Salona özel" etiketi bulunur.
- Arama: ada göre. Süzgeç: kategori.
- Satır: ad, kategori, önerilen doz; pasifse "Pasif" etiketi.
- Ayrıntı: açıklama ve uyarı metni.
- "Takviye ekle" ve düzenleme alt sayfada: ad, kategori, açıklama, önerilen doz, uyarı metni, etkin anahtarı. Düzenleme düğmesi yalnızca yetkisi olan kayıtlarda görünür (BR-SUP-02).

### S26 – Öğrenci detayı, Takviye sekmesi

- Öğrencinin planları: etkin olan üstte, sonra arşivlenenler. Satır: başlık, kalem sayısı, tarih aralığı, durum etiketi.
- "Yeni plan" S28'i boş açar; satıra dokununca S28 o planla açılır.

### S28 – Takviye planı düzenleyici

- Alanlar: başlık, başlangıç ve bitiş tarihi, genel not.
- Kalemler: liste; satırda takviye adı, doz, kullanım zamanı. Satır düzenlenebilir ve silinebilir.
- "Kalem ekle": katalog seçici (arama ve kategori süzgeci, yalnızca etkin takviyeler); seçimden sonra doz (varsayılan: önerilen doz), kullanım zamanı ve not.
- Üstte sabit uyarı bandı: "Takviye kullanmadan önce hekiminize danışın." (FR-SUP-06).
- "Kaydet" planı ve kalemlerini birlikte kaydeder. Etkin planda "Arşivle" işlemi bulunur. Arşivlenmiş plan salt okunurdur.

### S20 – Takviye planım

- Etkin planın başlığı, antrenörü, tarih aralığı ve genel notu.
- Kalemler kullanım zamanına göre gruplanır (Sabah, Antrenman öncesi, Antrenman sonrası, Yemekle, Akşam); her kalemde takviye adı, doz, not ve varsa takviyenin uyarı metni.
- Üstte sabit uyarı bandı: "Takviye kullanmadan önce hekiminize danışın."
- Boş durum: "Etkin takviye planınız yok" — "Antrenörünüz plan hazırladığında burada görünür."

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-SUP-01 | Katalogda kullanıcıya ortak kayıtlar ve kendi salonunun kayıtları gösterilir. Takviye silinmez, pasifleştirilir; pasif takviye yeni kalemde seçilemez. |
| BR-SUP-02 | Ortak takviyeyi yalnızca platform yöneticisi; salona özel takviyeyi o salonun yöneticisi ve antrenörleri ekler ve düzenler. |
| BR-SUP-03 | Plan yalnızca antrenörün etkin öğrencisi için oluşturulabilir. |
| BR-SUP-04 | Bir plan 1 ile 10 arasında kalem içerir. Aynı takviye aynı kullanım zamanıyla iki kez eklenemez. |
| BR-SUP-05 | Plan `active` olarak oluşturulur; taslak durumu yoktur. Bir üyenin tek etkin planı olur: yeni plan kaydedilirken üyenin mevcut etkin planı aynı toplu yazmada `archived` yapılır ve üyeye `supplement_plan_assigned` bildirimi oluşturulur. |
| BR-SUP-06 | Etkin plan düzenlenebilir; değişiklik üyeye anında yansır. Arşivlenmiş plan değiştirilemez. |
| BR-SUP-07 | Kalem, takviyenin adını kopyalar; takviye sonradan pasifleştirilse ya da adı değişse de plan etkilenmez. Uyarı metni kopyalanmaz; S20'de katalogdaki güncel uyarı gösterilir. |
| BR-SUP-08 | Hekim uyarısı S20 ve S28'de her zaman görünür; kapatılamaz. |
| BR-SUP-09 | Salon takviye modülünü kapatırsa S20, S28 ve S26'daki Takviye sekmesi gizlenir; katalogdaki takviye sekmesi yalnızca platform yöneticisine görünür. Mevcut planlar silinmez. |
| BR-SUP-10 | Antrenör–öğrenci ilişkisi sonlanınca antrenör o üyenin planlarını göremez ve değiştiremez; üye planını görmeye devam eder. |

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Takviye adı | Zorunlu; 2–60 karakter | "Takviye adı 2 ile 60 karakter arasında olmalıdır." |
| Kategori | Zorunlu; listeden seçilir | "Bu alan zorunludur." |
| Önerilen doz | Zorunlu; en fazla 50 karakter | "Önerilen dozu girin." |
| Açıklama, uyarı metni | İsteğe bağlı; en fazla 500 karakter | "En fazla 500 karakter girebilirsiniz." |
| Plan başlığı | Zorunlu; 3–60 karakter | "Başlık 3 ile 60 karakter arasında olmalıdır." |
| Bitiş tarihi | İsteğe bağlı; başlangıçtan sonra | "Bitiş, başlangıçtan sonra olmalıdır." |
| Kalemler | En az 1, en fazla 10 | "Plana en az bir takviye ekleyin." |
| Kalem dozu | Zorunlu; en fazla 50 karakter | "Dozu girin." |
| Kullanım zamanı | Zorunlu; listeden seçilir | "Bu alan zorunludur." |
| Kalem notu, genel not | İsteğe bağlı; en fazla 200 karakter | "En fazla 200 karakter girebilirsiniz." |

## 7. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Kataloğu okuma | `supplements` okunur | Etkin oturum |
| Ortak takviye ekleme, düzenleme | `supplements` (`gymId: "global"`) | `catalog.manage_global` |
| Salona özel takviye ekleme, düzenleme | `supplements` (`gymId`: salon) | `catalog.manage_gym` |
| Örnek kataloğu yükleme | `supplements` (toplu) | `catalog.manage_global` |
| Plan oluşturma | `supplement_plans` (yeni ve varsa eski), `notifications` | `supplement_plan.manage`, etkin öğrenci |
| Plan düzenleme, arşivleme | `supplement_plans` | `supplement_plan.manage`, etkin öğrenci |
| Üyenin planını görmesi | `supplement_plans`, `supplements` okunur | `supplement_plan.read_own` |

## 8. Yetkilendirme

- Koleksiyon kuralları: `06`, Bölüm 6.2.
- Antrenörün erişimi yetkiye ek olarak `isMyClient(memberId)` koşuluna bağlıdır.
- Salon yöneticisi takviye planlarını göremez.

## 9. Hata durumları

| Durum | Mesaj |
|---|---|
| Kalemsiz plan kaydedilmek istenir | "Plana en az bir takviye ekleyin." |
| Aynı takviye aynı zamanla ikinci kez eklenir | "Bu takviye aynı kullanım zamanıyla zaten planda var." |
| Katalogda etkin takviye yok | "Katalogda takviye yok. Önce katalogdan takviye ekleyin." |
| Öğrenci ilişkisi bu arada sonlanmış | "Bu üye artık öğrenciniz değil." |
| Plana 10'dan fazla kalem eklenmek istenir | "Bir plan en fazla 10 takviye içerebilir." |
| Arşivlenmiş plan değiştirilmek istenir | Düzenleme düğmeleri gösterilmez; istek yine de gelirse "Arşivlenmiş plan değiştirilemez." |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| APT | Erişim `trainer_clients` kaydına bağlıdır; S26 bu modülün sekmesini barındırır |
| WRK | Katalog ekranı (S09) iki modül arasında ortaktır |
| GYM | Modül anahtarı salon ayarından okunur |
| NTF | Plan atanınca bildirim |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-SUP-01 | Birim testi: `items` dizisinin modele ve modelden veriye dönüşümü | Kalemler eksiksiz ve aynı sırada |
| TC-SUP-02 | Birim testi: yinelenen kalem denetimi (BR-SUP-04) | Aynı takviye ve zaman reddedilir; farklı zaman kabul edilir |
| TC-SUP-03 | Antrenör salona özel takviye ekler | Kayıt yalnızca o salonda görünür |
| TC-SUP-04 | Antrenör öğrencisine üç kalemli plan hazırlar | Plan `active` oluşur; üye bildirim alır ve S20'de kalemleri zamana göre gruplanmış görür |
| TC-SUP-05 | Etkin planı olan üyeye ikinci plan hazırlanır | Eski plan `archived`, yenisi `active` olur |
| TC-SUP-06 | Kalemsiz plan kaydedilmek istenir | Hata mesajı; kayıt oluşmaz |
| TC-SUP-07 | Antrenör etkin planda bir kalemin dozunu değiştirir | Üyenin ekranı güncellenir |
| TC-SUP-08 | S20 ve S28 açılır | Hekim uyarısı her ikisinde de görünür |
| TC-SUP-09 | Uyarı metni olan bir takviye plana eklenir | Üye S20'de o kalemin altında uyarıyı görür |
| TC-SUP-10 | Rules testleri: RT-16, RT-19; üyenin plan yazması; salon yöneticisinin plan okuması | Tümü reddedilir |
