# 02 – Fonksiyonel Gereksinimler

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı doküman** | `01-project-overview.md` |

Bu doküman uygulamanın ne yapması gerektiğini numaralı gereksinimler hâlinde tanımlar. Her gereksinim bir modüle, bir veya daha fazla role ve bir önceliğe bağlıdır. Modül dokümanları, prompt dokümanları ve testler bu numaralara atıf yapar.

## 1. Okuma kılavuzu

- **Numara:** `FR-<MODÜL>-nn`. Modül kodları `01`, Bölüm 6'dadır.
- **Rol kısaltmaları:** PY = platform yöneticisi, SY = salon yöneticisi, AN = antrenör, ÜY = üye, Hepsi = oturum açmış her kullanıcı.
- **Öncelik:** Ö1 = çekirdek, Ö2 = ikinci öncelik (`01`, Bölüm 10). Teslimde (2 Ocak 2027) ikinci öncelikli gereksinimlerin durumu öncelik sütununa yazılmıştır: "Ö2 – yapılmadı" uygulanmamış, "Ö2 – yapıldı" uygulanmış gereksinimdir. Ayrıntı: `test-report.md` Bölüm 7.2, `traceability.md`.
- **Ekran:** Gereksinimin karşılandığı ekran numarası (`05`, Bölüm 8).

## 2. Rollerin işleri

Her rolün uygulamada yaptığı işler. Hiçbir rol "boş" değildir; her birinin kendi ana sayfası, menüsü ve ekranları vardır.

### 2.1 Platform yöneticisi

- Salon başvurularını inceler, onaylar ya da nedenini yazarak reddeder.
- Salonları listeler, askıya alır, yeniden açar.
- Tüm kullanıcıları arar ve filtreler; rol değiştirir, hesabı pasifleştirir.
- Rollerin yetkilerini görüntüler ve düzenler.
- Tüm salonların kullandığı ortak egzersiz ve takviye kataloğunu yönetir.
- Sistem duyurusu yayınlar.
- Sistem istatistiklerini ve işlem kayıtlarını izler.

### 2.2 Salon yöneticisi

- Salonunun profilini, tema rengini, çalışma saatlerini, kurallarını ve açık modüllerini ayarlar.
- Üyelik paketlerini tanımlar.
- Salona katılan kullanıcılara üyelik verir; üyelikleri yeniler, dondurur, iptal eder.
- Ödemeleri kaydeder, hatalı ödemeyi iptal eder.
- QR okutarak ya da elle giriş-çıkış kaydı yapar; içerideki üyeleri görür.
- Süresi azalan ve biten üyelikleri takip eder, üyeye hatırlatma gönderir.
- Salonundaki bir kullanıcıyı antrenör yapar, antrenörlükten çıkarır, antrenöre öğrenci atar.
- Salon duyurusu yayınlar.
- Salona özel egzersiz ve takviye ekler.
- Gelir, üyelik, giriş ve randevu raporlarını görür.

### 2.3 Antrenör

- Tanıtım yazısını, uzmanlık alanlarını ve yeni öğrenci kabul durumunu düzenler.
- Haftalık müsaitlik saatlerini tanımlar.
- Randevu taleplerini onaylar ya da reddeder; dersi "tamamlandı" ya da "gelmedi" olarak işaretler.
- Öğrencilerini listeler; her öğrencinin programını, takviye planını, ölçümlerini ve antrenman kayıtlarını görür.
- Öğrencisine antrenman programı hazırlar, yayınlar, arşivler.
- Öğrencisine takviye planı hazırlar.
- Öğrencisinin ölçümlerini girer, gelişimini grafikte izler.
- Salona özel egzersiz ve takviye ekler.

### 2.4 Üye

- Kayıt olur, salon arar, bir salona katılır.
- İsterse kendi salonu için salon başvurusu yapar.
- Üyeliğini, kalan gününü, geçmiş üyeliklerini ve ödemelerini görür.
- QR kodunu gösterir; giriş-çıkış geçmişine ve salonun anlık doluluğuna bakar.
- Antrenör arar, profilini ve yorumlarını görür, boş saatten randevu ister, randevusunu iptal eder.
- Antrenman programını gün gün görür, yaptığı antrenmanı kaydeder.
- Takviye planını görür.
- Ölçümlerini ekler, geçmişini ve grafiğini görür.
- Tamamlanan dersten sonra antrenörünü değerlendirir.
- Bildirimlerini ve duyuruları okur.

## 3. Gereksinimler

### 3.1 Kimlik doğrulama (AUTH)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-AUTH-01 | Kullanıcı ad soyad, e-posta ve şifreyle kayıt olur. Kayıtta `users` kaydı `member` rolüyle oluşturulur. | Misafir | Ö1 | S03 |
| FR-AUTH-02 | Kullanıcı e-posta ve şifreyle giriş yapar. | Misafir | Ö1 | S02 |
| FR-AUTH-03 | Kullanıcı çıkış yapar. | Hepsi | Ö1 | S07 |
| FR-AUTH-04 | Kullanıcı e-posta adresine şifre sıfırlama bağlantısı ister. | Misafir | Ö1 | S04 |
| FR-AUTH-05 | Uygulama açıldığında oturum varsa kullanıcı rolüne uygun ana sayfaya, yoksa giriş ekranına yönlendirilir. | Hepsi | Ö1 | S01 |
| FR-AUTH-06 | Oturumu olmayan kullanıcı korumalı ekranlara erişemez; giriş ekranına yönlendirilir. | Misafir | Ö1 | — |
| FR-AUTH-07 | Pasifleştirilmiş hesap uygulamayı kullanamaz; oturumu kapatılır ve nedeni gösterilir. | Hepsi | Ö1 | S02 |
| FR-AUTH-08 | Kullanıcı mevcut şifresini doğrulayarak şifresini değiştirir. | Hepsi | Ö2 – yapılmadı | S07 |

### 3.2 Kullanıcı ve rol yönetimi (USR)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-USR-01 | Kullanıcı profilini görür ve düzenler: ad soyad, telefon, doğum tarihi, cinsiyet, boy. | Hepsi | Ö1 | S05 |
| FR-USR-02 | Platform yöneticisi tüm kullanıcıları listeler, ada göre arar, role göre filtreler. | PY | Ö1 | S41 |
| FR-USR-03 | Platform yöneticisi bir kullanıcının rolünü değiştirir. Kendi rolünü değiştiremez. | PY | Ö1 | S41 |
| FR-USR-04 | Platform yöneticisi bir hesabı pasifleştirir ya da yeniden etkinleştirir. Kendi hesabını pasifleştiremez. | PY | Ö1 | S41 |
| FR-USR-05 | Salon yöneticisi kendi salonundaki bir üyeyi antrenör yapar ya da antrenörü üyeliğe döndürür. | SY | Ö1 | S33, S36 |
| FR-USR-06 | Platform yöneticisi her rolün yetkilerini görüntüler ve açıp kapatır. Platform yöneticisi rolünün yetkileri değiştirilemez. | PY | Ö1 | S42 |
| FR-USR-07 | Kullanıcının göreceği menü, ekran ve işlem düğmeleri rolünün yetkilerine göre belirlenir. Yetki değişikliği kullanıcıya yeniden giriş gerektirmeden yansır. | Hepsi | Ö1 | — |
| FR-USR-08 | Kritik işlemler (rol değişikliği, salon onayı, üyelik iptali, ödeme iptali, yetki değişikliği) işlem kaydına yazılır. | PY, SY | Ö1 | — |
| FR-USR-09 | Platform yöneticisi işlem kayıtlarını listeler ve işlem türüne göre filtreler. | PY | Ö2 – yapılmadı | S43 |

### 3.3 Salon yönetimi (GYM)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-GYM-01 | Kullanıcı salon başvurusu yapar: salon adı, şehir, adres, telefon, açıklama. | ÜY | Ö1 | S13 |
| FR-GYM-02 | Kullanıcı başvurusunun durumunu görür; reddedildiyse nedenini görür ve yeniden başvurabilir. | ÜY | Ö1 | S13 |
| FR-GYM-03 | Platform yöneticisi başvuruları duruma göre listeler, ayrıntısını görür, onaylar ya da nedenini yazarak reddeder. | PY | Ö1 | S39 |
| FR-GYM-04 | Başvuru onaylanınca tek işlemde salon kaydı oluşur, başvuran kullanıcı o salonun yöneticisi olur ve kendisine bildirim gider. | PY | Ö1 | S39 |
| FR-GYM-05 | Platform yöneticisi salonları listeler, arar, askıya alır ve yeniden açar. | PY | Ö1 | S40 |
| FR-GYM-06 | Salon yöneticisi salon profilini düzenler: ad, açıklama, şehir, adres, telefon, çalışma saatleri. | SY | Ö1 | S30 |
| FR-GYM-07 | Salon yöneticisi tema rengini hazır renkler arasından seçer. Salonun tüm kullanıcıları uygulamayı bu renkte görür. | SY | Ö1 | S30 |
| FR-GYM-08 | Salon yöneticisi salon kurallarını ayarlar: kapasite, dondurma hakkı (gün), randevu iptal süresi (saat), ders süresi (dakika). | SY | Ö1 | S30 |
| FR-GYM-09 | Salon yöneticisi PT randevu ve takviye modüllerini açıp kapatır. Kapalı modül salonun kullanıcılarının menüsünde görünmez. | SY | Ö2 – yapılmadı | S30 |
| FR-GYM-10 | Kullanıcı etkin salonları listeler, ada göre arar, şehre göre filtreler. | ÜY | Ö1 | S11 |
| FR-GYM-11 | Kullanıcı bir salonun profilini, çalışma saatlerini ve paketlerini görür. | ÜY | Ö1 | S12 |
| FR-GYM-12 | Salonu olmayan kullanıcı bir salona katılır. | ÜY | Ö1 | S12 |
| FR-GYM-13 | Üye salonundan ayrılır. Etkin üyeliği ya da yaklaşan randevusu varsa ayrılamaz. | ÜY | Ö2 – yapılmadı | S05 |
| FR-GYM-14 | Askıya alınan salon listede görünmez; o salonda yeni üyelik, giriş ve randevu oluşturulamaz. | Hepsi | Ö2 – yapıldı | — |

### 3.4 Üyelik ve ödeme (MBR)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-MBR-01 | Salon yöneticisi üyelik paketi ekler, düzenler, pasifleştirir: ad, açıklama, süre (gün), fiyat. | SY | Ö1 | S31 |
| FR-MBR-02 | Salon yöneticisi salonundaki üyeleri listeler, ada göre arar, üyelik durumuna göre filtreler: etkin, dondurulmuş, süresi dolmuş, üyeliği olmayan. | SY | Ö1 | S32 |
| FR-MBR-03 | Salon yöneticisi bir üyeye üyelik verir: paket ve başlangıç tarihi seçer, bitiş tarihi otomatik hesaplanır. | SY | Ö1 | S34 |
| FR-MBR-04 | Üyelik verilirken ödeme aynı formda kaydedilir: tutar, ödeme yöntemi, not. | SY | Ö1 | S34 |
| FR-MBR-05 | Salon yöneticisi üyeliği yeniler; yeni üyelik mevcut üyeliğin bitişinden başlar. | SY | Ö1 | S34 |
| FR-MBR-06 | Salon yöneticisi üyeliği dondurur ve yeniden başlatır. Dondurulan gün sayısı bitiş tarihine eklenir; salonun dondurma hakkı aşılamaz. | SY | Ö1 | S33 |
| FR-MBR-07 | Salon yöneticisi üyeliği nedenini yazarak iptal eder. | SY | Ö1 | S33 |
| FR-MBR-08 | Salon yöneticisi üyelikten bağımsız ödeme kaydeder (örneğin PT ücreti) ve hatalı ödemeyi nedenini yazarak iptal eder. Ödeme kaydı silinemez. | SY | Ö1 | S33 |
| FR-MBR-09 | Üye etkin üyeliğini görür: paket, başlangıç, bitiş, kalan gün, durum. | ÜY | Ö1 | S14 |
| FR-MBR-10 | Üye geçmiş üyeliklerini ve ödemelerini görür. | ÜY | Ö1 | S14 |
| FR-MBR-11 | Salon yöneticisi 7 gün içinde bitecek ve süresi dolmuş üyelikleri listeler. | SY | Ö1 | S29, S32 |
| FR-MBR-12 | Salon yöneticisi üyeliği bitmek üzere olan üyeye hatırlatma bildirimi gönderir. | SY | Ö1 | S32, S33 |
| FR-MBR-13 | Bitiş tarihi geçen üyelik süresi dolmuş sayılır; durum alanı güncellenmemiş olsa bile hiçbir ekran ve kural onu etkin kabul etmez. | Hepsi | Ö1 | — |

### 3.5 Giriş-çıkış (VIS)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-VIS-01 | Üye kendine ait QR kodu ekranda gösterir. | ÜY | Ö1 | S15 |
| FR-VIS-02 | Salon yöneticisi QR kodu okutur. Üyenin geçerli üyeliği varsa giriş kaydı oluşur. | SY | Ö1 | S35 |
| FR-VIS-03 | Üyelik geçerli değilse giriş reddedilir ve nedeni gösterilir: üyelik yok, süresi dolmuş, dondurulmuş, başka salonun üyesi. | SY | Ö1 | S35 |
| FR-VIS-04 | İçerideki üyenin QR kodu yeniden okutulunca çıkış kaydedilir. | SY | Ö1 | S35 |
| FR-VIS-05 | Salon yöneticisi üyeyi adıyla arayarak elle giriş ya da çıkış kaydı yapar. | SY | Ö1 | S35 |
| FR-VIS-06 | Salon yöneticisi o an içerideki üyeleri ve günün giriş-çıkış listesini görür. | SY | Ö1 | S35 |
| FR-VIS-07 | Üye salonunun anlık doluluğunu görür: içerideki kişi sayısı ve kapasite. | ÜY | Ö1 | S10 |
| FR-VIS-08 | Üye kendi giriş-çıkış geçmişini görür. | ÜY | Ö1 | S15 |
| FR-VIS-09 | Salon kapasitesi dolduğunda giriş sırasında uyarı gösterilir; giriş engellenmez. | SY | Ö2 – yapılmadı | S35 |
| FR-VIS-10 | Çıkışı yapılmadan 12 saati geçen giriş kayıtları otomatik kapatılır. | SY | Ö2 – yapılmadı | S35 |

### 3.6 Antrenör ve randevu (APT)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-APT-01 | Antrenör profilini düzenler: tanıtım yazısı, uzmanlık alanları, deneyim yılı, yeni öğrenci kabul durumu. | AN | Ö1 | S05 |
| FR-APT-02 | Antrenör haftalık müsaitlik aralıklarını ekler, düzenler, siler: gün, başlangıç ve bitiş saati. | AN | Ö1 | S23 |
| FR-APT-03 | Üye salonundaki antrenörleri listeler, ada göre arar, uzmanlık alanına göre filtreler. | ÜY | Ö1 | S16 |
| FR-APT-04 | Üye antrenörün profilini, puan ortalamasını ve yorumlarını görür. | ÜY | Ö1 | S17 |
| FR-APT-05 | Üye seçtiği gün için antrenörün boş saatlerini görür. Boş saatler müsaitlik aralıklarından, salonun ders süresine göre üretilir; dolu ve geçmiş saatler gösterilmez. | ÜY | Ö1 | S17 |
| FR-APT-06 | Üye boş bir saat için randevu talebi oluşturur. Etkin üyeliği olmayan üye talep oluşturamaz. | ÜY | Ö1 | S17 |
| FR-APT-07 | Aynı antrenörün aynı saatine ikinci randevu oluşturulamaz; bu kural backend'de de uygulanır. | ÜY | Ö1 | — |
| FR-APT-08 | Antrenör randevu talebini onaylar ya da reddeder. | AN | Ö1 | S24 |
| FR-APT-09 | Üye bekleyen ya da onaylı randevusunu iptal eder. Salonun iptal süresinden az zaman kaldıysa iptal edemez. | ÜY | Ö1 | S18 |
| FR-APT-10 | Antrenör onaylı randevuyu iptal eder ya da ders saatinden sonra "tamamlandı" veya "gelmedi" olarak işaretler. | AN | Ö1 | S24 |
| FR-APT-11 | Bir üyenin randevusu ilk kez onaylandığında üye o antrenörün öğrencisi olur. | AN | Ö1 | S24 |
| FR-APT-12 | Salon yöneticisi bir antrenöre öğrenci atar ve öğrenci ilişkisini sonlandırır. | SY | Ö1 | S36 |
| FR-APT-13 | Üye ve antrenör randevularını yaklaşan ve geçmiş olarak listeler. | ÜY, AN | Ö1 | S18, S24 |
| FR-APT-14 | Üye tamamlanan randevu için antrenörü 1–5 arası puanlar ve yorum yazar. Her randevu için tek değerlendirme yapılabilir. | ÜY | Ö2 – yapılmadı | S18 |
| FR-APT-15 | Salon yöneticisi salonundaki randevuları görür ve iptal edebilir. | SY | Ö2 – yapılmadı | S36 |
| FR-APT-16 | Antrenör etkin öğrencilerini listeler, ada göre arar ve öğrencinin ayrıntı ekranını açar. | AN | Ö1 | S25, S26 |

### 3.7 Antrenman (WRK)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-WRK-01 | Kullanıcı egzersiz kataloğunu listeler, ada göre arar, kas grubuna göre filtreler. Katalog ortak egzersizleri ve kullanıcının salonuna özel egzersizleri içerir. | AN, SY, PY | Ö1 | S09 |
| FR-WRK-02 | Platform yöneticisi ortak egzersizleri; salon yöneticisi ve antrenör kendi salonuna özel egzersizleri ekler, düzenler, pasifleştirir. | PY, SY, AN | Ö1 | S09 |
| FR-WRK-03 | Antrenör öğrencisi için program oluşturur: başlık, hedef, açıklama, haftalık gün sayısı, başlangıç ve bitiş tarihi. | AN | Ö1 | S27 |
| FR-WRK-04 | Antrenör programa gün ekler ve her güne katalogdan egzersiz ekler: set, tekrar, dinlenme süresi, ağırlık, not. Egzersizleri sıralar ve siler. | AN | Ö1 | S27 |
| FR-WRK-05 | Antrenör taslak programı yayınlar ve programı arşivler. Bir üyenin aynı anda tek etkin programı olur; yeni program yayınlanınca eskisi arşivlenir. | AN | Ö1 | S27 |
| FR-WRK-06 | Üye etkin programını gün gün, egzersizleriyle görür. Taslak programı göremez. | ÜY | Ö1 | S19 |
| FR-WRK-07 | Üye bir günün antrenmanını tamamladı olarak kaydeder: süre, zorluk, not. | ÜY | Ö2 – yapılmadı | S19 |
| FR-WRK-08 | Antrenör öğrencisinin antrenman kayıtlarını görür. | AN | Ö2 – yapılmadı | S26 |
| FR-WRK-09 | Üye arşivlenmiş programlarını görür. | ÜY | Ö2 – yapılmadı | S19 |

### 3.8 Takviye (SUP)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-SUP-01 | Kullanıcı takviye kataloğunu listeler, arar, kategoriye göre filtreler. | AN, SY, PY | Ö1 | S09 |
| FR-SUP-02 | Platform yöneticisi ortak takviyeleri; salon yöneticisi ve antrenör salona özel takviyeleri ekler, düzenler, pasifleştirir. | PY, SY, AN | Ö1 | S09 |
| FR-SUP-03 | Antrenör öğrencisi için takviye planı hazırlar: başlık, tarih aralığı, genel not ve kalemler. Her kalem bir takviye, doz, kullanım zamanı ve nottan oluşur. | AN | Ö1 | S28 |
| FR-SUP-04 | Antrenör planı günceller ve arşivler. Bir üyenin aynı anda tek etkin takviye planı olur. | AN | Ö1 | S28 |
| FR-SUP-05 | Üye etkin takviye planını görür. | ÜY | Ö1 | S20 |
| FR-SUP-06 | Takviye planı ekranlarında "Takviye kullanmadan önce hekiminize danışın" uyarısı ve varsa takviyenin kendi uyarı metni gösterilir. | ÜY, AN | Ö1 | S20, S28 |

### 3.9 Vücut ölçümü (MSR)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-MSR-01 | Üye kendi ölçümünü ekler: tarih, kilo ve isteğe bağlı olarak yağ oranı, kas kütlesi, göğüs, bel, kalça, kol, bacak çevresi, not. | ÜY | Ö1 | S21 |
| FR-MSR-02 | Antrenör öğrencisi için ölçüm ekler. | AN | Ö1 | S26 |
| FR-MSR-03 | Üye ölçüm geçmişini tarihe göre sıralı görür; antrenör öğrencisinin ölçüm geçmişini görür. | ÜY, AN | Ö1 | S21, S26 |
| FR-MSR-04 | Ölçümler seçilen metriğe göre çizgi grafikte gösterilir. | ÜY, AN | Ö1 | S21, S26 |
| FR-MSR-05 | Ölçümü ekleyen kişi onu düzenler ve siler. | ÜY, AN | Ö1 | S21, S26 |
| FR-MSR-06 | İlk ve son ölçüm arasındaki fark özet olarak gösterilir. | ÜY, AN | Ö2 – yapılmadı | S21, S26 |
| FR-MSR-07 | Salon yöneticisi üyelerin ölçümlerini göremez; ölçümler yalnızca üye ile antrenörü arasındadır. | — | Ö1 | — |

### 3.10 Bildirim ve duyuru (NTF)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-NTF-01 | Aşağıdaki olaylarda ilgili kullanıcıya uygulama içi bildirim oluşturulur: salon başvurusu sonucu, üyelik verilmesi/dondurulması/iptali, üyelik hatırlatması, antrenör yapılma, randevu talebi/onayı/reddi/iptali, program ya da takviye planı atanması. | Hepsi | Ö1 | — |
| FR-NTF-02 | Kullanıcı bildirimlerini yeniden eskiye listeler; okunmamış bildirim sayısı ana sayfada rozet olarak görünür. | Hepsi | Ö1 | S06 |
| FR-NTF-03 | Kullanıcı bildirimi okundu olarak işaretler, tümünü okundu yapar ve bildirimi siler. | Hepsi | Ö1 | S06 |
| FR-NTF-04 | Bildirime dokununca ilgili ekran açılır. | Hepsi | Ö2 – yapılmadı | S06 |
| FR-NTF-05 | Salon yöneticisi salon duyurusu ekler, düzenler, siler: başlık, metin, hedef kitle (herkes, üyeler, antrenörler), sabitleme. | SY | Ö1 | S08 |
| FR-NTF-06 | Kullanıcı salonunun duyurularını ve sistem duyurularını görür; sabitlenenler en üsttedir. | Hepsi | Ö1 | S08 |
| FR-NTF-07 | Platform yöneticisi tüm salonlara görünen sistem duyurusu yayınlar. | PY | Ö2 – yapılmadı | S08 |

### 3.11 Ana sayfa ve raporlama (DSH)

| No | Gereksinim | Rol | Öncelik | Ekran |
|---|---|---|---|---|
| FR-DSH-01 | Her rolün kendi ana sayfası ve alt menüsü vardır. | Hepsi | Ö1 | S10, S22, S29, S38 |
| FR-DSH-02 | Üye ana sayfası: üyelik durumu ve kalan gün, salonun doluluğu, sıradaki randevu, bugünün antrenmanı, son duyuru. Salonu olmayan üyeye salon seçme çağrısı gösterilir. | ÜY | Ö1 | S10 |
| FR-DSH-03 | Antrenör ana sayfası: bugünkü randevular, bekleyen talep sayısı, etkin öğrenci sayısı, puan ortalaması. | AN | Ö1 | S22 |
| FR-DSH-04 | Salon ana sayfası: etkin üye sayısı, içerideki kişi sayısı, bugünkü giriş sayısı, bu ayın geliri, üyelik bekleyen kullanıcılar, yakında bitecek üyelikler. | SY | Ö1 | S29 |
| FR-DSH-05 | Platform ana sayfası: salon sayısı, bekleyen başvuru sayısı, toplam kullanıcı sayısı, role göre kullanıcı dağılımı. | PY | Ö1 | S38 |
| FR-DSH-06 | Salon raporları seçilen tarih aralığı için gösterilir: gelir, yeni üyelik sayısı, günlük giriş sayısı, antrenör başına randevu sayısı. | SY | Ö1 | S37 |
| FR-DSH-07 | Raporlardaki zaman serileri grafikle gösterilir. | SY | Ö1 | S37 |

## 4. Fonksiyonel olmayan gereksinimler

| No | Gereksinim |
|---|---|
| NFR-01 | Veri gösteren her ekran üç durumu ele alır: yükleniyor, hata (yeniden dene düğmesiyle) ve boş (ne yapılacağını söyleyen metinle). |
| NFR-02 | Arayüz 360 dp ile 840 dp arası genişliklerde ve yatay-dikey konumda taşma olmadan çalışır. |
| NFR-03 | Her form alanı istemcide doğrulanır; hata mesajı alanın altında Türkçe gösterilir. |
| NFR-04 | Her yetki kuralı Security Rules'ta da uygulanır. Arayüzde gizlenen bir işlem, doğrudan Firestore'a istek atılarak da yapılamaz. |
| NFR-05 | Uzun listeler sayfalanır (sayfa başına 20 kayıt) ya da sorguda sınır kullanılır. |
| NFR-06 | Arayüz metinleri Türkçedir; tarih, saat ve para biçimleri Türkiye'ye göredir. |
| NFR-07 | Dokunma hedefleri en az 48×48 dp'dir; metin ve arka plan kontrastı okunabilir düzeydedir. |
| NFR-08 | İnternet bağlantısı yoksa kullanıcıya anlaşılır bir mesaj gösterilir; uygulama çökmeden bekler. |
| NFR-09 | Geri alınamayan işlemler (iptal, silme, rol değişikliği, askıya alma) onay penceresiyle yapılır. |
| NFR-10 | Birden fazla kaydı etkileyen işlemler tek bir toplu yazma (batch) ile yapılır; ya hepsi gerçekleşir ya hiçbiri. |

## 5. Temel kullanıcı akışları

### 5.1 Salonun sisteme girmesi

1. Kullanıcı kayıt olur (FR-AUTH-01).
2. Salon başvurusu formunu doldurur (FR-GYM-01).
3. Platform yöneticisi başvuruyu onaylar (FR-GYM-03, FR-GYM-04).
4. Kullanıcı bildirim alır; ana sayfası salon ana sayfasına dönüşür (FR-USR-07).
5. Salon yöneticisi tema rengini, kuralları ve paketleri tanımlar (FR-GYM-06–08, FR-MBR-01).

### 5.2 Üyenin salona katılması ve üyelik alması

1. Kullanıcı kayıt olur ve salon listesinden salonunu seçip katılır (FR-GYM-10–12).
2. Salon yöneticisi onu "üyelik bekleyenler" listesinde görür (FR-DSH-04).
3. Paket seçip üyelik verir, ödemeyi kaydeder (FR-MBR-03, FR-MBR-04).
4. Üye bildirim alır; ana sayfasında kalan günü görür (FR-NTF-01, FR-DSH-02).

### 5.3 Salona giriş ve çıkış

1. Üye QR kodunu açar (FR-VIS-01).
2. Salon yöneticisi kodu okutur; uygulama üyeliği kontrol eder (FR-VIS-02, FR-VIS-03).
3. Geçerliyse giriş kaydedilir, doluluk bir artar (FR-VIS-07).
4. Çıkışta kod yeniden okutulur; çıkış kaydedilir, doluluk bir azalır (FR-VIS-04).

### 5.4 Antrenör atama ve randevu

1. Salon yöneticisi bir üyeyi antrenör yapar (FR-USR-05).
2. Antrenör profilini ve müsaitliğini tanımlar (FR-APT-01, FR-APT-02).
3. Üye antrenörü seçer, boş saatten randevu ister (FR-APT-03–06).
4. Antrenör talebi onaylar; üye onun öğrencisi olur (FR-APT-08, FR-APT-11).
5. Ders saatinden sonra antrenör randevuyu tamamlandı olarak işaretler (FR-APT-10).
6. Üye antrenörü değerlendirir (FR-APT-14).

### 5.5 Program, takviye ve ölçüm

1. Antrenör öğrencisinin ilk ölçümünü girer (FR-MSR-02).
2. Program hazırlar, gün ve egzersiz ekler, yayınlar (FR-WRK-03–05).
3. Takviye planı hazırlar (FR-SUP-03).
4. Üye programını ve planını görür, antrenmanını kaydeder (FR-WRK-06, FR-WRK-07, FR-SUP-05).
5. Sonraki ölçümlerle gelişim grafikte izlenir (FR-MSR-04).

### 5.6 Yetki değişikliği

1. Platform yöneticisi bir rolün bir yetkisini kapatır (FR-USR-06).
2. O roldeki kullanıcıların ilgili menüsü ve düğmesi kaybolur (FR-USR-07).
3. Kullanıcı aynı işlemi doğrudan yapmaya çalışsa bile Security Rules reddeder (NFR-04).
