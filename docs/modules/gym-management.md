# Modül: Salon Yönetimi (GYM)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `01` Bölüm 4, `02` Bölüm 3.3, `04` Bölüm 4.4–4.5, `05`, `06` Bölüm 7.1 |
| **Prompt dokümanı** | `prompts/05-gym-management.md` |

## 1. Amaç ve kapsam

Bir salonun sisteme girmesi (başvuru ve onay), salon yöneticisinin salonunu özelleştirmesi ve kullanıcıların bir salona katılması. Çok salonlu yapının temeli bu modüldür.

| Kapsam içi | Kapsam dışı |
|---|---|
| Salon başvurusu, onay, ret | Salon logosu ya da fotoğraf yükleme |
| Salonu askıya alma ve yeniden açma | Salon silme |
| Salon profili, tema rengi, çalışma saatleri | Birden fazla şube |
| Salon kuralları ve modül açıp kapatma | Salon yöneticiliğinin devri |
| Salon arama, salona katılma ve ayrılma | Harita ve konum |

## 2. Gereksinimler

FR-GYM-01 – FR-GYM-14 (`02`, Bölüm 3.3).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `gym_applications` | Başvuru oluşturulur, sonuçlandırılır |
| `gyms` | Onayda oluşturulur; salon yöneticisi düzenler; herkes okur |
| `users` | Onayda başvuranın rolü ve salonu; katılma ve ayrılmada `gymId` güncellenir |
| `membership_packages` | Salon detayında paketler okunur |
| `notifications`, `audit_logs` | Başvuru sonucu bildirimi ve işlem kayıtları |

Şehir alanı serbest metin değildir; `core/constants/app_constants.dart` içindeki 81 il listesinden seçilir.

## 4. Ekranlar

### S11 – Salon listesi

- Durumu `active` olan salonlar ada göre listelenir.
- Arama: salon adına göre. Süzgeç: şehir.
- Satır: baş harf avatarı (salonun tema renginde), ad, şehir, bugünkü çalışma saatleri.
- Boş durum: "Henüz kayıtlı salon yok".

### S12 – Salon detayı

- Salonun adı, açıklaması, adresi, telefonu, haftalık çalışma saatleri ve etkin paketleri (ad, süre, fiyat). Etkin paket yoksa "Bu salonun tanımlı paketi yok." yazar.
- Kullanıcının salonu yoksa "Bu salona katıl" düğmesi; onay penceresinden sonra katılır (BR-GYM-11).
- Kullanıcı zaten bu salona bağlıysa düğme yerine "Salonunuz" etiketi gösterilir.
- Kullanıcı başka bir salona bağlıysa düğme gösterilmez; "Başka bir salona bağlısınız." notu gösterilir.

### S13 – Salon başvurusu

Ekran, kullanıcının başvuru durumuna göre değişir:

| Durum | Gösterilen |
|---|---|
| Başvuru yok | Form: salon adı, şehir, adres, telefon, açıklama — "Başvur" |
| Bekliyor | Başvuru özeti, "Bekliyor" etiketi, "Başvuruyu geri çek" |
| Reddedildi | Ret nedeni ve önceki bilgilerle dolu form — "Yeniden başvur" |

Onaylanan kullanıcı salon yöneticisi olduğu için bu ekranı artık görmez.

### S30 – Salon ayarları

Tek form, beş bölüm:

1. **Profil:** ad, açıklama, şehir, adres, telefon.
2. **Görünüm:** sekiz hazır renk (`05`, Bölüm 2.1); seçilen renk anında önizlenir.
3. **Çalışma saatleri:** haftanın her günü için açılış, kapanış ve "kapalı" anahtarı.
4. **Kurallar:** kapasite, dondurma hakkı (gün), randevu iptal süresi (saat), ders süresi (dakika).
5. **Modüller (Ö2):** PT randevu ve takviye anahtarları.

"Kaydet" tüm bölümleri birlikte kaydeder.

### S39 – Salon başvuruları

- Süzgeç: Bekleyen (varsayılan), Onaylanan, Reddedilen.
- Satır: salon adı, şehir, başvuranın adı, başvuru tarihi, durum etiketi.
- Satıra dokununca ayrıntı açılır: tüm başvuru bilgileri ve başvuranın e-postası.
- Bekleyen başvuruda işlemler: "Onayla" (onay penceresi), "Reddet" (neden zorunlu).
- Boş durum (Bekleyen): "Bekleyen başvuru yok".

### S40 – Salonlar

- Tüm salonlar (etkin ve askıda) ada göre listelenir. Arama: ada göre.
- Satır: ad, şehir, durum etiketi.
- Ayrıntı: salon bilgileri, yöneticisinin adı ve e-postası, kayıt tarihi; "Askıya al" / "Yeniden aç" (onay penceresi).

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-GYM-01 | Salon başvurusunu yalnızca bir salona bağlı olmayan kullanıcı yapabilir. |
| BR-GYM-02 | Bir kullanıcının tek başvuru kaydı olur (kayıt kimliği kullanıcının `uid`'sidir). |
| BR-GYM-03 | Bekleyen başvuru sahibi tarafından geri çekilebilir (kayıt silinir). Reddedilen başvuru aynı kayıt üzerinden yeniden gönderilir; durum `pending` olur, ret nedeni temizlenir. |
| BR-GYM-04 | Bekleyen başvurusu olan kullanıcı bir salona katılamaz. |
| BR-GYM-05 | Onay tek toplu yazmadır (`06`, Bölüm 7.1). Salon, `04`, Bölüm 4.4'teki varsayılan ayarlarla, varsayılan tema rengiyle ve her gün 07:00–23:00 çalışma saatleriyle oluşturulur; `currentOccupancy` sıfırdır. |
| BR-GYM-06 | Ret nedeni zorunludur. Ret, başvuru kaydının güncellenmesi, başvurana bildirim ve `gym.rejected` işlem kaydından oluşan tek toplu yazmadır. |
| BR-GYM-07 | Askıya alınan salon S11'de görünmez; o salonda yeni üyelik, giriş kaydı ve randevu oluşturulamaz (Security Rules). Salonun kullanıcıları ana sayfalarında "Salonunuz geçici olarak askıya alınmıştır." bandını görür. Mevcut veriler silinmez. |
| BR-GYM-08 | Tema rengi yalnızca sekiz hazır renkten biri olabilir. |
| BR-GYM-09 | Kapalı olmayan her gün için kapanış saati açılış saatinden sonra olmalıdır. |
| BR-GYM-10 | Kural değişikliği geriye dönük uygulanmaz: mevcut randevuların süresi değişmez. Randevu iptal süresi ve dondurma hakkı her zaman güncel değere göre değerlendirilir. |
| BR-GYM-11 | Salona katılma: kullanıcının `gymId` alanı boş ve salon `active` olmalıdır. Katılan kullanıcı salon yöneticisinin "üyelik bekleyenler" listesinde görünür. |
| BR-GYM-12 | Salondan ayrılma (Ö2): etkin ya da dondurulmuş üyeliği veya bekleyen ya da onaylı, gelecekteki randevusu olan üye ayrılamaz. Ayrılırken üyenin etkin antrenör ilişkileri aynı toplu yazmada sonlandırılır. |
| BR-GYM-13 | Modül kapatıldığında (Ö2) ilgili menü öğeleri ve ana sayfa kartları salonun kullanıcılarından gizlenir; mevcut veriler silinmez, modül yeniden açıldığında geri gelir. |
| BR-GYM-14 | Salon adı değiştiğinde `nameLower` da güncellenir. |

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Salon adı | Zorunlu; 3–60 karakter | "Salon adı 3 ile 60 karakter arasında olmalıdır." |
| Şehir | Zorunlu; listeden seçilir | "Bu alan zorunludur." |
| Adres | Zorunlu; 10–200 karakter | "Adres en az 10 karakter olmalıdır." |
| Telefon | Zorunlu; 10 hane | "Telefon numarasını başında 0 olmadan 10 hane olarak girin." |
| Açıklama | İsteğe bağlı; en fazla 500 karakter | "En fazla 500 karakter girebilirsiniz." |
| Ret nedeni | Zorunlu; 10–300 karakter | "Ret nedeni en az 10 karakter olmalıdır." |
| Kapasite | 1–5000 | "Değer 1 ile 5000 arasında olmalıdır." |
| Dondurma hakkı | 0–180 gün | "Değer 0 ile 180 arasında olmalıdır." |
| Randevu iptal süresi | 0–72 saat | "Değer 0 ile 72 arasında olmalıdır." |
| Ders süresi | 30, 45, 60 ya da 90 dakika; listeden seçilir | — |
| Çalışma saatleri | Kapanış açılıştan sonra | "Kapanış saati açılış saatinden sonra olmalıdır." |

## 7. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Başvuru oluşturma, yeniden gönderme | `gym_applications/{uid}` | `gym.apply` |
| Başvuruyu geri çekme | `gym_applications/{uid}` silinir | Başvuran |
| Başvuruyu onaylama | `gyms`, `gym_applications`, `users`, `notifications`, `audit_logs` | `gym.review` ve `user.manage_all` |
| Başvuruyu reddetme | `gym_applications`, `notifications`, `audit_logs` | `gym.review` |
| Askıya alma, yeniden açma | `gyms`, `audit_logs` | `gym.review` |
| Salon ayarlarını kaydetme | `gyms` | `gym.manage_own` |
| Salon listesi ve detayı | `gyms`, `membership_packages` okunur | Etkin oturum |
| Salona katılma | `users` (`gymId`) | `gym.join` |
| Salondan ayrılma | `users`, `trainer_clients` | `gym.join` |

## 8. Yetkilendirme

- `gyms` ve `gym_applications` kuralları: `06`, Bölüm 6.2.
- Salon yöneticisi `ownerId`, `status` ve `applicationId` alanlarını değiştiremez.
- Kullanıcının kendi `gymId` alanını değiştirme koşulları: `06`, Bölüm 6.3.

## 9. Hata durumları

| Durum | Mesaj |
|---|---|
| Bir salona bağlı kullanıcı başvuru yapmak ister | "Salon başvurusu yapabilmek için bir salona bağlı olmamalısınız." |
| Bekleyen başvurusu olan kullanıcı salona katılmak ister | "Bekleyen salon başvurunuz varken bir salona katılamazsınız." |
| Katılmak istenen salon bu arada askıya alınmış | "Bu salon şu anda yeni üye kabul etmiyor." |
| Üyeliği ya da randevusu olan üye ayrılmak ister | "Etkin üyeliğiniz ya da yaklaşan randevunuz varken salondan ayrılamazsınız." |
| Onay sırasında başvuru başka bir yönetici tarafından sonuçlandırılmış | "Bu başvuru zaten sonuçlandırılmış." |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| AUTH | `currentGymProvider` salon kaydını canlı sunar; tema rengi değişince uygulama yeniden renklenir |
| USR | Onay, başvuranı `gym_owner` yapar |
| MBR | Salon detayında paketler gösterilir; dondurma hakkı kuralını üyelik modülü kullanır |
| VIS | Kapasite ve `currentOccupancy` giriş-çıkış modülünde kullanılır |
| APT | Ders süresi ve iptal süresi randevu modülünde kullanılır |
| DSH | Üyelik bekleyenler listesi salon ana sayfasında gösterilir |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-GYM-01 | Salonsuz kullanıcı geçerli bilgilerle başvuru yapar | Başvuru `pending` olur; S13 durum kartını gösterir |
| TC-GYM-02 | Başvuru formu eksik ve geçersiz alanlarla gönderilir | Alan altında hata mesajları; kayıt oluşmaz |
| TC-GYM-03 | Bekleyen başvuru geri çekilir | Kayıt silinir; form yeniden görünür |
| TC-GYM-04 | Platform yöneticisi başvuruyu onaylar | Salon oluşur; başvuran `gym_owner` olur ve salon ana sayfasını görür; bildirim ve işlem kaydı oluşur |
| TC-GYM-05 | Platform yöneticisi başvuruyu nedensiz reddetmeye çalışır, sonra nedenle reddeder | İlkinde hata; ikincisinde başvuru `rejected` olur, başvuran nedeni görür |
| TC-GYM-06 | Reddedilen kullanıcı yeniden başvurur | Aynı kayıt `pending` olur; ret nedeni temizlenir |
| TC-GYM-07 | Salon yöneticisi tema rengini değiştirir | Kendi ekranı ve salonun üyelerinin ekranı yeni renge döner |
| TC-GYM-08 | Salon yöneticisi kuralları sınır dışı değerlerle kaydetmeye çalışır | Hata mesajı; kayıt değişmez |
| TC-GYM-09 | Üye salon arar, şehre göre süzer, bir salona katılır | `gymId` atanır; ana sayfa salonun renginde açılır; salon yöneticisi onu üyelik bekleyenlerde görür |
| TC-GYM-10 | Bir salona bağlı üye başka bir salonun detayını açar | "Bu salona katıl" düğmesi görünmez |
| TC-GYM-11 | Platform yöneticisi salonu askıya alır | Salon S11'de görünmez; salonun kullanıcıları uyarı bandını görür |
| TC-GYM-12 | Askıdaki salonda üyelik verilmeye çalışılır (Rules testi) | İstek reddedilir |
| TC-GYM-13 | Salon yöneticisi kendi salonunun `status` ya da `ownerId` alanını değiştirmeye çalışır (Rules testi) | İstek reddedilir |
| TC-GYM-14 | Salon yöneticisi başka bir salonun kaydını güncellemeye çalışır (Rules testi) | İstek reddedilir |
| TC-GYM-15 | Üye başka bir kullanıcı adına başvuru oluşturmaya çalışır (Rules testi) | İstek reddedilir |
