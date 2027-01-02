# 02 – Veri Katmanı ve Güvenlik Kuralları

**Amaç:** 24 koleksiyonun Dart modellerini, backend yetkilendirmesini sağlayan Security Rules'u, dizinleri, kural testlerini ve başlangıç verisini üretmek.

**Bağlam:** P-1.1 klasör yapısı, P-1.2 sabitler (`collections.dart`, `permissions.dart`), P-1.6 geçici `firestore.rules`. Dayanılan dokümanlar: `docs/04` (tamamı), `docs/06` (tamamı), `docs/03` Bölüm 6, 7 ve 11.

**Karşılanan gereksinimler:** NFR-04, NFR-10; tüm modüllerin veri ve yetki altyapısı.

## Promptlar

### P-2.1 – Enum'lar
```text
lib/models/enums.dart: docs/04 Bölüm 5'teki her enum için bir Dart enum'u yaz.
- Her değerin iki özelliği olsun: value (Firestore'daki metin, ör. "no_show") ve label
  (arayüzde gösterilecek Türkçe ad, ör. "Gelmedi").
- Her enum için fromValue(String?) işlevi: tanınmayan ya da boş değerde hata fırlatmaz,
  belirlenmiş varsayılan değere döner.
- Rol adları: Platform Yöneticisi, Salon Yöneticisi, Antrenör, Üye.
```

### P-2.2 – Kullanıcı, rol ve salon modelleri
```text
lib/models/ altında, docs/04 Bölüm 4.1–4.5'teki alanlarla şu değişmez sınıfları yaz:
AppUser (users), Role (roles), AuditLog (audit_logs), Gym (gyms), GymApplication
(gym_applications).
- Her sınıfta: fromMap(String id, Map<String, dynamic> data), toMap(), copyWith().
- Tüm alanlar final, kurucu const. Timestamp alanları DateTime'a çevrilir.
- İsteğe bağlı alanlar null olabilir ve toMap() çıktısına yazılmaz.
- Gym için iç sınıflar: GymSettings (capacity, freezeMaxDays, appointmentCancelHours,
  sessionDurationMinutes, modules) ve DayHours (open, close, closed). GymSettings.defaults()
  docs/04 Bölüm 4.4'teki varsayılan değerleri döndürsün.
- AppUser.initials: ad ve soyadın baş harfleri (avatar için).
```

### P-2.3 – Üyelik, ödeme ve giriş modelleri
```text
docs/04 Bölüm 4.6–4.9'daki alanlarla şu modelleri P-2.2'deki kurallarla yaz:
MembershipPackage (membership_packages), Membership (memberships), Payment (payments),
GymVisit (gym_visits).
GymVisit.isOpen: checkOutAt null ise true.
```

### P-2.4 – Antrenör ve randevu modelleri
```text
docs/04 Bölüm 4.10–4.15'teki alanlarla şu modelleri P-2.2'deki kurallarla yaz:
TrainerProfile (trainer_profiles), TrainerAvailability (trainer_availability),
TrainerClient (trainer_clients), Appointment (appointments), AppointmentSlot
(appointment_slots), TrainerReview (trainer_reviews).
- TrainerClient.buildId(trainerId, memberId) → "{trainerId}_{memberId}"
- AppointmentSlot.buildId(trainerId, slotKey) → "{trainerId}_{slotKey}"
```

### P-2.5 – Antrenman, takviye, ölçüm ve bildirim modelleri
```text
docs/04 Bölüm 4.16–4.24'teki alanlarla şu modelleri P-2.2'deki kurallarla yaz:
Exercise, WorkoutProgram, ProgramExercise, WorkoutLog, Supplement, SupplementPlan,
BodyMeasurement, AppNotification (notifications), Announcement (announcements).
- SupplementPlan.items için SupplementPlanItem iç sınıfı (supplementId, supplementName,
  dosage, timing, note).
- BodyMeasurement: yalnızca weightKg zorunlu; diğer ölçüler null olabilir.
test/unit/models/ altında her model için testleri yaz (AC-2.2 – AC-2.4).
```

### P-2.6 – Firebase servisleri ve toplu yazma yardımcıları
```text
lib/services/ altında FirebaseAuth ve FirebaseFirestore örneklerini sunan Riverpod
provider'ları yaz; testlerde sahte nesnelerle değiştirilebilir olsunlar.

lib/repositories/ altında iki yardımcı yaz. İkisi de kendi başına yazma yapmaz; kendisine
verilen WriteBatch'e tek bir kayıt ekler (BR-NTF-01, BR-USR-09):
- NotificationRepository.addToBatch(batch, {userId, gymId, type, text, relatedType,
  relatedId, createdBy}) — text, bildirimin başlığı ve metnidir; P-12.1'den beri
  core/constants/notification_texts.dart içindeki şablon işlevlerinden gelir (BR-NTF-02)
- AuditLogRepository.addToBatch(batch, {actor, gymId, action, targetType, targetId, summary})
createdAt alanları FieldValue.serverTimestamp() ile yazılır.
```

### P-2.7 – Security Rules: yardımcılar, kullanıcı, rol ve salon
```text
firestore.rules dosyasını baştan yaz.
- docs/06 Bölüm 6.1'deki yardımcı işlevlerin tamamı. can(p): super_admin rolü roles kaydı
  okunmadan tüm yetkilere sahip sayılır (ilk kurulum için).
- docs/06 Bölüm 6.2'deki "Kullanıcı ve rol" ve "Salon" tablolarındaki beş koleksiyonun
  okuma, oluşturma, güncelleme ve silme kuralları.
- users güncellemesi için docs/06 Bölüm 6.3'teki dört durum; email ve createdAt hiçbir
  durumda değişmez.
- roles güncellemesinde altı platform yetkisinin eklenmesini reddet.
- Dosyanın sonunda eşleşmeyen her yolu reddeden genel kural olsun.
Her kural bloğunun üstüne uyguladığı doküman bölümünü açıklama olarak yaz.
```

### P-2.8 – Security Rules: üyelik, giriş, antrenör ve randevu
```text
firestore.rules dosyasına docs/06 Bölüm 6.2'deki "Üyelik, ödeme, giriş" ve "Antrenör ve
randevu" tablolarındaki on koleksiyonun kurallarını ekle.
docs/06 Bölüm 6.4'teki iş kurallarını uygula:
- gym_visits ve appointments oluşturulurken hasValidMembership(...) ve salonun durumunun
  "active" olması.
- appointment_slots: kimlik "{trainerId}_{slotKey}" olmalı; güncelleme yasak.
- appointments güncellemesinde yalnızca izinli durum geçişleri; üyenin iptalinde salonun
  appointmentCancelHours değeri gyms kaydından okunur.
- trainer_reviews: kimlik randevu kimliği; randevu "completed" ve bu üye ile bu antrenöre ait.
- payments: silme yok; güncelleme yalnızca iptal alanlarına.
Bir istekteki ek kayıt okuması beşi geçmesin.
```

### P-2.9 – Security Rules: antrenman, takviye, ölçüm, bildirim; dizinler
```text
firestore.rules dosyasına docs/06 Bölüm 6.2'deki "Antrenman, takviye, ölçüm" ve "Bildirim ve
duyuru" tablolarındaki dokuz koleksiyonun kurallarını ekle.
- Antrenörün erişimi isMyClient(memberId) koşuluna bağlıdır.
- workout_programs: üye yalnızca durumu "draft" olmayan kendi programını okur.
- body_measurements: düzenleme ve silme yalnızca kaydı giren kişiye (recordedBy).
- notifications: alıcı yalnızca isRead alanını değiştirir.
firestore.indexes.json dosyasına docs/04 Bölüm 7'deki bileşik dizinleri yaz.
```

### P-2.10 – Kural testleri
```text
firestore-tests/ altında Node projesi kur: @firebase/rules-unit-testing ve emülatörle çalışan
bir test koşucusu. "npm test" emülatörü başlatıp testleri çalıştırsın. Testler yalnızca
emülatöre bağlanır, gerçek Firebase projesine değil.
- docs/06 Bölüm 9'daki RT-01 – RT-25 senaryolarının her biri için test yaz; test adı senaryo
  numarasıyla başlasın ("RT-09 süresi dolmuş üyelikle giriş kaydı oluşturulamaz").
- Her rol için docs/06 Bölüm 6.2'deki izinli işlemlerden en az üçer olumlu senaryo yaz.
- Testleri koleksiyon gruplarına göre dosyalara ayır; ortak test verisini (iki salon, her
  rolden kullanıcı, dört rol kaydı) tek bir yardımcı dosyada kur.
```

### P-2.11 – Başlangıç verisi
```text
assets/seed/ altında üç dosya yaz ve pubspec.yaml içinde tanıt:
- roles.json: dört rol; adları, açıklamaları ve yetkileri docs/06 Bölüm 4.2'deki matrisle
  birebir aynı. super_admin için isSystem true.
- exercises.json: sekiz kas grubuna dağılmış yaklaşık 40 yaygın egzersiz; alanlar docs/04
  Bölüm 4.16'ya uygun, gymId "global".
- supplements.json: yedi kategoriye dağılmış yaklaşık 12 yaygın takviye; her birinde
  önerilen doz ve genel, temkinli bir uyarı metni. Tıbbi iddia içeren ifade kullanma.
Bu adımın sonunda kuralları ve dizinleri Firebase projesine yüklemek için benden onay iste
(firebase deploy --only firestore).
```

## Kabul Kriterleri

- **AC-2.1** 24 model ve `docs/04` Bölüm 5'teki tüm enum'lar vardır; sınıf, alan ve değer adları dokümanla aynıdır. Alan ve değer adları testle, sınıf adları elle doğrulanır. — birim testi
- **AC-2.2** Her model için `toMap()` → `fromMap()` dönüşümü veriyi korur. — birim testi
- **AC-2.3** İsteğe bağlı alan `null` iken `toMap()` çıktısında yer almaz; eksik alanla `fromMap()` hata fırlatmaz. — birim testi
- **AC-2.4** Tanınmayan enum değeri hata fırlatmaz, varsayılana düşer. — birim testi
- **AC-2.5** `GymSettings.defaults()` değerleri `docs/04` Bölüm 4.4'teki tabloyla aynıdır; `AppUser.initials` ad ve soyadın baş harflerini Türkçe büyük harfle verir. — birim testi
- **AC-2.6** `TrainerClient.buildId` ve `AppointmentSlot.buildId` belirtilen biçimde kimlik üretir. — birim testi
- **AC-2.7** `addToBatch` yardımcıları verilen toplu yazmaya tek kayıt ekler ve kendi başına yazma yapmaz. — birim testi
- **AC-2.8** `firestore.rules` 24 koleksiyonun tamamı için kural içerir; tanımlanmamış bir yola yapılan istek reddedilir. — kural testi
- **AC-2.9** RT-01 – RT-25 senaryolarının tamamı emülatörde geçer. — kural testi
- **AC-2.10** Her rol için en az üç olumlu senaryo geçer. — kural testi
- **AC-2.11** `roles.json` içindeki yetkiler `docs/06` Bölüm 4.2 ile birebir aynıdır; `gym_owner`, `trainer` ve `member` rollerinde platform yetkisi yoktur. `exercises.json` ve `supplements.json` kayıtları ilgili modelin zorunlu alanlarını taşır, enum değerleri geçerlidir ve `gymId` değeri `"global"`dir. — birim testi
- **AC-2.12** `firestore.indexes.json`, `docs/04` Bölüm 7'deki dizinleri içerir. — elle
- **AC-2.13** Kurallar ve dizinler Firebase projesine yüklendi. — elle
- **AC-2.14** Asistanın raporunda, dokümandaki kural tablosu ile yazılan kurallar arasındaki her fark listelenmiştir. — elle

## Kapsam Dışı

- Modüllere özgü repository'ler, provider'lar ve ekranlar.
- Başlangıç verisini yükleyen arayüz (P-3.6 ve P-9.1).

## Çıktılar

`lib/models/*` (enum'lar ve 24 model), `lib/services/firebase_providers.dart`, `lib/repositories/notification_repository.dart`, `lib/repositories/audit_log_repository.dart`, `firestore.rules`, `firestore.indexes.json`, `firestore-tests/*`, `assets/seed/roles.json`, `assets/seed/exercises.json`, `assets/seed/supplements.json`, `test/unit/models/*`
