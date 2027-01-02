# 04 – Veritabanı Tasarımı

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `01-project-overview.md`, `02-functional-requirements.md`, `03-technical-architecture.md` |

Veritabanı Cloud Firestore'dur. Bu doküman 24 koleksiyonu, alanlarını, aralarındaki ilişkileri ve veri bütünlüğü kurallarını tanımlar. Modeller, repository'ler ve Security Rules bu dokümandaki adları birebir kullanır.

## 1. Genel kurallar

| Konu | Kural |
|---|---|
| Koleksiyon adı | Çoğul, `snake_case`: `gym_visits` |
| Alan adı | `camelCase`: `checkInAt` |
| Kayıt kimliği | Aksi belirtilmedikçe Firestore'un ürettiği kimlik. Bazı koleksiyonlarda kimlik bilerek anlamlıdır (Bölüm 3, "Kimlik" sütunu); bu, aynı kaydın ikinci kez oluşturulmasını backend'de engeller. |
| Zaman | Tüm tarih ve saatler `timestamp` türündedir. Her kayıtta `createdAt`, değişebilen kayıtlarda `updatedAt` bulunur ve sunucu saatiyle yazılır. |
| Gün sınırı | Yalnızca gün ifade eden alanlarda (`startDate`, `endDate`) başlangıç günün ilk anı, bitiş günün son anıdır. |
| Salon kapsamı | Bir salona ait her kayıt `gymId` taşır ve bu alan sonradan değiştirilemez. |
| Ortak kayıt | Tüm salonların gördüğü katalog ve duyuru kayıtlarında `gymId` değeri `"global"` sabitidir. |
| Enum | Küçük harfli `snake_case` metin: `no_show`. Geçerli değerler Bölüm 5'tedir. |
| Para | Türk lirası, `number`; iki ondalık basamakla gösterilir. |
| Ad kopyası | Listelerde ek okuma yapmamak için bazı kayıtlar ilgili kişinin ya da paketin adını kopyalar (`memberName`, `packageName`). Kopya, işlem anındaki adı gösterir; ad sonradan değişse de eski kayıt güncellenmez. |
| Silme | Geçmişi olan kayıtlar silinmez; `isActive` ya da `status` alanıyla kapatılır. Silinebilen koleksiyonlar Bölüm 3'te işaretlidir. |
| Arama | Ada göre arama için adın küçük harfli kopyası tutulur (`fullNameLower`, `nameLower`). |

## 2. İlişki şeması

```mermaid
erDiagram
    roles ||--o{ users : "rol"
    gyms ||--o{ users : "bagli salon"
    users ||--o| gym_applications : "basvuru"
    gym_applications ||--o| gyms : "onay"
    gyms ||--o{ membership_packages : "paket"
    membership_packages ||--o{ memberships : "satis"
    users ||--o{ memberships : "uye"
    memberships ||--o{ payments : "odeme"
    memberships ||--o{ gym_visits : "giris"
    users ||--o| trainer_profiles : "antrenor"
    trainer_profiles ||--o{ trainer_availability : "musaitlik"
    trainer_profiles ||--o{ trainer_clients : "ogrenci"
    users ||--o{ trainer_clients : "uye"
    trainer_profiles ||--o{ appointments : "ders"
    users ||--o{ appointments : "uye"
    appointments ||--o| appointment_slots : "saat kilidi"
    appointments ||--o| trainer_reviews : "degerlendirme"
    users ||--o{ workout_programs : "uye"
    workout_programs ||--o{ program_exercises : "icerik"
    exercises ||--o{ program_exercises : "egzersiz"
    workout_programs ||--o{ workout_logs : "kayit"
    users ||--o{ supplement_plans : "uye"
    supplements ||--o{ supplement_plans : "kalem"
    users ||--o{ body_measurements : "olcum"
    users ||--o{ notifications : "alici"
    gyms ||--o{ announcements : "duyuru"
    users ||--o{ audit_logs : "islemi yapan"
```

## 3. Koleksiyon özeti

| # | Koleksiyon | Modül | Kimlik | Salon kapsamı | Silinir mi | İçeriği |
|---|---|---|---|---|---|---|
| 1 | `users` | AUTH, USR | Auth `uid` | `gymId` (boş olabilir) | Hayır | Kullanıcı profili, rolü, bağlı olduğu salon |
| 2 | `roles` | USR | Rol kodu | — | Hayır | Rolün adı ve yetki listesi |
| 3 | `audit_logs` | USR | Otomatik | `gymId` (boş olabilir) | Hayır | Kritik işlemlerin kaydı |
| 4 | `gyms` | GYM | Otomatik | Kendisi | Hayır | Salon profili, tema, kurallar, doluluk |
| 5 | `gym_applications` | GYM | Başvuranın `uid`'si | — | Evet (bekleyen) | Salon başvurusu ve sonucu |
| 6 | `membership_packages` | MBR | Otomatik | `gymId` | Hayır | Salonun sattığı üyelik paketleri |
| 7 | `memberships` | MBR | Otomatik | `gymId` | Hayır | Üyeye verilen üyelik |
| 8 | `payments` | MBR | Otomatik | `gymId` | Hayır | Ödeme kayıtları |
| 9 | `gym_visits` | VIS | Otomatik | `gymId` | Hayır | Salona giriş ve çıkış kayıtları |
| 10 | `trainer_profiles` | APT | Antrenörün `uid`'si | `gymId` | Hayır | Antrenörün herkese görünen profili |
| 11 | `trainer_availability` | APT | Otomatik | `gymId` | Evet | Haftalık müsaitlik aralıkları |
| 12 | `trainer_clients` | APT | `{trainerId}_{memberId}` | `gymId` | Hayır | Antrenör–öğrenci ilişkisi |
| 13 | `appointments` | APT | Otomatik | `gymId` | Hayır | PT randevuları |
| 14 | `appointment_slots` | APT | `{trainerId}_{slotKey}` | `gymId` | Evet | Dolu randevu saatlerinin kilidi |
| 15 | `trainer_reviews` | APT | Randevu kimliği | `gymId` | Evet | Antrenör değerlendirmeleri |
| 16 | `exercises` | WRK | Otomatik | `gymId` ya da `"global"` | Hayır | Egzersiz kataloğu |
| 17 | `workout_programs` | WRK | Otomatik | `gymId` | Hayır | Kişiye özel antrenman programı |
| 18 | `program_exercises` | WRK | Otomatik | `gymId` | Evet | Programın gün ve egzersiz satırları |
| 19 | `workout_logs` | WRK | Otomatik | — (üyeye ait) | Evet | Üyenin yaptığı antrenmanın kaydı |
| 20 | `supplements` | SUP | Otomatik | `gymId` ya da `"global"` | Hayır | Takviye kataloğu |
| 21 | `supplement_plans` | SUP | Otomatik | `gymId` | Hayır | Kişiye özel takviye planı |
| 22 | `body_measurements` | MSR | Otomatik | — (üyeye ait) | Evet | Vücut ölçümleri |
| 23 | `notifications` | NTF | Otomatik | `gymId` (boş olabilir) | Evet | Kullanıcıya özel bildirimler |
| 24 | `announcements` | NTF | Otomatik | `gymId` ya da `"global"` | Evet | Salon ve sistem duyuruları |

Ölçümler ve antrenman kayıtları salona değil üyeye aittir; üye salon değiştirse de onunla kalır.

## 4. Koleksiyon ayrıntıları

"Z" sütunu alanın zorunlu olup olmadığını gösterir (E = evet, H = hayır). `createdAt` ve `updatedAt` Bölüm 1'de tanımlandığı için tablolarda yinelenmez.

### 4.1 `users`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `email` | string | E | Giriş e-postası |
| `fullName` | string | E | Ad soyad |
| `fullNameLower` | string | E | Arama için küçük harfli ad |
| `phone` | string | H | Telefon |
| `birthDate` | timestamp | H | Doğum tarihi |
| `gender` | string | H | Enum: cinsiyet |
| `heightCm` | number | H | Boy |
| `role` | string | E | `roles` kaydının kimliği |
| `gymId` | string | H | Bağlı olduğu salon; salonsuz kullanıcıda `null` |
| `isActive` | boolean | E | `false` ise hesap pasiftir |

### 4.2 `roles`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `name` | string | E | Görünen ad: "Salon Yöneticisi" |
| `description` | string | E | Rolün kısa açıklaması |
| `permissions` | array\<string\> | E | Yetki kodları (`06`, Bölüm 4) |
| `isSystem` | boolean | E | `true` ise yetkileri düzenlenemez (yalnızca `super_admin`) |
| `sortOrder` | number | E | Listeleme sırası |
| `updatedBy` | string | H | Son düzenleyen kullanıcı |

### 4.3 `audit_logs`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `actorId` | string | E | İşlemi yapan kullanıcı |
| `actorName` | string | E | İşlemi yapanın adı |
| `actorRole` | string | E | İşlem anındaki rolü |
| `gymId` | string | H | İşlem bir salona aitse salon |
| `action` | string | E | Enum: işlem türü |
| `targetType` | string | E | Etkilenen kaydın koleksiyonu |
| `targetId` | string | E | Etkilenen kaydın kimliği |
| `summary` | string | E | Okunabilir özet: "Ayşe Kaya antrenör yapıldı" |

Kayıt oluşturulduktan sonra değiştirilemez ve silinemez.

### 4.4 `gyms`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `name` | string | E | Salon adı |
| `nameLower` | string | E | Arama için küçük harfli ad |
| `ownerId` | string | E | Salon yöneticisinin `uid`'si |
| `applicationId` | string | E | Doğduğu başvurunun kimliği |
| `description` | string | H | Tanıtım yazısı |
| `city` | string | E | Şehir |
| `address` | string | E | Adres |
| `phone` | string | E | Telefon |
| `themeColor` | string | E | `#RRGGBB`; hazır renklerden biri (`05`, Bölüm 2) |
| `workingHours` | map | E | Anahtarlar `mon`…`sun`; her biri `{ open: "07:00", close: "23:00", closed: false }` |
| `settings` | map | E | Aşağıdaki tablo |
| `currentOccupancy` | number | E | O an içerideki üye sayısı |
| `status` | string | E | Enum: salon durumu |

`settings` alanları ve salon oluşturulurken verilen varsayılanlar:

| Alan | Tür | Varsayılan | Açıklama |
|---|---|---|---|
| `capacity` | number | 100 | Aynı anda içeride olabilecek kişi sayısı |
| `freezeMaxDays` | number | 30 | Bir üyeliğin toplam dondurulabileceği gün |
| `appointmentCancelHours` | number | 12 | Üyenin randevuyu en geç kaç saat önce iptal edebileceği |
| `sessionDurationMinutes` | number | 60 | Bir PT dersinin süresi |
| `modules.ptAppointments` | boolean | true | PT randevu modülü açık mı |
| `modules.supplements` | boolean | true | Takviye modülü açık mı |

### 4.5 `gym_applications`

Kayıt kimliği başvuranın `uid`'sidir; bir kullanıcının aynı anda tek başvurusu olur. Reddedilen başvuru aynı kayıt güncellenerek yeniden gönderilir.

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `applicantId` | string | E | Başvuran kullanıcı |
| `applicantName` | string | E | Başvuranın adı |
| `applicantEmail` | string | E | Başvuranın e-postası |
| `gymName` | string | E | Salon adı |
| `city` | string | E | Şehir |
| `address` | string | E | Adres |
| `phone` | string | E | Telefon |
| `description` | string | H | Salon hakkında açıklama |
| `status` | string | E | Enum: başvuru durumu |
| `rejectionReason` | string | H | Ret nedeni |
| `reviewedBy` | string | H | Karar veren platform yöneticisi |
| `reviewedAt` | timestamp | H | Karar zamanı |
| `gymId` | string | H | Onaylandıysa oluşan salon |

### 4.6 `membership_packages`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `name` | string | E | Paket adı: "3 Aylık" |
| `description` | string | H | Açıklama |
| `durationDays` | number | E | Süre (gün) |
| `price` | number | E | Fiyat |
| `isActive` | boolean | E | `false` ise yeni satışta görünmez |

### 4.7 `memberships`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `memberId` | string | E | Üye |
| `memberName` | string | E | Üyenin adı (kopya) |
| `packageId` | string | E | Satılan paket |
| `packageName` | string | E | Paket adı (kopya) |
| `durationDays` | number | E | Satış anındaki süre (kopya) |
| `price` | number | E | Satış anındaki fiyat (kopya) |
| `startDate` | timestamp | E | Başlangıç günü |
| `endDate` | timestamp | E | Bitiş günü; dondurma bitince ileri alınır |
| `status` | string | E | Enum: üyelik durumu |
| `freezeStartDate` | timestamp | H | Dondurulmuşsa dondurma başlangıcı |
| `frozenDaysUsed` | number | E | Bu üyelikte kullanılan toplam dondurma günü |
| `cancelReason` | string | H | İptal nedeni |
| `cancelledAt` | timestamp | H | İptal zamanı |
| `lastReminderAt` | timestamp | H | Üyeye son hatırlatma bildiriminin gönderildiği zaman |
| `createdBy` | string | E | Üyeliği veren salon yöneticisi |

Paket adı, süresi ve fiyatı kopyalanır; paket sonradan değişse de satılmış üyelik etkilenmez.

### 4.8 `payments`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `memberId` | string | E | Ödeyen üye |
| `memberName` | string | E | Üyenin adı (kopya) |
| `membershipId` | string | H | Üyelik ödemesiyse ilgili üyelik |
| `type` | string | E | Enum: ödeme türü |
| `amount` | number | E | Tutar; sıfırdan büyük |
| `method` | string | E | Enum: ödeme yöntemi |
| `paidAt` | timestamp | E | Ödeme zamanı |
| `note` | string | H | Not |
| `status` | string | E | Enum: ödeme durumu |
| `voidReason` | string | H | İptal nedeni |
| `voidedAt` | timestamp | H | İptal zamanı |
| `createdBy` | string | E | Kaydı giren salon yöneticisi |

Ödeme kaydı silinemez ve tutarı değiştirilemez; yalnızca iptal edilebilir.

### 4.9 `gym_visits`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `memberId` | string | E | Giren üye |
| `memberName` | string | E | Üyenin adı (kopya) |
| `membershipId` | string | E | Girişte geçerli sayılan üyelik |
| `checkInAt` | timestamp | E | Giriş zamanı |
| `checkOutAt` | timestamp | H | Çıkış zamanı; `null` ise üye içeridedir |
| `method` | string | E | Enum: giriş yöntemi |
| `autoClosed` | boolean | E | Çıkış sistem tarafından kapatıldıysa `true` |
| `createdBy` | string | E | Kaydı oluşturan salon yöneticisi |

### 4.10 `trainer_profiles`

Kayıt kimliği antrenörün `uid`'sidir. Üyeler antrenörün `users` kaydını okuyamaz; herkese görünen bilgiler buradadır.

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `userId` | string | E | Antrenörün `uid`'si |
| `fullName` | string | E | Ad soyad (kopya) |
| `fullNameLower` | string | E | Arama için küçük harfli ad |
| `bio` | string | H | Tanıtım yazısı |
| `specialties` | array\<string\> | E | Enum: uzmanlık alanı; boş olabilir |
| `experienceYears` | number | E | Deneyim yılı |
| `isAcceptingClients` | boolean | E | Yeni öğrenci kabul ediyor mu |
| `isActive` | boolean | E | Antrenörlükten çıkarıldıysa `false` |

Puan ortalaması bu kayıtta tutulmaz; `trainer_reviews` üzerinde toplama sorgusuyla hesaplanır.

### 4.11 `trainer_availability`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `trainerId` | string | E | Antrenör |
| `weekday` | number | E | 1 = Pazartesi … 7 = Pazar |
| `startTime` | string | E | `HH:mm` |
| `endTime` | string | E | `HH:mm`; başlangıçtan sonra |
| `isActive` | boolean | E | Geçici olarak kapatılabilir |

### 4.12 `trainer_clients`

Kayıt kimliği `{trainerId}_{memberId}` biçimindedir. Security Rules bir antrenörün bir üyenin verisine erişip erişemeyeceğine bu kaydın varlığına ve durumuna bakarak karar verir.

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `trainerId` | string | E | Antrenör |
| `trainerName` | string | E | Antrenörün adı (kopya) |
| `memberId` | string | E | Öğrenci |
| `memberName` | string | E | Öğrencinin adı (kopya) |
| `status` | string | E | Enum: ilişki durumu |
| `source` | string | E | Enum: ilişkinin kaynağı |
| `sourceAppointmentId` | string | H | Randevu onayıyla kurulduysa o randevu |
| `startedAt` | timestamp | E | Başlangıç |
| `endedAt` | timestamp | H | Bitiş |
| `createdBy` | string | E | İlişkiyi kuran kullanıcı |

### 4.13 `appointments`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `trainerId` | string | E | Antrenör |
| `trainerName` | string | E | Antrenörün adı (kopya) |
| `memberId` | string | E | Üye |
| `memberName` | string | E | Üyenin adı (kopya) |
| `membershipId` | string | E | Talep anında geçerli üyelik |
| `startAt` | timestamp | E | Ders başlangıcı |
| `endAt` | timestamp | E | Ders bitişi |
| `slotKey` | string | E | Başlangıcın UTC karşılığı, `yyyyMMddHHmm` |
| `status` | string | E | Enum: randevu durumu |
| `memberNote` | string | H | Üyenin talep notu |
| `responseNote` | string | H | Antrenörün yanıt notu |
| `cancelledBy` | string | H | İptal eden kullanıcı |
| `cancelReason` | string | H | İptal nedeni |

### 4.14 `appointment_slots`

Kayıt kimliği `{trainerId}_{slotKey}` biçimindedir. Randevu ile aynı toplu yazmada oluşturulur. Aynı kimlikle ikinci kayıt oluşturulamadığı için aynı antrenörün aynı saatine ikinci randevu alınamaz (K-10). Randevu reddedilince ya da iptal edilince kilit silinir ve saat yeniden boşalır.

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `trainerId` | string | E | Antrenör |
| `memberId` | string | E | Saati tutan üye |
| `appointmentId` | string | E | İlgili randevu |
| `slotKey` | string | E | Randevudaki ile aynı |
| `startAt` | timestamp | E | Ders başlangıcı |

### 4.15 `trainer_reviews`

Kayıt kimliği randevu kimliğidir; bir randevu için tek değerlendirme yapılabilir.

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `trainerId` | string | E | Değerlendirilen antrenör |
| `memberId` | string | E | Değerlendiren üye |
| `memberName` | string | E | Üyenin adı (kopya) |
| `appointmentId` | string | E | Tamamlanmış randevu |
| `rating` | number | E | 1–5 arası tam sayı |
| `comment` | string | H | Yorum |

### 4.16 `exercises`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon kimliği ya da `"global"` |
| `name` | string | E | Egzersiz adı |
| `nameLower` | string | E | Arama için küçük harfli ad |
| `muscleGroup` | string | E | Enum: kas grubu |
| `equipment` | string | E | Enum: ekipman |
| `difficulty` | string | E | Enum: zorluk |
| `description` | string | H | Nasıl yapılır |
| `videoUrl` | string | H | Anlatım videosu bağlantısı |
| `isActive` | boolean | E | `false` ise yeni programlarda seçilemez |
| `createdBy` | string | E | Ekleyen kullanıcı |

### 4.17 `workout_programs`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `trainerId` | string | E | Programı hazırlayan antrenör |
| `trainerName` | string | E | Antrenörün adı (kopya) |
| `memberId` | string | E | Programın sahibi üye |
| `memberName` | string | E | Üyenin adı (kopya) |
| `title` | string | E | Başlık |
| `goal` | string | E | Enum: program hedefi |
| `description` | string | H | Açıklama |
| `daysPerWeek` | number | E | Haftalık antrenman günü (1–7) |
| `startDate` | timestamp | E | Başlangıç |
| `endDate` | timestamp | H | Bitiş |
| `status` | string | E | Enum: program durumu |

### 4.18 `program_exercises`

Programın her satırı bir kayıttır. Kuralların ek okuma yapmadan karar verebilmesi için `gymId`, `trainerId` ve `memberId` programdan kopyalanır.

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `programId` | string | E | Ait olduğu program |
| `gymId` | string | E | Salon (kopya) |
| `trainerId` | string | E | Antrenör (kopya) |
| `memberId` | string | E | Üye (kopya) |
| `dayNumber` | number | E | Programın kaçıncı günü (1–7) |
| `dayTitle` | string | E | Gün başlığı: "Göğüs ve Arka Kol" |
| `orderIndex` | number | E | Gün içindeki sıra |
| `exerciseId` | string | E | Katalogdaki egzersiz |
| `exerciseName` | string | E | Egzersiz adı (kopya) |
| `muscleGroup` | string | E | Kas grubu (kopya) |
| `sets` | number | E | Set sayısı |
| `reps` | string | E | Tekrar: "12" ya da "8-12" |
| `restSeconds` | number | E | Setler arası dinlenme |
| `weightKg` | number | H | Önerilen ağırlık |
| `note` | string | H | Antrenör notu |

### 4.19 `workout_logs`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `memberId` | string | E | Antrenmanı yapan üye |
| `programId` | string | E | İlgili program |
| `programTitle` | string | E | Program başlığı (kopya) |
| `dayNumber` | number | E | Programın hangi günü |
| `dayTitle` | string | E | Gün başlığı (kopya) |
| `performedAt` | timestamp | E | Antrenman zamanı |
| `durationMinutes` | number | E | Süre |
| `completedExerciseCount` | number | E | Tamamlanan egzersiz sayısı |
| `totalExerciseCount` | number | E | O gündeki toplam egzersiz sayısı |
| `difficultyRating` | number | H | Üyenin zorluk puanı (1–5) |
| `note` | string | H | Not |

### 4.20 `supplements`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon kimliği ya da `"global"` |
| `name` | string | E | Takviye adı |
| `nameLower` | string | E | Arama için küçük harfli ad |
| `category` | string | E | Enum: takviye kategorisi |
| `description` | string | H | Açıklama |
| `defaultDosage` | string | E | Önerilen doz: "Günde 5 g" |
| `warnings` | string | H | Uyarı metni |
| `isActive` | boolean | E | `false` ise yeni planlarda seçilemez |
| `createdBy` | string | E | Ekleyen kullanıcı |

### 4.21 `supplement_plans`

Kalemler ayrı koleksiyon yerine kaydın içinde dizi olarak tutulur: bir plan en fazla birkaç kalem içerir, kalemler her zaman planla birlikte okunur ve tek başına sorgulanmaz.

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon |
| `trainerId` | string | E | Planı hazırlayan antrenör |
| `trainerName` | string | E | Antrenörün adı (kopya) |
| `memberId` | string | E | Planın sahibi üye |
| `memberName` | string | E | Üyenin adı (kopya) |
| `title` | string | E | Başlık |
| `items` | array\<map\> | E | Kalemler; en az bir tane |
| `generalNote` | string | H | Genel not |
| `startDate` | timestamp | E | Başlangıç |
| `endDate` | timestamp | H | Bitiş |
| `status` | string | E | Enum: plan durumu |

Her kalem: `supplementId` (string), `supplementName` (string, kopya), `dosage` (string), `timing` (enum: kullanım zamanı), `note` (string, isteğe bağlı).

### 4.22 `body_measurements`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `memberId` | string | E | Ölçümün sahibi üye |
| `measuredAt` | timestamp | E | Ölçüm tarihi |
| `weightKg` | number | E | Kilo |
| `bodyFatPercent` | number | H | Yağ oranı |
| `muscleMassKg` | number | H | Kas kütlesi |
| `chestCm` | number | H | Göğüs çevresi |
| `waistCm` | number | H | Bel çevresi |
| `hipCm` | number | H | Kalça çevresi |
| `armCm` | number | H | Kol çevresi |
| `thighCm` | number | H | Bacak çevresi |
| `note` | string | H | Not |
| `recordedBy` | string | E | Kaydı giren kullanıcı |
| `recordedByRole` | string | E | `member` ya da `trainer` |

### 4.23 `notifications`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `userId` | string | E | Alıcı |
| `gymId` | string | H | İlgili salon |
| `type` | string | E | Enum: bildirim türü |
| `title` | string | E | Başlık |
| `body` | string | E | Metin |
| `relatedType` | string | H | İlgili kaydın koleksiyonu |
| `relatedId` | string | H | İlgili kaydın kimliği |
| `isRead` | boolean | E | Okundu mu |
| `createdBy` | string | E | Bildirimi oluşturan kullanıcı |

Bildirim, onu doğuran işlemle aynı toplu yazmada, işlemi yapan kullanıcının uygulaması tarafından oluşturulur.

### 4.24 `announcements`

| Alan | Tür | Z | Açıklama |
|---|---|---|---|
| `gymId` | string | E | Salon kimliği ya da `"global"` |
| `title` | string | E | Başlık |
| `body` | string | E | Metin |
| `audience` | string | E | Enum: hedef kitle |
| `isPinned` | boolean | E | Sabitlenmiş mi |
| `publishedAt` | timestamp | E | Yayın zamanı |
| `createdBy` | string | E | Yayınlayan kullanıcı |
| `createdByName` | string | E | Yayınlayanın adı (kopya) |

## 5. Enum değerleri

| Enum | Kullanıldığı alan | Değerler |
|---|---|---|
| Rol | `users.role` | `super_admin`, `gym_owner`, `trainer`, `member` |
| Cinsiyet | `users.gender` | `male`, `female`, `other` |
| Salon durumu | `gyms.status` | `active`, `suspended` |
| Başvuru durumu | `gym_applications.status` | `pending`, `approved`, `rejected` |
| Üyelik durumu | `memberships.status` | `active`, `frozen`, `expired`, `cancelled` |
| Ödeme türü | `payments.type` | `membership`, `pt`, `other` |
| Ödeme yöntemi | `payments.method` | `cash`, `card`, `transfer` |
| Ödeme durumu | `payments.status` | `completed`, `voided` |
| Giriş yöntemi | `gym_visits.method` | `qr`, `manual` |
| Uzmanlık alanı | `trainer_profiles.specialties` | `fat_loss`, `muscle_gain`, `strength`, `functional`, `cardio`, `mobility`, `rehabilitation`, `sport_specific` |
| İlişki durumu | `trainer_clients.status` | `active`, `ended` |
| İlişkinin kaynağı | `trainer_clients.source` | `appointment`, `assigned` |
| Randevu durumu | `appointments.status` | `pending`, `approved`, `rejected`, `cancelled`, `completed`, `no_show` |
| Kas grubu | `exercises.muscleGroup` | `chest`, `back`, `shoulders`, `arms`, `legs`, `core`, `cardio`, `full_body` |
| Ekipman | `exercises.equipment` | `barbell`, `dumbbell`, `machine`, `cable`, `bodyweight`, `other` |
| Zorluk | `exercises.difficulty` | `beginner`, `intermediate`, `advanced` |
| Program hedefi | `workout_programs.goal` | `fat_loss`, `muscle_gain`, `strength`, `endurance`, `general_fitness` |
| Program durumu | `workout_programs.status` | `draft`, `active`, `archived` |
| Takviye kategorisi | `supplements.category` | `protein`, `creatine`, `amino_acid`, `vitamin_mineral`, `pre_workout`, `omega`, `other` |
| Kullanım zamanı | `supplement_plans.items.timing` | `morning`, `pre_workout`, `post_workout`, `with_meal`, `evening` |
| Plan durumu | `supplement_plans.status` | `active`, `archived` |
| Bildirim türü | `notifications.type` | `gym_application_result`, `membership_granted`, `membership_frozen`, `membership_cancelled`, `membership_expiring`, `trainer_assigned`, `appointment_requested`, `appointment_approved`, `appointment_rejected`, `appointment_cancelled`, `program_assigned`, `supplement_plan_assigned`, `review_received`, `system` |
| Hedef kitle | `announcements.audience` | `all`, `members`, `trainers` |
| İşlem türü | `audit_logs.action` | `user.role_changed`, `user.deactivated`, `user.activated`, `role.permissions_updated`, `gym.approved`, `gym.rejected`, `gym.suspended`, `gym.reactivated`, `trainer.assigned`, `trainer.removed`, `membership.created`, `membership.frozen`, `membership.resumed`, `membership.cancelled`, `payment.voided` |

Randevu durum geçişleri:

```mermaid
stateDiagram-v2
    [*] --> pending: üye talep eder
    pending --> approved: antrenör onaylar
    pending --> rejected: antrenör reddeder
    pending --> cancelled: üye iptal eder
    approved --> cancelled: üye, antrenör ya da salon yöneticisi iptal eder
    approved --> completed: antrenör işaretler
    approved --> no_show: antrenör işaretler
```

Üyelik durum geçişleri:

```mermaid
stateDiagram-v2
    [*] --> active: salon yöneticisi üyelik verir
    active --> frozen: dondurulur
    frozen --> active: yeniden başlatılır, bitiş ileri alınır
    active --> expired: bitiş tarihi geçer
    active --> cancelled: iptal edilir
    frozen --> cancelled: iptal edilir
```

## 6. Veri bütünlüğü kuralları

| Kural | Uygulandığı yer |
|---|---|
| `users` kaydının kimliği Authentication `uid`'sine eşittir | Security Rules |
| Yeni kullanıcı `member` rolüyle, salonsuz ve etkin olarak oluşturulur | Security Rules |
| Kimse kendi rolünü ya da etkinlik durumunu değiştiremez | Security Rules |
| Salona ait kayıt yalnızca o salonda yetkili kullanıcı tarafından yazılır | Security Rules |
| Bir kaydın `gymId`, `memberId`, `trainerId` alanları sonradan değiştirilemez | Security Rules |
| Kullanıcı başına tek salon başvurusu | Kayıt kimliği |
| Antrenör başına tek profil; antrenör–üye çifti başına tek ilişki kaydı | Kayıt kimliği |
| Aynı antrenörün aynı saatine tek randevu | Kayıt kimliği ve Security Rules (`appointment_slots`) |
| Randevu başına tek değerlendirme; yalnızca tamamlanmış randevuya ve o randevunun üyesi tarafından | Kayıt kimliği ve Security Rules |
| Geçerli üyeliği olmayan üye için giriş kaydı ve randevu oluşturulamaz | Security Rules (üyelik kaydı okunur) |
| Randevu durumu yalnızca Bölüm 5'teki geçişlerle ve yetkili tarafça değişir | Security Rules |
| Ödeme kaydı silinemez, tutarı değişmez; yalnızca iptal edilir | Security Rules |
| İşlem kaydı değiştirilemez ve silinemez | Security Rules |
| Puan 1–5 arasındadır; tutar ve süre sıfırdan büyüktür | Security Rules ve form doğrulaması |
| Bir üyenin tarihleri çakışan iki üyeliği olamaz | Uygulama (üyelik verilmeden önce sorgulanır) |
| Bir üyenin tek etkin programı ve tek etkin takviye planı olur | Uygulama (yenisi yayınlanırken eskisi aynı toplu yazmada arşivlenir) |
| İçerideki üyeye ikinci açık giriş kaydı açılamaz | Uygulama (giriş öncesi açık kayıt sorgulanır) |
| `gyms.currentOccupancy` açık giriş kaydı sayısına eşittir | Uygulama (giriş ve çıkışla aynı toplu yazmada artırılır ya da azaltılır; giriş-çıkış ekranı açıldığında gerçek sayıyla karşılaştırılıp düzeltilir) |

"Uygulama" yazan kurallar Security Rules'ta uygulanamaz, çünkü kurallar koleksiyon üzerinde sorgu çalıştıramaz. Bu kurallar repository katmanında uygulanır ve testleri yazılır.

## 7. Dizinler

Tek alanlı dizinleri Firestore kendisi oluşturur. Aşağıdaki bileşik dizinler `firestore.indexes.json` dosyasında tanımlanır. Liste başlangıç listesidir; geliştirme sırasında yeni bir sorgu dizin isterse hem dosyaya hem bu tabloya eklenir.

| Koleksiyon | Alanlar | Kullanan sorgu |
|---|---|---|
| `users` | `gymId`, `role`, `fullNameLower` | Salonun üyeleri ve antrenörleri, ada göre |
| `users` | `role`, `fullNameLower` | Platform kullanıcı listesi, role göre |
| `gyms` | `status`, `city`, `nameLower` | Salon listesi, şehre göre |
| `gyms` | `status`, `nameLower` | Salon listesi, şehir süzgeci olmadan ada göre |
| `gym_applications` | `status`, `createdAt` ↓ | Başvurular, duruma göre |
| `memberships` | `gymId`, `status`, `endDate` | Yakında bitecek ve süresi dolmuş üyelikler |
| `memberships` | `memberId`, `startDate` ↓ | Üyenin üyelik geçmişi |
| `memberships` | `gymId`, `createdAt` ↓ | Rapor: seçilen aralıkta verilen üyelikler |
| `payments` | `gymId`, `paidAt` ↓ | Salon ödemeleri ve gelir raporu |
| `payments` | `memberId`, `paidAt` ↓ | Üyenin ödemeleri |
| `gym_visits` | `gymId`, `checkInAt` ↓ | Günün giriş listesi ve giriş raporu |
| `gym_visits` | `gymId`, `checkOutAt`, `checkInAt` ↓ | İçerideki üyeler |
| `gym_visits` | `memberId`, `checkInAt` ↓ | Üyenin giriş geçmişi |
| `trainer_profiles` | `gymId`, `isActive`, `fullNameLower` | Salonun antrenörleri |
| `trainer_availability` | `trainerId`, `weekday`, `startTime` | Antrenörün müsaitliği |
| `trainer_clients` | `trainerId`, `status`, `memberName` | Antrenörün öğrencileri |
| `appointments` | `trainerId`, `startAt` | Antrenörün randevuları |
| `appointments` | `trainerId`, `status`, `startAt` | Bekleyen talepler |
| `appointments` | `memberId`, `startAt` ↓ | Üyenin randevuları |
| `appointments` | `gymId`, `startAt` | Salonun randevuları ve randevu raporu |
| `appointments` | `gymId`, `trainerId`, `startAt` | Antrenörün yaklaşan randevuları (antrenörlükten çıkarma denetimi) |
| `appointment_slots` | `gymId`, `trainerId`, `startAt` | Bir antrenörün bir gündeki dolu saatleri (sorgu salonu da belirtir; Security Rules bunu ister) |
| `trainer_reviews` | `trainerId`, `createdAt` ↓ | Antrenörün yorumları |
| `exercises` | `gymId`, `isActive`, `muscleGroup`, `nameLower` | Katalog, kas grubuna göre |
| `workout_programs` | `memberId`, `status`, `startDate` ↓ | Üyenin programları |
| `program_exercises` | `programId`, `dayNumber`, `orderIndex` | Programın içeriği |
| `workout_logs` | `memberId`, `performedAt` ↓ | Antrenman kayıtları |
| `supplements` | `gymId`, `isActive`, `category`, `nameLower` | Katalog, kategoriye göre |
| `supplement_plans` | `memberId`, `status`, `startDate` ↓ | Üyenin planları |
| `body_measurements` | `memberId`, `measuredAt` ↓ | Ölçüm geçmişi |
| `notifications` | `userId`, `createdAt` ↓ | Bildirim listesi |
| `notifications` | `userId`, `isRead` | Okunmamış bildirim sayısı |
| `announcements` | `gymId`, `isPinned` ↓, `publishedAt` ↓ | Duyuru listesi |
| `audit_logs` | `action`, `createdAt` ↓ | İşlem kayıtları, türe göre |

## 8. Başlangıç verisi

| Veri | Kaynak | Nasıl yüklenir |
|---|---|---|
| Dört rol ve varsayılan yetkileri | `assets/seed/roles.json` (`06`, Bölüm 4.2 ile aynı) | İlk platform yöneticisi girişinde `roles` boşsa "Varsayılan rolleri yükle" işlemiyle |
| Ortak egzersiz kataloğu (yaklaşık 40 kayıt) | `assets/seed/exercises.json` | Katalog ekranında platform yöneticisinin "Örnek kataloğu yükle" işlemiyle |
| Ortak takviye kataloğu (yaklaşık 12 kayıt) | `assets/seed/supplements.json` | Aynı işlemle |
| Test hesapları (her rolden en az bir tane) | Uygulamadan kayıt olunarak | `prompts/` altındaki test dokümanında listelenir |

İlk platform yöneticisinin nasıl oluşturulduğu: `06`, Bölüm 8.

## 9. Bilinen sınırlar

- Firestore tam metin araması yapmaz; arama yalnızca adın başından eşleşir.
- Kopyalanan adlar, ad değiştiğinde eski kayıtlarda güncellenmez.
- `memberships.status` alanı süre dolduğunda kendiliğinden `expired` olmaz; salon yöneticisi uygulamayı açtığında toplu olarak güncellenir. Bu yüzden hiçbir ekran ve kural yalnızca `status` alanına güvenmez, `endDate` ile birlikte değerlendirir (FR-MBR-13).
- İşlem kayıtlarını ve bildirimleri istemci yazar; değiştirilmiş bir istemci bu kayıtları atlayabilir. Asıl işlemin kendisi her durumda Security Rules ile korunur.
