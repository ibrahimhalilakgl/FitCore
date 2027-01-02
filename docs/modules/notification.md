# Modül: Bildirim ve Duyuru (NTF)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.10, `04` Bölüm 4.23–4.24, `05`, `06` |
| **Prompt dokümanı** | `prompts/12-notification.md` |

## 1. Amaç ve kapsam

Kullanıcıyı kendisini ilgilendiren olaylardan uygulama içinde haberdar etmek (bildirim) ve salonun ya da platformun herkese duyurmak istediklerini yayınlamak (duyuru).

| Kapsam içi | Kapsam dışı |
|---|---|
| Olay bazlı, kişiye özel uygulama içi bildirim | Push bildirim (uygulama kapalıyken) |
| Okunmamış sayısı, okundu işaretleme, silme | E-posta ve SMS |
| Salon duyurusu ve sistem duyurusu | Zamanlanmış bildirim |
| Hedef kitle ve sabitleme | Duyuruya yorum ya da tepki |

Bildirim tek bir kullanıcıya gider ve bir olaydan doğar. Duyuru bir salonun ya da tüm sistemin kullanıcılarına görünür ve bir yönetici tarafından yazılır.

## 2. Gereksinimler

FR-NTF-01 – FR-NTF-07 (`02`, Bölüm 3.10).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `notifications` | Kişiye özel bildirimler |
| `announcements` | Salon duyuruları (`gymId`: salon) ve sistem duyuruları (`gymId: "global"`) |

Bildirim oluşturma, diğer modüllerin kullandığı ortak bir yardımcı üzerinden yapılır: `NotificationRepository.addToBatch(batch, ...)`. Böylece bildirim her zaman onu doğuran işlemle aynı toplu yazmada oluşur.

## 4. Ekranlar

### S06 – Bildirimler

- Kullanıcının bildirimleri yeniden eskiye listelenir; sayfa başına 20 kayıt. Devamı "Daha fazla göster" ile gelir.
- Satır: türe özgü simge, başlık, metin, göreli zaman; okunmamış bildirim kalın yazıyla ve nokta işaretiyle gösterilir.
- Satıra dokununca bildirim okundu olur ve (Ö2) ilgili ekran açılır (Bölüm 5, "Açılan ekran" sütunu).
- Üst çubukta "Tümünü okundu yap"; okunmamış bildirim yokken etkin değildir.
- Satır yana kaydırılarak silinir.
- Boş durum: "Bildiriminiz yok".

### S08 – Duyurular

- Kullanıcının salonunun duyuruları ve sistem duyuruları birlikte listelenir; sabitlenenler üstte, sonra yeniden eskiye.
- Satır: başlık, metnin ilk iki satırı, yayın tarihi, yayınlayan; sabitlenmişse iğne simgesi; sistem duyurusunda "Sistem" etiketi.
- Satıra dokununca duyurunun tamamı açılır. Duyuruyu yönetebilen kullanıcı açılan duyuruda hedef kitleyi de görür.
- Hedef kitle süzmesi: üye yalnızca `all` ve `members`, antrenör yalnızca `all` ve `trainers` duyurularını görür; duyuruyu yazabilen yöneticiler hepsini görür.
- `announcement.manage_gym` ya da `announcement.manage_global` yetkisi olan kullanıcıda "Duyuru ekle" düğmesi ve kendi kapsamındaki satırlarda düzenleme ve silme işlemleri bulunur. Form alt sayfada açılır: başlık, metin, hedef kitle, sabitle anahtarı.
- Boş durum: "Henüz duyuru yok".
- Başarı mesajları: "Duyuru yayınlandı.", "Duyuru güncellendi.", "Duyuru silindi.". Silmeden önce onay istenir: "Duyuruyu sil" — "{başlık} duyurusu kalıcı olarak silinecek."
- Sabitleme sınırı (BR-NTF-10) formda sabitle anahtarı açıldığında ve kaydederken denetlenir.

Okunmamış bildirim sayısı her ana sayfanın üst çubuğundaki zil simgesinde rozet olarak gösterilir (`05`, Bölüm 3).

## 5. Bildirim olayları

| Tür | Olay | Alıcı | Oluşturan | Başlık ve metin | Açılan ekran |
|---|---|---|---|---|---|
| `gym_application_result` | Başvuru onaylandı | Başvuran | Platform yöneticisi | "Salon başvurunuz onaylandı" — "{salon} artık YeniFit'te. Salon ayarlarınızı tamamlayın." | S29 |
| `gym_application_result` | Başvuru reddedildi | Başvuran | Platform yöneticisi | "Salon başvurunuz reddedildi" — "Neden: {neden}" | S13 |
| `membership_granted` | Üyelik verildi ya da yenilendi | Üye | Salon yöneticisi | "Üyeliğiniz başladı" — "{paket} üyeliğiniz {bitiş} tarihine kadar geçerli." | S14 |
| `membership_frozen` | Üyelik donduruldu | Üye | Salon yöneticisi | "Üyeliğiniz donduruldu" — "Üyeliğiniz yeniden başlatılana kadar salona giriş yapamazsınız." | S14 |
| `membership_granted` | Üyelik yeniden başlatıldı | Üye | Salon yöneticisi | "Üyeliğiniz yeniden başladı" — "Yeni bitiş tarihiniz: {bitiş}." | S14 |
| `membership_cancelled` | Üyelik iptal edildi | Üye | Salon yöneticisi | "Üyeliğiniz iptal edildi" — "Neden: {neden}" | S14 |
| `membership_expiring` | Hatırlatma gönderildi | Üye | Salon yöneticisi | "Üyeliğiniz bitmek üzere" — "Üyeliğinizin bitmesine {n} gün kaldı." | S14 |
| `trainer_assigned` | Kullanıcı antrenör yapıldı | Kullanıcı | Salon yöneticisi | "Antrenör olarak atandınız" — "Profilinizi ve müsaitlik saatlerinizi tanımlayın." | S05 |
| `appointment_requested` | Randevu talebi | Antrenör | Üye | "Yeni randevu talebi" — "{üye}, {gün} {saat} için randevu istedi." | S24 |
| `appointment_approved` | Talep onaylandı | Üye | Antrenör | "Randevunuz onaylandı" — "{antrenör} ile {gün} {saat} randevunuz onaylandı." | S18 |
| `appointment_rejected` | Talep reddedildi | Üye | Antrenör | "Randevu talebiniz reddedildi" — "{antrenör}, {gün} {saat} talebinizi reddetti." | S18 |
| `appointment_cancelled` | Randevu iptal edildi | Karşı taraf | İptal eden | "Randevu iptal edildi" — "{gün} {saat} randevusu iptal edildi." ve varsa neden | S18 ya da S24 |
| `program_assigned` | Program yayınlandı | Üye | Antrenör | "Yeni antrenman programınız hazır" — "{antrenör} sizin için \"{başlık}\" programını hazırladı." | S19 |
| `supplement_plan_assigned` | Takviye planı hazırlandı | Üye | Antrenör | "Yeni takviye planınız hazır" — "{antrenör} sizin için bir takviye planı hazırladı." | S20 |
| `review_received` | Değerlendirme yapıldı (Ö2) | Antrenör | Üye | "Yeni değerlendirme" — "{üye} sizi {puan} yıldızla değerlendirdi." | S05 |

## 6. İş kuralları

| No | Kural |
|---|---|
| BR-NTF-01 | Bildirim, onu doğuran işlemle aynı toplu yazmada oluşturulur. İşlem başarısız olursa bildirim de oluşmaz. |
| BR-NTF-02 | Bildirimin başlığı ve metni oluşturulurken yazılır ve sonradan değişmez. Metin şablonları tek yerde tutulur (`core/constants/notification_texts.dart`). |
| BR-NTF-03 | Kullanıcı kendi yaptığı işlem için bildirim almaz; bildirim her zaman karşı tarafa gider. |
| BR-NTF-04 | Alıcı bildirimde yalnızca `isRead` alanını değiştirebilir ve bildirimi silebilir. |
| BR-NTF-05 | "Tümünü okundu yap" okunmamış bildirimleri tek toplu yazmada günceller. (Firestore bir toplu yazmada en fazla 500 işlem kabul eder; okunmamış sayısı 450'yi aşarsa 450'lik toplu yazmalara bölünür.) |
| BR-NTF-06 | Okunmamış sayısı canlı dinlenir; yeni bildirim geldiğinde rozet yenileme gerektirmeden değişir. |
| BR-NTF-07 | Bildirim gönderen ve alıcı aynı salonda olmalıdır; yalnızca platform yöneticisi her kullanıcıya bildirim gönderebilir. Bu kural Security Rules'ta uygulanır. |
| BR-NTF-08 | Salon duyurusunu yalnızca o salonun yöneticisi, sistem duyurusunu (Ö2) yalnızca platform yöneticisi yayınlar, düzenler ve siler. |
| BR-NTF-09 | Hedef kitle süzmesi bir görünüm kuralıdır; istemcide uygulanır. Duyurular gizli bilgi içermez. |
| BR-NTF-10 | Bir salonda aynı anda en fazla 3 duyuru sabitlenebilir. |
| BR-NTF-11 | Duyuru yayınlamak kullanıcılara ayrıca bildirim oluşturmaz; en yeni duyuru ana sayfada gösterilir. |

## 7. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Duyuru başlığı | Zorunlu; 3–80 karakter | "Başlık 3 ile 80 karakter arasında olmalıdır." |
| Duyuru metni | Zorunlu; 10–1000 karakter | "Metin 10 ile 1000 karakter arasında olmalıdır." |
| Hedef kitle | Zorunlu; listeden seçilir | "Bu alan zorunludur." |

## 8. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Bildirim oluşturma | `notifications` (asıl işlemin toplu yazmasında) | Etkin oturum; alıcı aynı salonda |
| Bildirimleri listeleme, okunmamış sayısı | `notifications` canlı dinlenir | Alıcı |
| Okundu yapma, tümünü okundu yapma | `notifications` (`isRead`) | Alıcı |
| Bildirim silme | `notifications` silinir | Alıcı |
| Duyuruları okuma | `announcements` okunur | Etkin oturum; aynı salon ya da sistem duyurusu |
| Salon duyurusu ekleme, düzenleme, silme | `announcements` | `announcement.manage_gym` |
| Sistem duyurusu ekleme, düzenleme, silme | `announcements` (`gymId: "global"`) | `announcement.manage_global` |

## 9. Yetkilendirme

- Koleksiyon kuralları: `06`, Bölüm 6.2.
- Kullanıcı başkasının bildirimini okuyamaz; bildirimin başlığını, metnini ve alıcısını değiştiremez.
- Salon yöneticisi başka salonun duyurusunu ve sistem duyurusunu değiştiremez.

## 10. Hata durumları

| Durum | Mesaj |
|---|---|
| Dördüncü duyuru sabitlenmek istenir | "En fazla 3 duyuru sabitleyebilirsiniz." |
| Bildirimin ilgili kaydı artık yok | "Bu kayıt artık mevcut değil." |
| Liste yüklenemedi | `ErrorState` ve "Yeniden dene" |

## 11. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| GYM, MBR, USR, APT, WRK, SUP | Bölüm 5'teki olaylarda bu modülün yardımcısıyla bildirim oluşturur |
| DSH | Okunmamış sayısı ve en yeni duyuru ana sayfalarda gösterilir |

## 12. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-NTF-01 | Birim testi: her bildirim türü için başlık ve metin şablonu | Değişkenler doğru yerleşir |
| TC-NTF-02 | Birim testi: hedef kitle süzmesi | Üye `trainers` duyurusunu, antrenör `members` duyurusunu görmez |
| TC-NTF-03 | Üyeye üyelik verilir | Üyenin zil rozetinde sayı bir artar; S06'da bildirim okunmamış görünür |
| TC-NTF-04 | Üye bildirime dokunur | Bildirim okundu olur; rozet azalır |
| TC-NTF-05 | "Tümünü okundu yap" kullanılır | Tüm bildirimler okundu olur; rozet kaybolur |
| TC-NTF-06 | Bildirim yana kaydırılarak silinir | Listeden kalkar |
| TC-NTF-07 | Salon yöneticisi yalnızca üyelere yönelik sabitlenmiş duyuru yayınlar | Üyeler en üstte görür; antrenörler görmez |
| TC-NTF-08 | Duyuru düzenlenir ve silinir | Liste güncellenir |
| TC-NTF-09 | Başka salonun üyesi duyuruları açar | O salonun duyurusunu görmez |
| TC-NTF-10 | Dördüncü duyuru sabitlenmek istenir | Uyarı mesajı |
| TC-NTF-11 | Bölüm 5'teki Ö1 olaylarının her biri tetiklenir | Doğru alıcıda, doğru başlık ve metinle bildirim oluşur |
| TC-NTF-12 | Rules testleri: RT-20; başka salondaki kullanıcıya bildirim oluşturma; üyenin duyuru yazması; salon yöneticisinin sistem duyurusu yazması | Tümü reddedilir |
