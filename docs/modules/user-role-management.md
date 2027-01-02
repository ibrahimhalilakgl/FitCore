# Modül: Kullanıcı ve Rol Yönetimi (USR)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.2, `04` Bölüm 4.1–4.3, `05`, `06` |
| **Prompt dokümanı** | `prompts/04-user-role-management.md` |

## 1. Amaç ve kapsam

Kullanıcının kendi profilini yönetmesi; platform yöneticisinin kullanıcıları, rolleri ve rollerin yetkilerini yönetmesi; salon yöneticisinin antrenör ataması; kritik işlemlerin kayıt altına alınması.

| Kapsam içi | Kapsam dışı |
|---|---|
| Profil görüntüleme ve düzenleme | Profil fotoğrafı |
| Kullanıcı listeleme, arama, süzme | Kullanıcı silme |
| Rol değiştirme, hesap pasifleştirme | Yeni rol tanımlama (dört rol sabittir) |
| Rol yetkilerini açıp kapatma | Salon yöneticiliğinin devri |
| Antrenör atama ve çıkarma | |
| İşlem kayıtları | |

## 2. Gereksinimler

FR-USR-01 – FR-USR-09 (`02`, Bölüm 3.2).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `users` | Profil alanları, rol, etkinlik durumu okunur ve güncellenir |
| `roles` | Yetki listeleri okunur ve güncellenir |
| `audit_logs` | Kritik işlemlerde kayıt eklenir; S43'te listelenir |
| `trainer_profiles` | Antrenör atamada oluşturulur, çıkarmada pasifleştirilir |

## 4. Ekranlar

### S05 – Profil

- Üst bölüm: baş harf avatarı, ad soyad, e-posta, rol adı, bağlı olduğu salon.
- Düzenlenebilir alanlar: ad soyad, telefon, doğum tarihi, cinsiyet, boy. E-posta değiştirilemez.
- "Kaydet" düğmesi yalnızca bir alan değiştiğinde etkinleşir.
- Antrenörde ek bölüm: antrenör profili (`modules/trainer-appointment.md`, FR-APT-01).
- Üyede ek işlem: "Salondan ayrıl" (Ö2; `modules/gym-management.md`, FR-GYM-13).

### S36 – Antrenör yönetimi

- Salonun antrenörleri listelenir: ad, uzmanlık alanları, etkin öğrenci sayısı, yeni öğrenci kabul durumu.
- "Antrenör ekle": salonun üyeleri arasında ada göre arama; seçilen üye onay penceresinden sonra antrenör yapılır (BR-USR-04).
- Antrenöre dokununca ayrıntı açılır: profil özeti; öğrencileri ve randevuları (`modules/trainer-appointment.md`); "Antrenörlükten çıkar" işlemi (BR-USR-05).
- Boş durum: "Henüz antrenör yok" — "Salonunuzun üyelerinden birini antrenör yapabilirsiniz." — "Antrenör ekle".

### S41 – Kullanıcı yönetimi

- Tüm kullanıcılar ada göre sıralı listelenir; sayfa başına 20 kayıt.
- Arama: ada göre. Süzgeç: rol (Tümü, Platform Yöneticisi, Salon Yöneticisi, Antrenör, Üye).
- Satır: avatar, ad, e-posta, rol etiketi, pasifse "Pasif" etiketi.
- Satıra dokununca ayrıntı alt sayfası açılır: profil bilgileri, salonu, kayıt tarihi ve işlemler:
  - "Rolü değiştir": yalnızca BR-USR-02'deki geçişler sunulur.
  - "Hesabı pasifleştir" / "Hesabı etkinleştir".
- Platform yöneticisinin kendi satırında işlem düğmeleri gösterilmez (BR-USR-01).

### S42 – Roller ve yetkiler

- Dört rol kart olarak listelenir: ad, açıklama, yetki sayısı, o roldeki kullanıcı sayısı.
- Role dokununca yetki listesi açılır. Yetkiler `06`, Bölüm 4.1'deki gruplara göre başlıklar altında, her biri açıklaması ve bir anahtarla gösterilir.
- Platform Yöneticisi rolü salt okunurdur; anahtarlar kilitlidir (BR-USR-07).
- Platform yetkileri diğer rollerin listesinde hiç gösterilmez.
- "Kaydet" öncesi onay: "Bu değişiklik {rol} rolündeki tüm kullanıcıları anında etkiler."
- "Varsayılana dön": rolün yetkilerini `06`, Bölüm 4.2'deki listeye döndürür.

### S43 – İşlem kayıtları (Ö2)

- Kayıtlar yeniden eskiye listelenir; sayfa başına 20 kayıt.
- Süzgeç: işlem türü.
- Satır: özet metni, işlemi yapan, zaman.

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-USR-01 | Hiçbir kullanıcı kendi rolünü ya da etkinlik durumunu değiştiremez. Bu yüzden sistemde her zaman en az bir etkin platform yöneticisi kalır. |
| BR-USR-02 | Platform yöneticisinin S41'de yapabileceği rol geçişleri: `member` → `super_admin`, `super_admin` → `member`, `trainer` → `member`. `gym_owner` rolündeki kullanıcının rolü bu ekrandan değiştirilemez. |
| BR-USR-03 | `member` → `trainer` geçişini yalnızca salon yöneticisi, kendi salonundaki kullanıcı için yapar. |
| BR-USR-04 | Antrenör atama tek toplu yazmadır: `users.role = trainer`; `trainer_profiles/{uid}` oluşturulur ya da yeniden etkinleştirilir; kullanıcıya `trainer_assigned` bildirimi; `trainer.assigned` işlem kaydı. Kullanıcının profili kimliğiyle değil sorguyla aranır (`gymId` ve `userId`): profil yokken kimlikle okuma Security Rules tarafından reddedilir. |
| BR-USR-05 | Antrenörlükten çıkarma: antrenörün bekleyen ya da onaylı, gelecekteki randevusu varsa işlem yapılmaz ve "Önce antrenörün yaklaşan randevuları iptal edilmelidir." mesajı gösterilir. Yoksa tek toplu yazmada `users.role = member`, `trainer_profiles.isActive = false`, etkin öğrenci ilişkileri `ended` yapılır ve `trainer.removed` işlem kaydı yazılır. |
| BR-USR-06 | Salon yöneticisi olan bir hesap pasifleştirilirken uyarı gösterilir: "Bu kullanıcı bir salonun yöneticisidir. Salon yönetilemez duruma gelir; salonu askıya almayı da değerlendirin." |
| BR-USR-07 | `super_admin` rolünün yetkileri düzenlenemez. Altı platform yetkisi başka bir role verilemez. İkisi de Security Rules'ta uygulanır. |
| BR-USR-08 | Ad soyad değiştiğinde `fullNameLower` da güncellenir; kullanıcı antrenörse aynı toplu yazmada `trainer_profiles.fullName` ve `fullNameLower` da güncellenir. |
| BR-USR-09 | Şu işlemler işlem kaydına yazılır: rol değişikliği, hesap pasifleştirme ve etkinleştirme, yetki değişikliği, salon onayı/reddi/askıya alma/yeniden açma, antrenör atama ve çıkarma, üyelik verme/dondurma/yeniden başlatma/iptal, ödeme iptali. Kayıt, asıl işlemle aynı toplu yazmada oluşturulur. |
| BR-USR-10 | Yetki değişikliği kaydedildiğinde özet metni eklenen ve kaldırılan yetkileri içerir: "Antrenör rolü: +catalog.manage_gym, −supplement_plan.manage". |

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Ad soyad | Zorunlu; 3–60 karakter | "Ad soyad en az 3 karakter olmalıdır." |
| Telefon | İsteğe bağlı; girilirse 10 hane | "Telefon numarasını başında 0 olmadan 10 hane olarak girin." |
| Doğum tarihi | İsteğe bağlı; bugünden önce; yaş 13–100 | "Geçerli bir doğum tarihi seçin." |
| Boy | İsteğe bağlı; 100–250 cm | "Değer 100 ile 250 arasında olmalıdır." |

## 7. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Profil güncelleme | `users` (ve antrenörse `trainer_profiles`) | Kendi kaydı |
| Kullanıcı listeleme | `users` okunur | `user.manage_all` |
| Rol değiştirme (S41) | `users`, `audit_logs`; `trainer` → `member` ise BR-USR-05'teki kayıtlar | `user.manage_all` |
| Pasifleştirme, etkinleştirme | `users`, `audit_logs` | `user.manage_all` |
| Antrenör atama | `users`, `trainer_profiles`, `notifications`, `audit_logs` | `trainer.assign` |
| Antrenörlükten çıkarma | `users`, `trainer_profiles`, `trainer_clients`, `audit_logs` | `trainer.assign` ve `client.manage_gym` |
| Yetki düzenleme | `roles`, `audit_logs` | `role.manage` |
| Varsayılan rolleri yükleme | `roles` (dört kayıt) | Platform yöneticisi |
| İşlem kayıtlarını listeleme | `audit_logs` okunur | `audit.read` |

## 8. Yetkilendirme

- `users` güncellemesinin dört izinli durumu: `06`, Bölüm 6.3.
- `roles` ve `audit_logs` kuralları: `06`, Bölüm 6.2.
- S41, S42, S43 ve S36 ekranlarının gerektirdiği yetkiler: `05`, Bölüm 8.

## 9. Hata durumları

| Durum | Mesaj |
|---|---|
| Yaklaşan randevusu olan antrenör çıkarılmak istenir | "Önce antrenörün yaklaşan randevuları iptal edilmelidir." |
| Security Rules isteği reddeder | "Bu işlem için yetkiniz yok." |
| Yetki kaydı sırasında başka bir yönetici aynı rolü değiştirmiş | Son kaydeden geçerli olur; ekran canlı veriyi gösterdiği için değişiklik görünür |
| Arama sonucu boş | "Aramanızla eşleşen kayıt bulunamadı." |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| AUTH | `users` kaydı kayıtta oluşturulur; rol ve yetki değişikliği oturuma canlı yansır |
| GYM | Salon başvurusunun onayı kullanıcıyı `gym_owner` yapar (`06`, Bölüm 7.1) |
| APT | Antrenör atama `trainer_profiles` kaydını oluşturur; çıkarma öğrenci ilişkilerini sonlandırır |
| MBR | S33'teki "Antrenör yap" işlemi bu modülün BR-USR-04 kuralını kullanır |
| Tümü | Kritik işlemler bu modülün işlem kaydı yardımcı işlevini kullanır |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-USR-01 | Kullanıcı adını ve telefonunu değiştirip kaydeder | Kayıt güncellenir; ad uygulamanın her yerinde yeni hâliyle görünür |
| TC-USR-02 | Profil formu geçersiz telefon ve boy değeriyle gönderilir | Alan altında hata mesajı; kayıt değişmez |
| TC-USR-03 | Platform yöneticisi bir üyeyi platform yöneticisi yapar | Rol değişir; kullanıcı yeniden giriş yapmadan yönetici ana sayfasını görür; işlem kaydı oluşur |
| TC-USR-04 | Platform yöneticisi kendi satırını açar | Rol ve pasifleştirme işlemleri görünmez |
| TC-USR-05 | Platform yöneticisi bir hesabı pasifleştirir, sonra etkinleştirir | Kullanıcı önce uygulamadan atılır, sonra yeniden girebilir |
| TC-USR-06 | Salon yöneticisi bir üyeyi antrenör yapar | Rol `trainer` olur; antrenör profili oluşur; kullanıcıya bildirim gider; antrenör ana sayfası açılır |
| TC-USR-07 | Yaklaşan randevusu olan antrenör çıkarılmak istenir | İşlem yapılmaz; uyarı mesajı gösterilir |
| TC-USR-08 | Randevusu olmayan antrenör çıkarılır | Rol `member` olur; profil pasifleşir; öğrenci ilişkileri sonlanır |
| TC-USR-09 | Platform yöneticisi Antrenör rolünden `supplement_plan.manage` yetkisini kapatır | Antrenörün ekranından takviye planı düğmeleri kaybolur; antrenör yeniden giriş yapmamıştır |
| TC-USR-10 | TC-USR-09'dan sonra antrenör hesabıyla doğrudan takviye planı yazma isteği gönderilir (Rules testi) | İstek reddedilir |
| TC-USR-11 | Platform Yöneticisi rolünün yetki ekranı açılır | Anahtarlar kilitlidir |
| TC-USR-12 | "Varsayılana dön" kullanılır | Rolün yetkileri `06`, Bölüm 4.2'deki listeye döner |
| TC-USR-13 | Kullanıcı listesinde ada göre arama ve role göre süzme yapılır | Yalnızca eşleşen kayıtlar listelenir |
| TC-USR-14 | İşlem kayıtları ekranı açılır ve türe göre süzülür | Yukarıdaki işlemlerin kayıtları doğru özetle görünür |
| TC-USR-15 | Rules testleri: RT-02, RT-03, RT-04, RT-05, RT-21, RT-22, RT-23, RT-24 | Tümü reddedilir |
