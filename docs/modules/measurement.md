# Modül: Vücut Ölçümü (MSR)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.9, `04` Bölüm 4.22, `05`, `06` |
| **Prompt dokümanı** | `prompts/11-measurement.md` |

## 1. Amaç ve kapsam

Üyenin vücut ölçümlerinin tarihli olarak kaydedilmesi ve gelişiminin grafikle izlenmesi. Ölçümü üye kendisi ya da antrenörü girebilir.

| Kapsam içi | Kapsam dışı |
|---|---|
| Kilo, yağ oranı, kas kütlesi ve çevre ölçümleri | Akıllı tartı ya da cihaz bağlantısı |
| Ölçüm geçmişi ve çizgi grafik | Fotoğrafla gelişim takibi |
| İlk ve son ölçüm karşılaştırması (Ö2) | Vücut kitle indeksi yorumu ya da sağlık tavsiyesi |
| | Hedef belirleme |

## 2. Gereksinimler

FR-MSR-01 – FR-MSR-07 (`02`, Bölüm 3.9).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `body_measurements` | Ölçüm kayıtları |
| `trainer_clients` | Antrenörün ölçümünü görebileceği üyeleri belirler |

Ölçüm salona değil üyeye aittir; kayıtta `gymId` yoktur. Üye salon değiştirse de ölçüm geçmişi onunla kalır.

## 4. Ekranlar

### S21 – Ölçümlerim

- **Özet kartı:** son ölçümün tarihi ve değerleri. Ö2: ilk ölçüme göre fark ("−3,2 kg").
- **Grafik:** seçilen metriğin zaman içindeki değişimi; metrik seçici (Kilo, Yağ oranı, Kas kütlesi, Göğüs, Bel, Kalça, Kol, Bacak). En az iki ölçüm yoksa grafik yerine "Grafik için en az iki ölçüm gerekir." gösterilir; seçilen metriğin değeri ikiden az ölçümde girilmişse de aynı metin gösterilir. Her ölçüm bir noktadır; noktalar eskiden yeniye eşit aralıklarla dizilir. Yatay eksende ilk ve son ölçümün, yer varsa aradakilerin tarihi kısa tarih biçimiyle yazar; noktaya dokununca tarihi ve değeri görünür. Dikey eksende ekran boyutundan bağımsız olarak yaklaşık dört yuvarlak değer yazar (aralık, ekseni dörde en yakın sayıda parçaya bölen 1, 2, 5 ya da onluk katıdır).
- **Geçmiş:** ölçümler yeniden eskiye; satırda tarih, kilo, girilen diğer değerler ve kaydı kimin girdiği ("Siz" ya da "Antrenörünüz"). Antrenörün ekranında (S26) üyenin girdiği kayıt "Üye", başka bir antrenörün girdiği kayıt "Antrenör" olarak gösterilir.
- "Ölçüm ekle" ve düzenleme alt sayfada açılır. Düzenleme ve silme yalnızca kullanıcının kendi girdiği kayıtlarda görünür (BR-MSR-03).
- Boş durum: "Henüz ölçüm yok" — "İlk ölçümünüzü ekleyerek gelişiminizi takip etmeye başlayın." — "Ölçüm ekle".

### S26 – Öğrenci detayı, Ölçümler sekmesi

- S21 ile aynı özet, grafik ve geçmiş; öğrencinin verisiyle.
- Boş durum: "Henüz ölçüm yok" — "Öğrencinizin ilk ölçümünü ekleyerek gelişimini takip etmeye başlayın." — "Ölçüm ekle".
- "Ölçüm ekle" antrenör adına kayıt oluşturur. Düzenleme ve silme yalnızca antrenörün kendi girdiği kayıtlarda görünür.

### Ölçüm formu (alt sayfa)

Alanlar: ölçüm tarihi (varsayılan bugün), kilo (zorunlu), yağ oranı, kas kütlesi, göğüs, bel, kalça, kol, bacak, not.

- Tarih seçicide bugünden sonraki günler seçilemez. Ölçüm tarihiyle birlikte kaydın girildiği saat de saklanır; böylece aynı güne ait ölçümler giriliş sırasıyla dizilir.
- Başarı mesajları: "Ölçüm kaydedildi.", "Ölçüm silindi.". Silmeden önce onay istenir: "Ölçümü sil" — "{tarih} tarihli ölçüm kalıcı olarak silinecek."

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-MSR-01 | Ölçüm tarihi bugün ya da geçmişte olabilir; gelecekte olamaz. |
| BR-MSR-02 | Kilo zorunludur; diğer değerler isteğe bağlıdır. Girilmeyen değer kayıtta bulunmaz ve grafikte o tarih için nokta çizilmez. |
| BR-MSR-03 | Ölçümü yalnızca kaydı giren kişi düzenleyebilir ve silebilir (`recordedBy`). Üye antrenörünün girdiği ölçümü, antrenör üyenin girdiği ölçümü değiştiremez. |
| BR-MSR-04 | Antrenör yalnızca etkin öğrencisinin ölçümlerini görebilir ve ona ölçüm ekleyebilir. İlişki sonlanınca erişimi biter; kayıtlar üyede kalır. |
| BR-MSR-05 | Salon yöneticisi ve platform yöneticisi üyelerin ölçümlerini uygulamada göremez (FR-MSR-07). |
| BR-MSR-06 | Grafik ölçüm tarihine göre eskiden yeniye çizilir; aynı güne ait birden fazla ölçüm varsa hepsi gösterilir. |
| BR-MSR-07 | Fark özeti (Ö2): seçilen metrik için ilk ve son ölçüm arasındaki fark; azalma ve artış işaretiyle gösterilir. Renkle iyi ya da kötü yorumu yapılmaz. |
| BR-MSR-08 | `recordedByRole`, kaydı giren kişi üyenin kendisiyse `member`, antrenörse `trainer` olarak yazılır. |

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Ölçüm tarihi | Zorunlu; gelecekte olamaz | "Ölçüm tarihi gelecekte olamaz." |
| Kilo | Zorunlu; 20–300 kg | "Değer 20 ile 300 arasında olmalıdır." |
| Yağ oranı | İsteğe bağlı; %2–70 | "Değer 2 ile 70 arasında olmalıdır." |
| Kas kütlesi | İsteğe bağlı; 5–150 kg | "Değer 5 ile 150 arasında olmalıdır." |
| Çevre ölçümleri | İsteğe bağlı; 10–250 cm | "Değer 10 ile 250 arasında olmalıdır." |
| Not | İsteğe bağlı; en fazla 200 karakter | "En fazla 200 karakter girebilirsiniz." |

Sayı alanları ondalık değer kabul eder; virgül ve nokta ondalık ayırıcı olarak kabul edilir.

## 7. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Üyenin kendi ölçümünü eklemesi | `body_measurements` | `measurement.manage_own` |
| Antrenörün öğrencisine ölçüm eklemesi | `body_measurements` | `measurement.manage_clients`, etkin öğrenci |
| Düzenleme, silme | `body_measurements` | İlgili yetki ve `recordedBy = uid()` |
| Geçmişi ve grafiği görme | `body_measurements` okunur | `measurement.manage_own` ya da `measurement.manage_clients` ve etkin öğrenci |

## 8. Yetkilendirme

- Koleksiyon kuralları: `06`, Bölüm 6.2.
- Ölçümler kişisel sağlık verisidir. Erişim yalnızca üyenin kendisine ve etkin antrenörüne açıktır.

## 9. Hata durumları

| Durum | Mesaj |
|---|---|
| Kilo girilmeden kaydedilmek istenir | "Bu alan zorunludur." |
| Başkasının girdiği ölçüm düzenlenmek istenir | Düzenleme düğmesi gösterilmez |
| Öğrenci ilişkisi bu arada sonlanmış | "Bu üye artık öğrenciniz değil." |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| APT | Antrenörün erişimi `trainer_clients` kaydına bağlıdır; S26 bu modülün sekmesini barındırır |
| USR | Profildeki boy bilgisi bu modülde yinelenmez |
| DSH | Üye ana sayfasında son kilo ölçümü gösterilebilir |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-MSR-01 | Birim testi: modelin isteğe bağlı alanları | Girilmeyen değerler kayıtta yer almaz; okunurken boş gelir |
| TC-MSR-02 | Birim testi: ondalık ayırıcı | "72,5" ve "72.5" aynı değere çevrilir |
| TC-MSR-03 | Birim testi: fark özeti (BR-MSR-07) | İlk ve son ölçüm farkı doğru işaretle hesaplanır |
| TC-MSR-04 | Üye yalnızca kiloyla ölçüm ekler | Kayıt oluşur; geçmişte "Siz" olarak görünür |
| TC-MSR-05 | Üye tüm alanlarla ikinci ölçümü ekler | Grafik çizilir; metrik değiştirilince grafik değişir |
| TC-MSR-06 | Form sınır dışı değerlerle ve gelecekteki tarihle gönderilir | Alan altında hata mesajları; kayıt oluşmaz |
| TC-MSR-07 | Antrenör öğrencisine ölçüm ekler | Üye kaydı "Antrenörünüz" olarak görür; düzenleme düğmesi görünmez |
| TC-MSR-08 | Üye kendi ölçümünü düzenler ve siler | Liste ve grafik güncellenir |
| TC-MSR-09 | Tek ölçümü olan üye grafiği açar | "Grafik için en az iki ölçüm gerekir." |
| TC-MSR-10 | Öğrenci ilişkisi sonlandırılır | Antrenör o üyenin ölçümlerine erişemez; üye kayıtlarını görmeye devam eder |
| TC-MSR-11 | Rules testleri: RT-16, RT-17; üyenin başka üye adına ölçüm eklemesi; başkasının girdiği ölçümün güncellenmesi | Tümü reddedilir |
