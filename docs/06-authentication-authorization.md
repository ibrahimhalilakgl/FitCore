# 06 – Kimlik Doğrulama ve Yetkilendirme

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `01`–`05` |

Bu doküman kullanıcının kim olduğunun nasıl doğrulandığını (authentication) ve neyi yapabileceğinin nasıl belirlendiğini (authorization) tanımlar. `firestore.rules` dosyası ve uygulamadaki tüm erişim kontrolleri bu dokümana göre yazılır.

## 1. Genel bakış

Yetkilendirme üç katmanda uygulanır. İlk ikisi kullanıcı deneyimi içindir; güvenliği sağlayan üçüncüsüdür.

| Katman | Nerede | Ne yapar | Aşılabilir mi |
|---|---|---|---|
| Yönlendirme | `core/router/route_guard.dart` | Yetkisi olmayan kullanıcıyı ekrana sokmaz | Evet (değiştirilmiş istemci) |
| Arayüz | `PermissionGate`, menü süzme | Yetkisi olmayan kullanıcıya düğmeyi ve menüyü göstermez | Evet (değiştirilmiş istemci) |
| Backend | `firestore.rules` | Her okuma ve yazmayı Firebase sunucusunda denetler | Hayır |

Temel ilke: arayüzde gizlenen her işlem Security Rules'ta da yasaktır (NFR-04). Üç katman da aynı kaynağı kullanır: kullanıcının `users` kaydındaki rol ve o rolün `roles` kaydındaki yetki listesi.

## 2. Kimlik doğrulama

### 2.1 Yöntem

Firebase Authentication, e-posta ve şifre. Şifreler Firebase tarafından saklanır; uygulama ve Firestore şifreyi hiçbir zaman görmez ya da tutmaz.

### 2.2 Kayıt

1. Kullanıcı ad soyad, e-posta, şifre ve şifre tekrarını girer (doğrulama kuralları: `05`, Bölüm 6).
2. Authentication hesabı oluşturulur; ad soyad hesabın görünen adına yazılır.
3. `users/{uid}` kaydı oluşturulur: `role: "member"`, `gymId: null`, `isActive: true`.
4. Kullanıcı üye ana sayfasına yönlendirilir.

Üçüncü adım başarısız olursa (örneğin bağlantı koptu) hesap kayıtsız kalır. Bu yüzden uygulama her açılışta oturum var ama `users` kaydı yoksa kaydı Authentication hesabındaki bilgilerle yeniden oluşturur.

### 2.3 Giriş, oturum ve çıkış

- Oturumu Firebase SDK cihazda güvenli biçimde saklar ve yeniler; uygulama ayrıca belirteç saklamaz.
- Uygulama oturum durumunu `authStateProvider` ile, kullanıcının kaydını `currentUserProvider` ile canlı dinler (`03`, Bölüm 4).
- Yönlendirme kararları `03`, Bölüm 5'teki tabloya göre verilir.
- Çıkışta oturum kapatılır ve kullanıcıya bağlı tüm provider'lar sıfırlanır; önceki kullanıcının verisi bellekte kalmaz.

### 2.4 Şifre sıfırlama ve değiştirme

- Şifre sıfırlama: kullanıcı e-postasını girer, Firebase sıfırlama bağlantısı gönderir. Adresin kayıtlı olup olmadığı belli edilmez; her durumda "E-posta adresiniz kayıtlıysa sıfırlama bağlantısı gönderildi." mesajı gösterilir.
- Şifre değiştirme (Ö2): kullanıcı mevcut şifresiyle yeniden doğrulanır, sonra yeni şifre kaydedilir.

### 2.5 Hata mesajları

| Firebase hata kodu | Kullanıcıya gösterilen mesaj |
|---|---|
| `invalid-credential`, `wrong-password`, `user-not-found` | "E-posta ya da şifre hatalı." |
| `invalid-email` | "Geçerli bir e-posta adresi girin." |
| `email-already-in-use` | "Bu e-posta adresiyle zaten bir hesap var." |
| `weak-password` | "Şifre çok zayıf. En az 8 karakter, bir harf ve bir rakam kullanın." |
| `user-disabled` | "Hesabınız devre dışı bırakılmış." |
| `too-many-requests` | "Çok fazla deneme yapıldı. Lütfen biraz sonra yeniden deneyin." |
| `network-request-failed` | "İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip yeniden deneyin." |
| `requires-recent-login` | "Bu işlem için yeniden giriş yapmanız gerekiyor." |
| Diğer | "Beklenmeyen bir hata oluştu. Lütfen yeniden deneyin." |

### 2.6 Pasif hesap

Platform yöneticisi bir hesabı pasifleştirdiğinde `users.isActive` alanı `false` olur. Bundan sonra:

- Security Rules bu kullanıcının kendi `users` kaydını okumak dışındaki tüm isteklerini reddeder.
- Uygulama kaydı canlı dinlediği için kullanıcının oturumunu kapatır ve giriş ekranında "Hesabınız devre dışı bırakılmış. Lütfen yönetimle iletişime geçin." mesajını gösterir.

## 3. Roller

| Kod | Ad | Ana sayfa | Salona bağlı mı |
|---|---|---|---|
| `super_admin` | Platform Yöneticisi | S38 | Hayır |
| `gym_owner` | Salon Yöneticisi | S29 | Evet, yönettiği salon |
| `trainer` | Antrenör | S22 | Evet, çalıştığı salon |
| `member` | Üye | S10 | Seçtiği salon ya da hiçbiri |

Rol kodu uygulamada yalnızca iki yerde kullanılır: ana sayfanın seçilmesi ve `super_admin` rolünün tüm yetkilere sahip sayılması. Bunların dışındaki her karar yetki koduna göre verilir.

Rolü kim verir:

| Geçiş | Kim yapar | Nasıl |
|---|---|---|
| (yeni kayıt) → `member` | Kullanıcının kendisi | Kayıt (Bölüm 2.2) |
| `member` → `gym_owner` | Platform yöneticisi | Salon başvurusunun onayı (Bölüm 7.1) |
| `member` ↔ `trainer` | Salon yöneticisi, yalnızca kendi salonundaki kullanıcı için | Antrenör atama ve çıkarma (Bölüm 7.2) |
| `member` ↔ `super_admin`, `trainer` → `member` | Platform yöneticisi | Kullanıcı yönetimi ekranı (S41) |
| Herhangi bir rol → başka rol, kendisi için | Hiç kimse | Kural tarafından reddedilir |

`gym_owner` rolü yalnızca başvuru onayıyla verilir; salon devri kapsam dışıdır.

## 4. Yetkiler

### 4.1 Yetki kataloğu

Yetki kodu `<kaynak>.<işlem>` biçimindedir. Sondaki `_own`, `_gym`, `_clients`, `_global`, `_all` ekleri yetkinin kapsamını gösterir (Bölüm 4.3). Kodlar `core/constants/permissions.dart` içinde sabittir.

**Platform yetkileri.** Yalnızca `super_admin` rolünde bulunur; başka bir role verilemez.

| Kod | İzin verdiği iş |
|---|---|
| `gym.review` | Salon başvurularını görme, onaylama, reddetme; salon oluşturma; salonu askıya alma ve açma |
| `user.manage_all` | Tüm kullanıcıları görme; rol, etkinlik ve salon bağlantısını değiştirme |
| `role.manage` | Rollerin yetkilerini düzenleme |
| `catalog.manage_global` | Ortak egzersiz ve takviye kataloğunu yönetme |
| `announcement.manage_global` | Sistem duyurusu yayınlama |
| `audit.read` | İşlem kayıtlarını görme |

**Salon yetkileri.**

| Kod | İzin verdiği iş |
|---|---|
| `gym.manage_own` | Kendi salonunun profilini, temasını, kurallarını ve modüllerini düzenleme |
| `package.manage` | Üyelik paketlerini yönetme |
| `user.read_gym` | Kendi salonundaki kullanıcıların kayıtlarını görme |
| `trainer.assign` | Kendi salonundaki kullanıcıyı antrenör yapma ve antrenörlükten çıkarma |
| `membership.manage` | Üyelik verme, yenileme, dondurma, iptal etme; salonun üyeliklerini görme |
| `payment.manage` | Ödeme kaydetme ve iptal etme; salonun ödemelerini görme |
| `visit.manage` | Giriş ve çıkış kaydı yapma; salonun giriş kayıtlarını görme |
| `client.manage_gym` | Antrenöre öğrenci atama, ilişkiyi sonlandırma; salondaki ilişkileri görme |
| `appointment.manage_gym` | Salondaki randevuları görme ve iptal etme |
| `announcement.manage_gym` | Salon duyurusu yayınlama |
| `catalog.manage_gym` | Salona özel egzersiz ve takviye kaydı yönetme |
| `report.view_gym` | Salon raporları ekranını açma |

**Antrenör yetkileri.**

| Kod | İzin verdiği iş |
|---|---|
| `trainer_profile.manage_own` | Kendi antrenör profilini düzenleme |
| `availability.manage_own` | Kendi müsaitlik saatlerini yönetme |
| `appointment.respond` | Kendisine gelen randevuyu onaylama, reddetme, iptal etme, tamamlandı ya da gelmedi işaretleme |
| `client.manage_own` | Öğrencilerini görme; randevu onayıyla öğrenci ilişkisi kurma ve sonlandırma |
| `program.manage` | Öğrencilerine antrenman programı hazırlama |
| `supplement_plan.manage` | Öğrencilerine takviye planı hazırlama |
| `measurement.manage_clients` | Öğrencilerinin ölçümlerini görme ve ölçüm ekleme |
| `workout_log.read_clients` | Öğrencilerinin antrenman kayıtlarını görme |

**Üye yetkileri.**

| Kod | İzin verdiği iş |
|---|---|
| `gym.apply` | Salon başvurusu yapma |
| `gym.join` | Salon listesini görme, salona katılma ve ayrılma |
| `membership.read_own` | Kendi üyeliklerini görme |
| `payment.read_own` | Kendi ödemelerini görme |
| `visit.read_own` | Kendi QR kodunu ve giriş geçmişini görme |
| `appointment.create` | Antrenörleri görme, randevu isteme, kendi randevusunu iptal etme |
| `review.create` | Tamamlanan randevusu için antrenörü değerlendirme |
| `program.read_own` | Kendi antrenman programını görme |
| `supplement_plan.read_own` | Kendi takviye planını görme |
| `workout_log.manage_own` | Kendi antrenman kaydını ekleme, düzenleme, silme |
| `measurement.manage_own` | Kendi ölçümünü ekleme, düzenleme, silme, görme |

Yetki gerektirmeyen, oturum açmış her etkin kullanıcının yapabildikleri: kendi profilini görme ve düzenleme, kendi bildirimlerini yönetme, salonunun ve sistemin duyurularını okuma, katalogları okuma, salon ve paket bilgilerini okuma.

### 4.2 Varsayılan rol–yetki matrisi

`roles` koleksiyonu bu tabloyla yüklenir (`assets/seed/roles.json`). Platform yöneticisi sonradan S42 ekranından `gym_owner`, `trainer` ve `member` rollerinin yetkilerini açıp kapatabilir.

| Yetki | Platform Y. | Salon Y. | Antrenör | Üye |
|---|:-:|:-:|:-:|:-:|
| Altı platform yetkisinin tümü | ✓ | | | |
| `gym.manage_own` | ✓ | ✓ | | |
| `package.manage` | ✓ | ✓ | | |
| `user.read_gym` | ✓ | ✓ | ✓ | |
| `trainer.assign` | ✓ | ✓ | | |
| `membership.manage` | ✓ | ✓ | | |
| `payment.manage` | ✓ | ✓ | | |
| `visit.manage` | ✓ | ✓ | | |
| `client.manage_gym` | ✓ | ✓ | | |
| `appointment.manage_gym` | ✓ | ✓ | | |
| `announcement.manage_gym` | ✓ | ✓ | | |
| `catalog.manage_gym` | ✓ | ✓ | ✓ | |
| `report.view_gym` | ✓ | ✓ | | |
| `trainer_profile.manage_own` | ✓ | | ✓ | |
| `availability.manage_own` | ✓ | | ✓ | |
| `appointment.respond` | ✓ | | ✓ | |
| `client.manage_own` | ✓ | | ✓ | |
| `program.manage` | ✓ | | ✓ | |
| `supplement_plan.manage` | ✓ | | ✓ | |
| `measurement.manage_clients` | ✓ | | ✓ | |
| `workout_log.read_clients` | ✓ | | ✓ | |
| `gym.apply` | ✓ | | | ✓ |
| `gym.join` | ✓ | | | ✓ |
| `membership.read_own` | ✓ | | | ✓ |
| `payment.read_own` | ✓ | | | ✓ |
| `visit.read_own` | ✓ | | | ✓ |
| `appointment.create` | ✓ | | | ✓ |
| `review.create` | ✓ | | | ✓ |
| `program.read_own` | ✓ | | | ✓ |
| `supplement_plan.read_own` | ✓ | | | ✓ |
| `workout_log.manage_own` | ✓ | | | ✓ |
| `measurement.manage_own` | ✓ | | | ✓ |

Platform yöneticisi her yetkiye sahip sayılır; ancak bir salona, antrenör profiline ya da üyeliğe bağlı olmadığı için salon, antrenör ve üye işlemlerini fiilen yapmaz (Bölüm 4.3).

### 4.3 Kapsam kuralları

Bir yetki tek başına hiçbir işleme izin vermez. Her kural "yetki **ve** kapsam" biçimindedir:

| Kapsam | Koşul |
|---|---|
| Kendi (`_own`) | Kaydın `memberId`, `trainerId`, `userId` ya da `applicantId` alanı kullanıcının `uid`'sine eşittir |
| Salon (`_gym` ve salon yetkileri) | Kaydın `gymId` alanı kullanıcının `gymId`'sine eşittir |
| Öğrenci (`_clients`, `program.manage`, `supplement_plan.manage`) | `trainer_clients/{uid}_{memberId}` kaydı vardır ve durumu `active`'tir |
| Ortak (`_global`) | Kaydın `gymId` alanı `"global"`'dir |
| Tümü (`_all`) | Kapsam koşulu yoktur |

Sonuçlar:

- Salon yöneticisi başka bir salonun hiçbir kaydını okuyamaz ve yazamaz.
- Antrenör yalnızca kendi öğrencisinin programına, planına, ölçümüne ve antrenman kaydına erişir; salondaki diğer üyelerinkine erişemez.
- Salon yöneticisi üyelerin ölçümlerine, programlarına ve takviye planlarına erişemez (FR-MSR-07).
- Üye yalnızca kendi kayıtlarını görür.

## 5. Uygulama tarafında yetkilendirme

| Araç | Kullanım |
|---|---|
| `permissionsProvider` | Kullanıcının etkin yetki kodları. `users` ve `roles` kayıtları canlı dinlendiği için rol ya da yetki değiştiğinde anında güncellenir. |
| Rota tanımı | Her rota gerektirdiği yetki kodunu belirtir (`05`, Bölüm 8); `route_guard.dart` yetkisi olmayanı rolünün ana sayfasına gönderir. |
| Menü | Alt menü ve "Menü" sekmesindeki öğeler yetkiye göre süzülür. |
| `PermissionGate` | İşlem düğmeleri bu bileşenle sarılır: `PermissionGate(permission: Permissions.membershipManage, child: ...)`. |
| Repository | Yetki denetimi yapmaz; isteği gönderir. Security Rules reddederse `PermissionFailure` döner ve kullanıcıya "Bu işlem için yetkiniz yok." gösterilir. |

Arayüzde yetki denetimi her zaman yetki koduyla yapılır; `role == "trainer"` gibi rol karşılaştırması yazılmaz (Bölüm 3'teki iki istisna dışında).

## 6. Security Rules tasarımı

### 6.1 Yardımcı işlevler

`firestore.rules` dosyasının başında tanımlanır; tüm koleksiyon kuralları bunları kullanır.

| İşlev | Döndürdüğü |
|---|---|
| `signedIn()` | İstekte oturum var mı |
| `uid()` | İsteği yapan kullanıcının kimliği |
| `me()` | İsteği yapanın `users` kaydı |
| `isActiveUser()` | Oturum var ve `me().isActive == true` |
| `myRole()`, `myGym()` | İsteği yapanın rolü ve salonu |
| `isSuperAdmin()` | Etkin kullanıcı ve rolü `super_admin` |
| `can(p)` | Etkin kullanıcı ve (rolü `super_admin` ya da `roles/{myRole()}.permissions` içinde `p` var) |
| `inMyGym(gymId)` | `gymId` boş ya da `"global"` değil ve `myGym()`'e eşit |
| `isMe(id)` | `id == uid()` |
| `isMyClient(memberId)` | `trainer_clients/{uid()}_{memberId}` var ve durumu `active` |
| `hasValidMembership(membershipId, memberId, gymId)` | Üyelik kaydı bu üyeye ve salona ait, durumu `active` ve istek zamanı başlangıç ile bitiş arasında |
| `onlyChanges(alanlar)` | Güncellemede yalnızca verilen alanlar değişiyor |
| `unchanged(alanlar)` | Güncellemede verilen alanlar değişmiyor |

Her istekte `can()` en fazla iki ek kayıt okur (`users` ve `roles`). Bir istekteki toplam ek okuma, Firestore'un sınırının altında kalacak biçimde en fazla beştir.

### 6.2 Koleksiyon bazında kurallar

Tabloda yazmayan her işlem yasaktır. "Etkin" = `isActiveUser()`. "Aynı salon" = `inMyGym(kayıt.gymId)`. Birden fazla seçenek "ya da" ile bağlıdır.

**Kullanıcı ve rol**

| Koleksiyon | Okuma | Oluşturma | Güncelleme | Silme |
|---|---|---|---|---|
| `users` | Kendi kaydı; `user.manage_all`; `user.read_gym` ve aynı salon | Kimlik = `uid()`, `role = member`, `gymId = null`, `isActive = true` | Bölüm 6.3'teki dört durum | — |
| `roles` | Etkin | `isSuperAdmin()` (ilk kurulum) | `role.manage`; kimlik `super_admin` değil; yalnızca `permissions`, `description`, `updatedBy`, `updatedAt`; platform yetkileri eklenemez | — |
| `audit_logs` | `audit.read` | Etkin; `actorId = uid()`; `actorRole = myRole()` | — | — |

**Salon**

| Koleksiyon | Okuma | Oluşturma | Güncelleme | Silme |
|---|---|---|---|---|
| `gyms` | Etkin | `gym.review` | `gym.review`; ya da `gym.manage_own`, aynı salon ve `ownerId`, `status`, `applicationId` değişmiyor; ya da `visit.manage`, aynı salon ve yalnızca `currentOccupancy` değişiyor | — |
| `gym_applications` | Kendi başvurusu; `gym.review` | `gym.apply`; kimlik = `uid()`; `status = pending`; başvuranın `gymId` alanı boş | Başvuran, mevcut durum `rejected` ve yeni durum `pending`; ya da `gym.review` | Başvuran ve durum `pending` |

**Üyelik, ödeme, giriş**

| Koleksiyon | Okuma | Oluşturma | Güncelleme | Silme |
|---|---|---|---|---|
| `membership_packages` | Etkin | `package.manage` ve aynı salon | `package.manage`, aynı salon, `gymId` değişmiyor | — |
| `memberships` | `membership.manage` ve aynı salon; `membership.read_own` ve `memberId = uid()` | `membership.manage`, aynı salon, üye o salona bağlı, `status = active`, bitiş başlangıçtan sonra | `membership.manage`, aynı salon; `gymId`, `memberId`, `packageId`, `price`, `startDate` değişmiyor | — |
| `payments` | `payment.manage` ve aynı salon; `payment.read_own` ve `memberId = uid()` | `payment.manage`, aynı salon, `amount > 0`, `status = completed`, `createdBy = uid()` | `payment.manage`, aynı salon; yalnızca `status` (`voided`), `voidReason`, `voidedAt` | — |
| `gym_visits` | `visit.manage` ve aynı salon; `visit.read_own` ve `memberId = uid()` | `visit.manage`, aynı salon, `hasValidMembership(...)`, `checkOutAt = null` | `visit.manage`, aynı salon; yalnızca `checkOutAt`, `autoClosed`, `updatedAt` | — |

**Antrenör ve randevu**

| Koleksiyon | Okuma | Oluşturma | Güncelleme | Silme |
|---|---|---|---|---|
| `trainer_profiles` | Etkin ve aynı salon; `user.manage_all` | `trainer.assign` ve aynı salon | `trainer_profile.manage_own`, kimlik = `uid()`, yalnızca `fullName`, `fullNameLower`, `bio`, `specialties`, `experienceYears`, `isAcceptingClients`, `updatedAt`; ya da `trainer.assign` ve aynı salon; ya da `user.manage_all` | — |
| `trainer_availability` | Etkin ve aynı salon | `availability.manage_own`, `trainerId = uid()`, aynı salon | Oluşturma ile aynı | Oluşturma ile aynı |
| `trainer_clients` | `trainerId = uid()`; `memberId = uid()`; `client.manage_gym` ve aynı salon; `user.manage_all` | Kimlik = `{trainerId}_{memberId}` ve: `client.manage_gym` ve aynı salon; ya da `client.manage_own`, `trainerId = uid()`, aynı salon ve `sourceAppointmentId` bu antrenör ile bu üyenin randevusu | Yalnızca `status`, `startedAt`, `endedAt`, `updatedAt`; `client.manage_gym` ve aynı salon; ya da `client.manage_own` ve `trainerId = uid()`; ya da `memberId = uid()` ve yeni durum `ended`; ya da `user.manage_all` ve yeni durum `ended` | — |
| `appointments` | `memberId = uid()`; `trainerId = uid()`; `appointment.manage_gym` ve aynı salon; `user.manage_all` | `appointment.create`, `memberId = uid()`, aynı salon, `status = pending`, başlangıç istek zamanından sonra, `hasValidMembership(...)` | Yalnızca `status`, `responseNote`, `cancelledBy`, `cancelReason`, `updatedAt`; geçişler Bölüm 6.4'te | — |
| `appointment_slots` | Etkin ve aynı salon | `appointment.create`, `memberId = uid()`, aynı salon, kimlik = `{trainerId}_{slotKey}` | — | `memberId = uid()`; `trainerId = uid()`; `appointment.manage_gym` ve aynı salon |
| `trainer_reviews` | Etkin ve aynı salon | `review.create`, `memberId = uid()`, kimlik = `appointmentId`, randevu `completed` ve bu üye ile bu antrenöre ait, puan 1–5 | — | `memberId = uid()` |

**Antrenman, takviye, ölçüm**

| Koleksiyon | Okuma | Oluşturma | Güncelleme | Silme |
|---|---|---|---|---|
| `exercises`, `supplements` | Etkin ve (`gymId = "global"` ya da aynı salon) | `catalog.manage_global` ve `gymId = "global"`; ya da `catalog.manage_gym` ve aynı salon | Oluşturma ile aynı; `gymId` değişmiyor | — |
| `workout_programs` | `program.manage` ve `isMyClient(memberId)`; `program.read_own`, `memberId = uid()` ve durum `draft` değil | `program.manage`, `isMyClient(memberId)`, aynı salon | Oluşturma ile aynı; `gymId`, `memberId` değişmiyor | — |
| `program_exercises` | `program.manage` ve `isMyClient(memberId)`; `program.read_own` ve `memberId = uid()` | `program.manage`, `isMyClient(memberId)`, aynı salon | Oluşturma ile aynı | Oluşturma ile aynı |
| `workout_logs` | `workout_log.manage_own` ve `memberId = uid()`; `workout_log.read_clients` ve `isMyClient(memberId)` | `workout_log.manage_own` ve `memberId = uid()` | Oluşturma ile aynı | Oluşturma ile aynı |
| `supplement_plans` | `supplement_plan.manage` ve `isMyClient(memberId)`; `supplement_plan.read_own` ve `memberId = uid()` | `supplement_plan.manage`, `isMyClient(memberId)`, aynı salon | Oluşturma ile aynı; `gymId`, `memberId` değişmiyor | — |
| `body_measurements` | `measurement.manage_own` ve `memberId = uid()`; `measurement.manage_clients` ve `isMyClient(memberId)` | Okuma koşullarından biri ve `recordedBy = uid()` | Okuma koşullarından biri, `recordedBy = uid()` (mevcut kayıtta), `memberId` değişmiyor | Güncelleme ile aynı |

**Bildirim ve duyuru**

| Koleksiyon | Okuma | Oluşturma | Güncelleme | Silme |
|---|---|---|---|---|
| `notifications` | `userId = uid()` | Etkin, `createdBy = uid()`, `isRead = false` ve (`isSuperAdmin()` ya da alıcı gönderenle aynı salonda) | `userId = uid()` ve yalnızca `isRead` | `userId = uid()` |
| `announcements` | Etkin ve (`gymId = "global"` ya da aynı salon) | `announcement.manage_global` ve `gymId = "global"`; ya da `announcement.manage_gym` ve aynı salon | Oluşturma ile aynı; `gymId` değişmiyor | Oluşturma ile aynı |

### 6.3 `users` kaydının güncellenmesi

Yetki yükseltmenin önlendiği yer burasıdır. Güncelleme yalnızca şu dört durumdan birine uyuyorsa kabul edilir:

| Durum | Kim | Değişebilecek alanlar | Ek koşul |
|---|---|---|---|
| Profil düzenleme | Kullanıcının kendisi | `fullName`, `fullNameLower`, `phone`, `birthDate`, `gender`, `heightCm`, `updatedAt` | — |
| Salona katılma ve ayrılma | Kullanıcının kendisi, `gym.join` | `gymId`, `updatedAt` | Katılırken mevcut `gymId` boş ve hedef salon `active`; ayrılırken yeni `gymId` boş |
| Antrenör atama ve çıkarma | `trainer.assign`, hedef aynı salonda ve kendisi değil | `role`, `updatedAt` | Eski ve yeni rol yalnızca `member` ya da `trainer` |
| Platform yönetimi | `user.manage_all`, hedef kendisi değil | `role`, `isActive`, `gymId`, `updatedAt` | — |

`email` ve `createdAt` hiçbir durumda değişmez. Hiçbir durum kullanıcının kendi `role` ya da `isActive` alanını değiştirmesine izin vermez.

### 6.4 Kural içinde uygulanan iş kuralları

| İş kuralı | Kuralın yaptığı |
|---|---|
| Geçersiz üyelikle giriş yapılamaz (FR-VIS-03) | `gym_visits` oluşturulurken `hasValidMembership(...)` denetlenir |
| Etkin üyeliği olmayan randevu alamaz (FR-APT-06) | `appointments` oluşturulurken `hasValidMembership(...)` denetlenir |
| Aynı saate ikinci randevu alınamaz (FR-APT-07) | `appointment_slots` kimliği `{trainerId}_{slotKey}`'dir ve güncelleme yasaktır; var olan kimlikle oluşturma isteği güncelleme sayılır ve reddedilir |
| Üye son dakikada iptal edemez (FR-APT-09) | Üyenin iptalinde `istek zamanı + salonun appointmentCancelHours değeri < startAt` koşulu aranır; değer `gyms` kaydından okunur |
| Randevu durumu kurallı değişir | Üye: `pending`/`approved` → `cancelled`. Antrenör (`trainerId = uid()`, `appointment.respond`): `pending` → `approved`/`rejected`; `approved` → `cancelled`; `approved` → `completed`/`no_show` yalnızca `startAt` geçtiyse. Salon (`appointment.manage_gym`, aynı salon): `pending`/`approved` → `cancelled`. |
| Değerlendirme yalnızca tamamlanan randevuya yazılır (FR-APT-14) | `trainer_reviews` oluşturulurken randevu kaydı okunur |
| Ödeme silinemez ve tutarı değişmez (FR-MBR-08) | `payments` için silme yok; güncelleme yalnızca iptal alanlarına izinli |
| İşlem kaydı değişmez | `audit_logs` için güncelleme ve silme yok |
| Platform yetkileri başka role verilemez | `roles` güncellemesinde yeni `permissions` listesi altı platform yetkisinden hiçbirini içeremez |
| Askıdaki salonda yeni kayıt açılamaz (FR-GYM-14) | `memberships`, `gym_visits` ve `appointments` oluşturulurken salonun durumu `active` olmalıdır |

## 7. Rol ve salon bağlantısını değiştiren işlemler

Her biri tek toplu yazmadır; kayıtlardan biri reddedilirse hiçbiri yazılmaz.

### 7.1 Salon başvurusunun onayı

Yapan: platform yöneticisi (`gym.review` ve `user.manage_all`).

1. `gyms` kaydı varsayılan ayarlarla oluşturulur; `ownerId` başvuran kullanıcıdır.
2. `gym_applications` kaydı `approved` yapılır; `gymId`, `reviewedBy`, `reviewedAt` yazılır.
3. Başvuranın `users` kaydında `role = gym_owner`, `gymId = <yeni salon>` yapılır.
4. Başvurana `gym_application_result` bildirimi oluşturulur.
5. `gym.approved` işlem kaydı yazılır.

### 7.2 Antrenör atama ve çıkarma

Yapan: salon yöneticisi (`trainer.assign`), yalnızca kendi salonundaki kullanıcı için.

Atama:

1. Kullanıcının `users` kaydında `role = trainer` yapılır.
2. `trainer_profiles/{uid}` kaydı oluşturulur; daha önce varsa `isActive = true` yapılır.
3. Kullanıcıya `trainer_assigned` bildirimi oluşturulur.
4. `trainer.assigned` işlem kaydı yazılır.

Çıkarma: yaklaşan randevusu olan antrenör çıkarılamaz; önce randevular iptal edilir. Sonra `role = member` yapılır, profil `isActive = false` olur, etkin öğrenci ilişkileri sonlandırılır ve `trainer.removed` işlem kaydı yazılır.

### 7.3 Yetki düzenleme

Yapan: platform yöneticisi (`role.manage`). `roles/{rol}.permissions` güncellenir ve `role.permissions_updated` işlem kaydı yazılır. O roldeki kullanıcıların menüleri anında değişir; aynı andan itibaren Security Rules da yeni listeyi uygular.

## 8. İlk kurulum

Sistemde henüz platform yöneticisi yokken kimse kimseye rol veremez. İlk yönetici bir kez elle tanımlanır:

1. Firebase konsolunda e-posta/şifre ile giriş yöntemi açılır, Firestore veritabanı oluşturulur, kurallar ve dizinler yüklenir.
2. Uygulamadan normal biçimde bir hesap kaydedilir.
3. Firebase konsolunda bu hesabın `users` kaydında `role` alanı `super_admin` yapılır. Konsola yalnızca proje sahibi erişebilir.
4. Bu hesapla uygulamaya girilir. `roles` koleksiyonu boş olduğu için "Varsayılan rolleri yükle" adımı gösterilir ve dört rol kaydı yazılır.
5. Katalog ekranından örnek egzersiz ve takviye kataloğu yüklenir.

Dördüncü adım tamamlanana kadar diğer kullanıcılar yetki gerektiren hiçbir işlemi yapamaz; uygulama onlara "Sistem kurulumu henüz tamamlanmadı." mesajını gösterir.

## 9. Security Rules test senaryoları

Firebase Emulator üzerinde `@firebase/rules-unit-testing` ile yazılır (`firestore-tests/`). Aşağıdakiler en az yazılacak olumsuz senaryolardır; ayrıca her rolün Bölüm 6.2'deki izinli işlemleri için olumlu senaryolar yazılır.

| No | Senaryo | Beklenen |
|---|---|---|
| RT-01 | Oturum açmamış istemci herhangi bir koleksiyonu okur | Ret |
| RT-02 | Kullanıcı kayıt olurken `users` kaydına `role: super_admin` yazar | Ret |
| RT-03 | Üye kendi `role` ya da `isActive` alanını günceller | Ret |
| RT-04 | Salon yöneticisi başka salondaki kullanıcıyı antrenör yapar | Ret |
| RT-05 | Salon yöneticisi kendi salonundaki üyeyi `gym_owner` ya da `super_admin` yapar | Ret |
| RT-06 | Salon yöneticisi başka salonun üyeliklerini, ödemelerini ya da giriş kayıtlarını okur | Ret |
| RT-07 | Üye başka bir üyenin üyeliğini okur ya da kendine üyelik oluşturur | Ret |
| RT-08 | Ödeme kaydı silinir ya da tutarı güncellenir | Ret |
| RT-09 | Süresi dolmuş, dondurulmuş ya da başka salona ait üyelikle giriş kaydı oluşturulur | Ret |
| RT-10 | Üye başka bir üye adına randevu oluşturur | Ret |
| RT-11 | Dolu bir antrenör saatine ikinci kilit kaydı oluşturulur | Ret |
| RT-12 | Üye kendi randevusunu `approved` ya da `completed` yapar | Ret |
| RT-13 | Antrenör başka antrenörün randevusunu günceller | Ret |
| RT-14 | Üye iptal süresi geçtikten sonra randevusunu iptal eder | Ret |
| RT-15 | Antrenör, ders saati gelmeden randevuyu `completed` yapar | Ret |
| RT-16 | Antrenör öğrencisi olmayan üyenin ölçümünü, programını ya da planını okur | Ret |
| RT-17 | Salon yöneticisi bir üyenin ölçümünü okur | Ret |
| RT-18 | Tamamlanmamış randevuya değerlendirme yazılır; aynı randevuya ikinci değerlendirme yazılır | Ret |
| RT-19 | Antrenör ya da salon yöneticisi ortak kataloğa kayıt ekler | Ret |
| RT-20 | Kullanıcı başkasının bildirimini okur; kendi bildiriminin metnini değiştirir | Ret |
| RT-21 | İşlem kaydı güncellenir ya da silinir | Ret |
| RT-22 | `role.manage` yetkisi olmayan kullanıcı rol kaydını günceller; `super_admin` rol kaydı güncellenir; bir role platform yetkisi eklenir | Ret |
| RT-23 | Bir yetki rolden kaldırılır, o roldeki kullanıcı ilgili işlemi dener | Ret |
| RT-24 | Pasifleştirilmiş kullanıcı kendi `users` kaydı dışında bir kayıt okur ya da yazar | Ret |
| RT-25 | Kullanıcı bir kaydın `gymId` alanını başka bir salona çevirir | Ret |

## 10. Bilinen sınırlar

| Sınır | Etkisi | Alınan önlem |
|---|---|---|
| Pasifleştirilen hesap Authentication'da açık kalır (kapatmak sunucu kodu ister) | Kullanıcı giriş yapabilir | Security Rules tüm veri erişimini reddeder; uygulama oturumu kapatır |
| QR kod sabittir | Ekran görüntüsü başkasıyla paylaşılabilir | Okutma sonrası üyenin adı ekranda gösterilir; görevli kişiyi doğrular |
| Bildirim ve işlem kayıtlarını istemci yazar | Değiştirilmiş istemci bu kayıtları atlayabilir | Asıl işlem her durumda kuralla korunur |
| Taslak programın satırları kural düzeyinde üyeden gizlenmez | Üye doğrudan sorguyla kendi taslak programının satırlarını okuyabilir | Program kaydının kendisi gizlenir; arayüz taslağı göstermez; veri zaten üyenin kendi verisidir |
| Modül açıp kapatma bir görünüm ayarıdır | Kapalı modülün verisine kural düzeyinde erişim sürer | Güvenlik gerektiren bir ayrım değildir; yetkiler ayrıca korunur |
| `user.manage_all` kural düzeyinde geniştir | Kural, platform yöneticisinin her rol geçişini yapmasına izin verir | S41 ekranı yalnızca Bölüm 3'teki geçişleri sunar |
| Platform yöneticisi antrenörü üyeye çevirirken randevu ve öğrenci ilişkisi kayıtlarına erişir | `user.manage_all`, `appointments` ve `trainer_clients` kayıtlarını okuyabilir ve öğrenci ilişkisini yalnızca sonlandırabilir | Yaklaşan randevu denetimi ve öğrenci ilişkilerinin kapatılması (BR-USR-05) bu erişim olmadan yapılamaz; yönetici bu kayıtları oluşturamaz ve başka biçimde değiştiremez |
| E-posta doğrulaması yoktur | Başkasının e-postasıyla hesap açılabilir | Kapsam dışı; yeni hesap yalnızca `member` yetkilerine sahiptir |
| Kurallar her istekte `users` ve `roles` kaydını okur | İstek başına en fazla iki ek okuma | Ücretsiz planın günlük okuma sınırı içinde kalır |
