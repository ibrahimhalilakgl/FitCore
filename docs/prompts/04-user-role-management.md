# 04 – Kullanıcı ve Rol Yönetimi

**Amaç:** Kullanıcının profilini yönetmesi; platform yöneticisinin kullanıcıları ve rollerin yetkilerini yönetmesi; salon yöneticisinin antrenör ataması; kritik işlemlerin kayda geçmesi.

**Bağlam:** P-3.1 `UserRepository` ve `RoleRepository`, P-3.2 `permissionsProvider`, P-3.3 yönlendirme, P-2.4 `TrainerProfile` modeli, P-2.6 `AuditLogRepository.addToBatch` ve `NotificationRepository.addToBatch`, P-2.7 `users` ve `roles` kuralları. Dayanılan dokümanlar: `modules/user-role-management.md` (tamamı), `docs/06` Bölüm 3, 4, 6.3, 7.2 ve 7.3, `docs/04` Bölüm 4.1–4.3 ve 4.10.

**Karşılanan gereksinimler:** FR-USR-01 – FR-USR-09. **Ekranlar:** S05, S36, S41, S42, S43.

## Promptlar

### P-4.1 – Profil
```text
UserRepository'ye updateProfile ekle: fullName, phone, birthDate, gender, heightCm.
- Ad değişince fullNameLower da güncellenir; kullanıcı antrenörse aynı toplu yazmada
  trainer_profiles kaydındaki fullName ve fullNameLower da güncellenir (BR-USR-08).
S05 Profil ekranını modules/user-role-management.md Bölüm 4'e göre yaz: üstte baş harf
avatarı, ad, e-posta, rol adı ve salon; altında düzenlenebilir alanlar. E-posta
değiştirilemez. "Kaydet" yalnızca bir alan değiştiğinde etkinleşir. Doğrulama kuralları aynı
dokümanın Bölüm 6'sındadır.
test/widget/user/ altında profil formu testini yaz.
```

### P-4.2 – Kullanıcı yönetimi
```text
UserRepository'ye ekle: sayfalı kullanıcı listesi (20'şer, ada göre sıralı), ada göre önek
araması, role göre süzme, changeRole(...) ve setActive(...).
- İzinli rol geçişlerini saf bir işlevde tanımla (BR-USR-02): member → super_admin,
  super_admin → member, trainer → member. gym_owner için hiçbir geçiş yok.
- changeRole ve setActive, işlem kaydıyla (user.role_changed, user.deactivated,
  user.activated) aynı toplu yazmada yapılır (BR-USR-09).
S41 Kullanıcı yönetimi ekranını yaz: arama, rol süzgeci, satırda avatar, ad, e-posta, rol
etiketi ve pasifse "Pasif" etiketi; satıra dokununca ayrıntı alt sayfası ve işlemler.
- Kullanıcı kendi satırında rol ve pasifleştirme işlemlerini görmez (BR-USR-01).
- Salon yöneticisi olan hesap pasifleştirilirken BR-USR-06'daki uyarı gösterilir.
- Geri alınamayan işlemler ConfirmDialog ile yapılır.
```

### P-4.3 – Roller ve yetkiler
```text
RoleRepository'ye ekle: watchRoles(), updatePermissions(roleCode, permissions),
resetToDefault(roleCode) — varsayılan liste assets/seed/roles.json'dan okunur.
- Yetki değişikliği role.permissions_updated işlem kaydıyla aynı toplu yazmada yapılır.
- Eklenen ve kaldırılan yetkileri özetleyen saf işlev (BR-USR-10):
  "Antrenör rolü: +catalog.manage_gym, −supplement_plan.manage"
S42 Roller ve yetkiler ekranını yaz: dört rol kartı (ad, açıklama, yetki sayısı, o roldeki
kullanıcı sayısı); role dokununca yetkiler docs/06 Bölüm 4.1'deki gruplara göre başlıklar
altında, açıklaması ve bir anahtarla listelenir.
- Platform Yöneticisi rolü salt okunurdur; platform yetkileri diğer rollerin listesinde
  gösterilmez (BR-USR-07).
- Anahtarlar "Kaydet"e kadar yalnızca ekranda değişir; kaydetmeden önce "Bu değişiklik {rol}
  rolündeki tüm kullanıcıları anında etkiler." onayı alınır.
- "Varsayılana dön" işlemi.
```

### P-4.4 – Antrenör atama ve çıkarma
```text
lib/repositories/trainer_profile_repository.dart: salonun antrenörlerini canlı dinleme;
assignTrainer(user) ve removeTrainer(trainerId).
- Atamayı yalnızca salon yöneticisi, kendi salonundaki üye için yapar (BR-USR-03).
- assignTrainer tek toplu yazmadır (BR-USR-04): users.role = trainer; trainer_profiles/{uid}
  oluşturulur ya da isActive true yapılır; kullanıcıya trainer_assigned bildirimi;
  trainer.assigned işlem kaydı.
- removeTrainer (BR-USR-05): antrenörün bekleyen ya da onaylı, gelecekteki randevusu varsa
  ValidationFailure("Önce antrenörün yaklaşan randevuları iptal edilmelidir."). Yoksa tek
  toplu yazmada users.role = member, trainer_profiles.isActive = false, etkin
  trainer_clients kayıtları "ended" ve trainer.removed işlem kaydı. Randevu sorgusu için
  gereken en küçük yöntemi yaz; küme 08'de genişletilecek.
S36 Antrenör yönetimi ekranını yaz: antrenör listesi (ad, uzmanlık alanları, yeni öğrenci
kabul durumu), "Antrenör ekle" (salonun üyeleri arasında ada göre arama, onay penceresi),
antrenör ayrıntısında "Antrenörlükten çıkar". Öğrenci ve randevu bölümleri P-8.7'de
eklenecek; şimdilik başlıkları yer tutucu olarak bırak.
```

### P-4.5 – İşlem kayıtları (Ö2)
```text
AuditLogRepository'ye sayfalı liste (yeniden eskiye) ve işlem türüne göre süzme ekle.
S43 İşlem kayıtları ekranını yaz: satırda özet metni, işlemi yapan ve zaman; üstte işlem türü
süzgeci; sona yaklaşıldığında sonraki sayfa yüklenir.
```

## Kabul Kriterleri

- **AC-4.1** Profilde ad ve telefon değiştirilip kaydedilince kayıt güncellenir ve ad uygulamada yeni hâliyle görünür (TC-USR-01). — elle
- **AC-4.2** Profil formu geçersiz telefon ya da boy değeriyle gönderilince alan altında hata görünür ve kayıt değişmez (TC-USR-02). — widget testi
- **AC-4.3** İzinli rol geçişleri işlevi yalnızca BR-USR-02'deki üç geçişi döndürür; `gym_owner` için boş liste verir. — birim testi
- **AC-4.4** Platform yöneticisi bir üyeyi platform yöneticisi yapınca kullanıcı yeniden giriş yapmadan yönetici ana sayfasını görür ve işlem kaydı oluşur (TC-USR-03). — elle
- **AC-4.5** Platform yöneticisinin kendi satırında rol ve pasifleştirme işlemleri görünmez (TC-USR-04). — widget testi
- **AC-4.6** Pasifleştirilen kullanıcı uygulamadan atılır; etkinleştirilince yeniden girebilir (TC-USR-05). — elle
- **AC-4.7** Yetki farkı özeti eklenen yetkileri "+", kaldırılanları "−" ile listeler (BR-USR-10). — birim testi
- **AC-4.8** Antrenör rolünden bir yetki kapatılınca, o roldeki açık oturumun ilgili menü ve düğmesi yeniden giriş yapılmadan kaybolur (TC-USR-09). — elle
- **AC-4.9** Platform Yöneticisi rolünün yetki ekranında anahtarlar kilitlidir (TC-USR-11). — widget testi
- **AC-4.10** "Varsayılana dön" rolün yetkilerini `docs/06` Bölüm 4.2'deki listeye döndürür (TC-USR-12). — birim testi
- **AC-4.11** Antrenör atama toplu yazması dört kaydı birlikte yazar: `users`, `trainer_profiles`, `notifications`, `audit_logs` (BR-USR-04). — birim testi
- **AC-4.12** Yaklaşan randevusu olan antrenör çıkarılamaz; uyarı mesajı gösterilir (TC-USR-07). — birim testi
- **AC-4.13** Randevusu olmayan antrenör çıkarılınca rol `member` olur, profil pasifleşir, öğrenci ilişkileri sonlanır (TC-USR-08). — birim testi
- **AC-4.14** Kullanıcı listesinde ada göre arama ve role göre süzme yalnızca eşleşen kayıtları gösterir (TC-USR-13). — birim testi
- **AC-4.15** Kural testleri RT-02, RT-03, RT-04, RT-05, RT-21, RT-22, RT-23, RT-24 geçer (TC-USR-15). — kural testi

## Kapsam Dışı

- Profil fotoğrafı, kullanıcı silme, yeni rol tanımlama, salon yöneticiliğinin devri.
- Antrenör profilinin düzenlenmesi, müsaitlik, öğrenci atama (küme 08); salondan ayrılma (P-5.6).

## Çıktılar

`lib/repositories/user_repository.dart` (ek), `lib/repositories/role_repository.dart` (ek), `lib/repositories/trainer_profile_repository.dart`, `lib/repositories/audit_log_repository.dart` (ek), `lib/providers/user/*`, `lib/screens/common/profile_screen.dart`, `lib/screens/admin/users_screen.dart`, `lib/screens/admin/roles_screen.dart`, `lib/screens/admin/audit_logs_screen.dart`, `lib/screens/gym/trainers_screen.dart`, `test/unit/user/*`, `test/widget/user/*`
