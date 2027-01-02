# İzlenebilirlik

| | |
|---|---|
| **Doküman sürümü** | 1.0 |
| **Son güncelleme** | 2027-01-02 |
| **Dayandığı dokümanlar** | `02`, `05` Bölüm 8, `prompts/README.md` Bölüm 5, `prompts/01` – `14` |

Bu doküman `docs/02`'deki her gereksinimi (FR) onu karşılayan ekrana, prompta, koda ve kabul kriterlerine bağlar. Zincir şöyledir: gereksinim → prompt (`P-x.y`) → kod dosyası (ilk satırında prompt numarası yazar) → test (adı kabul kriterinin koduyla başlar).

Nasıl okunur:

- **Ekran:** `docs/02`'de gereksinimin karşısında yazan ekran numarası (`05`, Bölüm 8).
- **Prompt:** Gereksinimi metninde açıkça anan promptlar. Hiçbir prompt gereksinimi adıyla anmıyorsa, gereksinimi karşılayan kümenin birinci öncelikli promptları yazılmıştır.
- **Kod ve kabul kriterleri:** Küme düzeyinde verilmiştir (Bölüm 2); bir kümenin kabul kriterleri o kümenin bütün gereksinimlerini birlikte doğrular. Her kriterin testi ve durumu `test-report.md` Bölüm 2'dedir.
- **Durum:** "Yapıldı" birinci öncelikli ve uygulanmış; "Yapılmadı (Ö2)" ikinci öncelikli ve uygulanmamış; "Kısmen" bir bölümü uygulanmış gereksinimdir. "Yapıldı" yazan gereksinimlerin doğrulaması kümenin kabul kriterlerine dayanır; uygulamada elle denenmesi öğrencidedir.

## 1. Gereksinimler

### Kimlik doğrulama (AUTH)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-AUTH-01 | Kullanıcı ad soyad, e-posta ve şifreyle kayıt olur. Kayıtta `users` kaydı `member` rolüyle oluşturulur. | Ö1 | S03 | 03 | P-3.1 – P-3.6 | Yapıldı |
| FR-AUTH-02 | Kullanıcı e-posta ve şifreyle giriş yapar. | Ö1 | S02 | 03 | P-3.1 – P-3.6 | Yapıldı |
| FR-AUTH-03 | Kullanıcı çıkış yapar. | Ö1 | S07 | 03 | P-3.1 – P-3.6 | Yapıldı |
| FR-AUTH-04 | Kullanıcı e-posta adresine şifre sıfırlama bağlantısı ister. | Ö1 | S04 | 03 | P-3.1 – P-3.6 | Yapıldı |
| FR-AUTH-05 | Uygulama açıldığında oturum varsa kullanıcı rolüne uygun ana sayfaya, yoksa giriş ekranına yönlendirilir. | Ö1 | S01 | 03 | P-3.1 – P-3.6 | Yapıldı |
| FR-AUTH-06 | Oturumu olmayan kullanıcı korumalı ekranlara erişemez; giriş ekranına yönlendirilir. | Ö1 | — | 03 | P-3.1 – P-3.6 | Yapıldı |
| FR-AUTH-07 | Pasifleştirilmiş hesap uygulamayı kullanamaz; oturumu kapatılır ve nedeni gösterilir. | Ö1 | S02 | 03 | P-3.1 – P-3.6 | Yapıldı |
| FR-AUTH-08 | Kullanıcı mevcut şifresini doğrulayarak şifresini değiştirir. | Ö2 | S07 | 03 | P-3.7 | Yapılmadı (Ö2) |

### Kullanıcı ve rol yönetimi (USR)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-USR-01 | Kullanıcı profilini görür ve düzenler: ad soyad, telefon, doğum tarihi, cinsiyet, boy. | Ö1 | S05 | 04 | P-4.1 – P-4.4 | Yapıldı |
| FR-USR-02 | Platform yöneticisi tüm kullanıcıları listeler, ada göre arar, role göre filtreler. | Ö1 | S41 | 04 | P-4.1 – P-4.4 | Yapıldı |
| FR-USR-03 | Platform yöneticisi bir kullanıcının rolünü değiştirir. Kendi rolünü değiştiremez. | Ö1 | S41 | 04 | P-4.1 – P-4.4 | Yapıldı |
| FR-USR-04 | Platform yöneticisi bir hesabı pasifleştirir ya da yeniden etkinleştirir. Kendi hesabını pasifleştiremez. | Ö1 | S41 | 04 | P-4.1 – P-4.4 | Yapıldı |
| FR-USR-05 | Salon yöneticisi kendi salonundaki bir üyeyi antrenör yapar ya da antrenörü üyeliğe döndürür. | Ö1 | S33, S36 | 04 | P-4.1 – P-4.4 | Yapıldı |
| FR-USR-06 | Platform yöneticisi her rolün yetkilerini görüntüler ve açıp kapatır. Platform yöneticisi rolünün yetkileri değiştirilemez. | Ö1 | S42 | 04 | P-4.1 – P-4.4 | Yapıldı |
| FR-USR-07 | Kullanıcının göreceği menü, ekran ve işlem düğmeleri rolünün yetkilerine göre belirlenir. Yetki değişikliği kullanıcıya yeniden giriş gerektirmeden yansır. | Ö1 | — | 03, 04 | P-3.2 | Yapıldı |
| FR-USR-08 | Kritik işlemler (rol değişikliği, salon onayı, üyelik iptali, ödeme iptali, yetki değişikliği) işlem kaydına yazılır. | Ö1 | — | 04 | P-4.1 – P-4.4 | Yapıldı |
| FR-USR-09 | Platform yöneticisi işlem kayıtlarını listeler ve işlem türüne göre filtreler. | Ö2 | S43 | 04 | P-4.5 | Yapılmadı (Ö2) |

### Salon yönetimi (GYM)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-GYM-01 | Kullanıcı salon başvurusu yapar: salon adı, şehir, adres, telefon, açıklama. | Ö1 | S13 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-02 | Kullanıcı başvurusunun durumunu görür; reddedildiyse nedenini görür ve yeniden başvurabilir. | Ö1 | S13 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-03 | Platform yöneticisi başvuruları duruma göre listeler, ayrıntısını görür, onaylar ya da nedenini yazarak reddeder. | Ö1 | S39 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-04 | Başvuru onaylanınca tek işlemde salon kaydı oluşur, başvuran kullanıcı o salonun yöneticisi olur ve kendisine bildirim gider. | Ö1 | S39 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-05 | Platform yöneticisi salonları listeler, arar, askıya alır ve yeniden açar. | Ö1 | S40 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-06 | Salon yöneticisi salon profilini düzenler: ad, açıklama, şehir, adres, telefon, çalışma saatleri. | Ö1 | S30 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-07 | Salon yöneticisi tema rengini hazır renkler arasından seçer. Salonun tüm kullanıcıları uygulamayı bu renkte görür. | Ö1 | S30 | 05 | P-5.4 | Yapıldı |
| FR-GYM-08 | Salon yöneticisi salon kurallarını ayarlar: kapasite, dondurma hakkı (gün), randevu iptal süresi (saat), ders süresi (dakika). | Ö1 | S30 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-09 | Salon yöneticisi PT randevu ve takviye modüllerini açıp kapatır. Kapalı modül salonun kullanıcılarının menüsünde görünmez. | Ö2 | S30 | 05 | P-5.6 (Ö2) | Yapılmadı (Ö2) |
| FR-GYM-10 | Kullanıcı etkin salonları listeler, ada göre arar, şehre göre filtreler. | Ö1 | S11 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-11 | Kullanıcı bir salonun profilini, çalışma saatlerini ve paketlerini görür. | Ö1 | S12 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-12 | Salonu olmayan kullanıcı bir salona katılır. | Ö1 | S12 | 05 | P-5.1 – P-5.5 | Yapıldı |
| FR-GYM-13 | Üye salonundan ayrılır. Etkin üyeliği ya da yaklaşan randevusu varsa ayrılamaz. | Ö2 | S05 | 05 | P-5.6 (Ö2) | Yapılmadı (Ö2) |
| FR-GYM-14 | Askıya alınan salon listede görünmez; o salonda yeni üyelik, giriş ve randevu oluşturulamaz. | Ö2 | — | 05 | P-5.6 (Ö2) | Yapıldı (Ö2): askıdaki salon listede görünmez; yeni üyelik, giriş ve randevu kurallarca reddedilir; ana sayfalarda askı bandı gösterilir |

### Üyelik ve ödeme (MBR)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-MBR-01 | Salon yöneticisi üyelik paketi ekler, düzenler, pasifleştirir: ad, açıklama, süre (gün), fiyat. | Ö1 | S31 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-02 | Salon yöneticisi salonundaki üyeleri listeler, ada göre arar, üyelik durumuna göre filtreler: etkin, dondurulmuş, süresi dolmuş, üyeliği olmayan. | Ö1 | S32 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-03 | Salon yöneticisi bir üyeye üyelik verir: paket ve başlangıç tarihi seçer, bitiş tarihi otomatik hesaplanır. | Ö1 | S34 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-04 | Üyelik verilirken ödeme aynı formda kaydedilir: tutar, ödeme yöntemi, not. | Ö1 | S34 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-05 | Salon yöneticisi üyeliği yeniler; yeni üyelik mevcut üyeliğin bitişinden başlar. | Ö1 | S34 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-06 | Salon yöneticisi üyeliği dondurur ve yeniden başlatır. Dondurulan gün sayısı bitiş tarihine eklenir; salonun dondurma hakkı aşılamaz. | Ö1 | S33 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-07 | Salon yöneticisi üyeliği nedenini yazarak iptal eder. | Ö1 | S33 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-08 | Salon yöneticisi üyelikten bağımsız ödeme kaydeder (örneğin PT ücreti) ve hatalı ödemeyi nedenini yazarak iptal eder. Ödeme kaydı silinemez. | Ö1 | S33 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-09 | Üye etkin üyeliğini görür: paket, başlangıç, bitiş, kalan gün, durum. | Ö1 | S14 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-10 | Üye geçmiş üyeliklerini ve ödemelerini görür. | Ö1 | S14 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-11 | Salon yöneticisi 7 gün içinde bitecek ve süresi dolmuş üyelikleri listeler. | Ö1 | S29, S32 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-12 | Salon yöneticisi üyeliği bitmek üzere olan üyeye hatırlatma bildirimi gönderir. | Ö1 | S32, S33 | 06 | P-6.1 – P-6.7 | Yapıldı |
| FR-MBR-13 | Bitiş tarihi geçen üyelik süresi dolmuş sayılır; durum alanı güncellenmemiş olsa bile hiçbir ekran ve kural onu etkin kabul etmez. | Ö1 | — | 06 | P-6.7 | Yapıldı |

### Giriş-çıkış (VIS)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-VIS-01 | Üye kendine ait QR kodu ekranda gösterir. | Ö1 | S15 | 07 | P-7.1 – P-7.4 | Yapıldı |
| FR-VIS-02 | Salon yöneticisi QR kodu okutur. Üyenin geçerli üyeliği varsa giriş kaydı oluşur. | Ö1 | S35 | 07 | P-7.1 – P-7.4 | Yapıldı |
| FR-VIS-03 | Üyelik geçerli değilse giriş reddedilir ve nedeni gösterilir: üyelik yok, süresi dolmuş, dondurulmuş, başka salonun üyesi. | Ö1 | S35 | 07 | P-7.1 – P-7.4 | Yapıldı |
| FR-VIS-04 | İçerideki üyenin QR kodu yeniden okutulunca çıkış kaydedilir. | Ö1 | S35 | 07 | P-7.1 – P-7.4 | Yapıldı |
| FR-VIS-05 | Salon yöneticisi üyeyi adıyla arayarak elle giriş ya da çıkış kaydı yapar. | Ö1 | S35 | 07 | P-7.1 – P-7.4 | Yapıldı |
| FR-VIS-06 | Salon yöneticisi o an içerideki üyeleri ve günün giriş-çıkış listesini görür. | Ö1 | S35 | 07 | P-7.1 – P-7.4 | Yapıldı |
| FR-VIS-07 | Üye salonunun anlık doluluğunu görür: içerideki kişi sayısı ve kapasite. | Ö1 | S10 | 07 | P-7.1 – P-7.4 | Yapıldı |
| FR-VIS-08 | Üye kendi giriş-çıkış geçmişini görür. | Ö1 | S15 | 07 | P-7.1 – P-7.4 | Yapıldı |
| FR-VIS-09 | Salon kapasitesi dolduğunda giriş sırasında uyarı gösterilir; giriş engellenmez. | Ö2 | S35 | 07 | P-7.5 | Yapılmadı (Ö2) |
| FR-VIS-10 | Çıkışı yapılmadan 12 saati geçen giriş kayıtları otomatik kapatılır. | Ö2 | S35 | 07 | P-7.5 | Yapılmadı (Ö2) |

### Antrenör ve randevu (APT)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-APT-01 | Antrenör profilini düzenler: tanıtım yazısı, uzmanlık alanları, deneyim yılı, yeni öğrenci kabul durumu. | Ö1 | S05 | 08 | P-8.2 | Yapıldı |
| FR-APT-02 | Antrenör haftalık müsaitlik aralıklarını ekler, düzenler, siler: gün, başlangıç ve bitiş saati. | Ö1 | S23 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-03 | Üye salonundaki antrenörleri listeler, ada göre arar, uzmanlık alanına göre filtreler. | Ö1 | S16 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-04 | Üye antrenörün profilini, puan ortalamasını ve yorumlarını görür. | Ö1 | S17 | 08 | P-8.1 – P-8.7 | Kısmen: profil gösterilir; puan ortalaması ve yorumların gösterimi ikinci öncelikli P-8.8'e bırakılmıştı, yapılmadı |
| FR-APT-05 | Üye seçtiği gün için antrenörün boş saatlerini görür. Boş saatler müsaitlik aralıklarından, salonun ders süresine göre üretilir; dolu ve geçmiş saatler gösterilmez. | Ö1 | S17 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-06 | Üye boş bir saat için randevu talebi oluşturur. Etkin üyeliği olmayan üye talep oluşturamaz. | Ö1 | S17 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-07 | Aynı antrenörün aynı saatine ikinci randevu oluşturulamaz; bu kural backend'de de uygulanır. | Ö1 | — | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-08 | Antrenör randevu talebini onaylar ya da reddeder. | Ö1 | S24 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-09 | Üye bekleyen ya da onaylı randevusunu iptal eder. Salonun iptal süresinden az zaman kaldıysa iptal edemez. | Ö1 | S18 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-10 | Antrenör onaylı randevuyu iptal eder ya da ders saatinden sonra "tamamlandı" veya "gelmedi" olarak işaretler. | Ö1 | S24 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-11 | Bir üyenin randevusu ilk kez onaylandığında üye o antrenörün öğrencisi olur. | Ö1 | S24 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-12 | Salon yöneticisi bir antrenöre öğrenci atar ve öğrenci ilişkisini sonlandırır. | Ö1 | S36 | 08 | P-8.7 | Yapıldı |
| FR-APT-13 | Üye ve antrenör randevularını yaklaşan ve geçmiş olarak listeler. | Ö1 | S18, S24 | 08 | P-8.1 – P-8.7 | Yapıldı |
| FR-APT-14 | Üye tamamlanan randevu için antrenörü 1–5 arası puanlar ve yorum yazar. Her randevu için tek değerlendirme yapılabilir. | Ö2 | S18 | 08 | P-8.8 | Yapılmadı (Ö2) |
| FR-APT-15 | Salon yöneticisi salonundaki randevuları görür ve iptal edebilir. | Ö2 | S36 | 08 | P-8.8 (Ö2) | Yapılmadı (Ö2) |
| FR-APT-16 | Antrenör etkin öğrencilerini listeler, ada göre arar ve öğrencinin ayrıntı ekranını açar. | Ö1 | S25, S26 | 08 | P-8.1 – P-8.7 | Yapıldı |

### Antrenman (WRK)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-WRK-01 | Kullanıcı egzersiz kataloğunu listeler, ada göre arar, kas grubuna göre filtreler. Katalog ortak egzersizleri ve kullanıcının salonuna özel egzersizleri içerir. | Ö1 | S09 | 09 | P-9.1 – P-9.4 | Yapıldı |
| FR-WRK-02 | Platform yöneticisi ortak egzersizleri; salon yöneticisi ve antrenör kendi salonuna özel egzersizleri ekler, düzenler, pasifleştirir. | Ö1 | S09 | 09 | P-9.1 – P-9.4 | Yapıldı |
| FR-WRK-03 | Antrenör öğrencisi için program oluşturur: başlık, hedef, açıklama, haftalık gün sayısı, başlangıç ve bitiş tarihi. | Ö1 | S27 | 09 | P-9.1 – P-9.4 | Yapıldı |
| FR-WRK-04 | Antrenör programa gün ekler ve her güne katalogdan egzersiz ekler: set, tekrar, dinlenme süresi, ağırlık, not. Egzersizleri sıralar ve siler. | Ö1 | S27 | 09 | P-9.1 – P-9.4 | Yapıldı |
| FR-WRK-05 | Antrenör taslak programı yayınlar ve programı arşivler. Bir üyenin aynı anda tek etkin programı olur; yeni program yayınlanınca eskisi arşivlenir. | Ö1 | S27 | 09 | P-9.1 – P-9.4 | Yapıldı |
| FR-WRK-06 | Üye etkin programını gün gün, egzersizleriyle görür. Taslak programı göremez. | Ö1 | S19 | 09 | P-9.1 – P-9.4 | Yapıldı |
| FR-WRK-07 | Üye bir günün antrenmanını tamamladı olarak kaydeder: süre, zorluk, not. | Ö2 | S19 | 09 | P-9.5 | Yapılmadı (Ö2) |
| FR-WRK-08 | Antrenör öğrencisinin antrenman kayıtlarını görür. | Ö2 | S26 | 09 | P-9.5 (Ö2) | Yapılmadı (Ö2) |
| FR-WRK-09 | Üye arşivlenmiş programlarını görür. | Ö2 | S19 | 09 | P-9.5 (Ö2) | Yapılmadı (Ö2) |

### Takviye (SUP)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-SUP-01 | Kullanıcı takviye kataloğunu listeler, arar, kategoriye göre filtreler. | Ö1 | S09 | 10 | P-10.1 – P-10.4 | Yapıldı |
| FR-SUP-02 | Platform yöneticisi ortak takviyeleri; salon yöneticisi ve antrenör salona özel takviyeleri ekler, düzenler, pasifleştirir. | Ö1 | S09 | 10 | P-10.1 – P-10.4 | Yapıldı |
| FR-SUP-03 | Antrenör öğrencisi için takviye planı hazırlar: başlık, tarih aralığı, genel not ve kalemler. Her kalem bir takviye, doz, kullanım zamanı ve nottan oluşur. | Ö1 | S28 | 10 | P-10.1 – P-10.4 | Yapıldı |
| FR-SUP-04 | Antrenör planı günceller ve arşivler. Bir üyenin aynı anda tek etkin takviye planı olur. | Ö1 | S28 | 10 | P-10.1 – P-10.4 | Yapıldı |
| FR-SUP-05 | Üye etkin takviye planını görür. | Ö1 | S20 | 10 | P-10.1 – P-10.4 | Yapıldı |
| FR-SUP-06 | Takviye planı ekranlarında "Takviye kullanmadan önce hekiminize danışın" uyarısı ve varsa takviyenin kendi uyarı metni gösterilir. | Ö1 | S20, S28 | 10 | P-10.1 – P-10.4 | Yapıldı |

### Vücut ölçümü (MSR)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-MSR-01 | Üye kendi ölçümünü ekler: tarih, kilo ve isteğe bağlı olarak yağ oranı, kas kütlesi, göğüs, bel, kalça, kol, bacak çevresi, not. | Ö1 | S21 | 11 | P-11.1 – P-11.3 | Yapıldı |
| FR-MSR-02 | Antrenör öğrencisi için ölçüm ekler. | Ö1 | S26 | 11 | P-11.1 – P-11.3 | Yapıldı |
| FR-MSR-03 | Üye ölçüm geçmişini tarihe göre sıralı görür; antrenör öğrencisinin ölçüm geçmişini görür. | Ö1 | S21, S26 | 11 | P-11.1 – P-11.3 | Yapıldı |
| FR-MSR-04 | Ölçümler seçilen metriğe göre çizgi grafikte gösterilir. | Ö1 | S21, S26 | 11 | P-11.1 – P-11.3 | Yapıldı |
| FR-MSR-05 | Ölçümü ekleyen kişi onu düzenler ve siler. | Ö1 | S21, S26 | 11 | P-11.1 – P-11.3 | Yapıldı |
| FR-MSR-06 | İlk ve son ölçüm arasındaki fark özet olarak gösterilir. | Ö2 | S21, S26 | 11 | P-11.4 | Yapılmadı (Ö2) |
| FR-MSR-07 | Salon yöneticisi üyelerin ölçümlerini göremez; ölçümler yalnızca üye ile antrenörü arasındadır. | Ö1 | — | 11 | P-11.3 | Yapıldı |

### Bildirim ve duyuru (NTF)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-NTF-01 | Aşağıdaki olaylarda ilgili kullanıcıya uygulama içi bildirim oluşturulur: salon başvurusu sonucu, üyelik verilmesi/dondurulması/iptali, üyelik hatırlatması, antrenör yapılma, randevu talebi/onayı/reddi/iptali, program ya da takviye planı atanması. | Ö1 | — | 12 | P-12.1 – P-12.4 | Yapıldı |
| FR-NTF-02 | Kullanıcı bildirimlerini yeniden eskiye listeler; okunmamış bildirim sayısı ana sayfada rozet olarak görünür. | Ö1 | S06 | 12 | P-12.1 – P-12.4 | Yapıldı |
| FR-NTF-03 | Kullanıcı bildirimi okundu olarak işaretler, tümünü okundu yapar ve bildirimi siler. | Ö1 | S06 | 12 | P-12.1 – P-12.4 | Yapıldı |
| FR-NTF-04 | Bildirime dokununca ilgili ekran açılır. | Ö2 | S06 | 12 | P-12.5 (Ö2) | Yapılmadı (Ö2) |
| FR-NTF-05 | Salon yöneticisi salon duyurusu ekler, düzenler, siler: başlık, metin, hedef kitle (herkes, üyeler, antrenörler), sabitleme. | Ö1 | S08 | 12 | P-12.1 – P-12.4 | Yapıldı |
| FR-NTF-06 | Kullanıcı salonunun duyurularını ve sistem duyurularını görür; sabitlenenler en üsttedir. | Ö1 | S08 | 12 | P-12.1 – P-12.4 | Yapıldı |
| FR-NTF-07 | Platform yöneticisi tüm salonlara görünen sistem duyurusu yayınlar. | Ö2 | S08 | 12 | P-12.5 (Ö2) | Yapılmadı (Ö2) |

### Ana sayfa ve raporlama (DSH)

| Gereksinim | Açıklama | Öncelik | Ekran | Küme | Prompt | Durum |
|---|---|---|---|---|---|---|
| FR-DSH-01 | Her rolün kendi ana sayfası ve alt menüsü vardır. | Ö1 | S10, S22, S29, S38 | 13 | P-13.1 – P-13.6 | Yapıldı |
| FR-DSH-02 | Üye ana sayfası: üyelik durumu ve kalan gün, salonun doluluğu, sıradaki randevu, bugünün antrenmanı, son duyuru. Salonu olmayan üyeye salon seçme çağrısı gösterilir. | Ö1 | S10 | 13 | P-13.1 – P-13.6 | Yapıldı |
| FR-DSH-03 | Antrenör ana sayfası: bugünkü randevular, bekleyen talep sayısı, etkin öğrenci sayısı, puan ortalaması. | Ö1 | S22 | 13 | P-13.1 – P-13.6 | Yapıldı |
| FR-DSH-04 | Salon ana sayfası: etkin üye sayısı, içerideki kişi sayısı, bugünkü giriş sayısı, bu ayın geliri, üyelik bekleyen kullanıcılar, yakında bitecek üyelikler. | Ö1 | S29 | 13 | P-13.1 – P-13.6 | Yapıldı |
| FR-DSH-05 | Platform ana sayfası: salon sayısı, bekleyen başvuru sayısı, toplam kullanıcı sayısı, role göre kullanıcı dağılımı. | Ö1 | S38 | 13 | P-13.1 – P-13.6 | Yapıldı |
| FR-DSH-06 | Salon raporları seçilen tarih aralığı için gösterilir: gelir, yeni üyelik sayısı, günlük giriş sayısı, antrenör başına randevu sayısı. | Ö1 | S37 | 13 | P-13.1 – P-13.6 | Yapıldı |
| FR-DSH-07 | Raporlardaki zaman serileri grafikle gösterilir. | Ö1 | S37 | 13 | P-13.1 – P-13.6 | Yapıldı |

## 2. Kümeler: kod, test ve kabul kriterleri

| Küme | Konu | Gereksinimler | Kod | Test | Kabul kriterleri | Günlük |
|---|---|---|---|---|---|---|
| 01 | [Proje kurulumu](prompts/01-project-setup.md) | NFR-01–03, NFR-06, NFR-07 | `pubspec.yaml`, `analysis_options.yaml`, `lib/main.dart`, `lib/app.dart`, `lib/firebase_options.dart`, `lib/core/constants/*`, `lib/core/errors/*`, `lib/core/theme/*`, `lib/core/utils/validators.dart`, `formatters.dart`, `date_utils.dart`, `lib/widgets/*` (18 bileşen), `firebase.json`, `.firebaserc`, `firestore.rules` (geçici), `firestore.indexes.json` | `test/unit/core/` (5 dosya, 45 test), `test/widget/common/` (5 dosya, 23 test) | AC-1.1 – AC-1.17 (17) | G-008, G-009, G-013 – G-017 |
| 02 | [Veri katmanı ve güvenlik kuralları](prompts/02-database-implementation.md) | NFR-04, NFR-10 | `lib/models/*` (`enums.dart`, 24 model, `map_readers.dart`), `lib/services/firebase_providers.dart`, `lib/repositories/notification_repository.dart`, `audit_log_repository.dart`, `firestore.rules` (24 koleksiyon), `firestore.indexes.json` (31 dizin), `assets/seed/*` (3 dosya) | `test/unit/models/` (7 dosya, 104 test), `test/repositories/` (3 test), `test/unit/seed/` (5 test), `firestore-tests/` (4 dosya, 54 kural testi) | AC-2.1 – AC-2.14 (14) | G-018 – G-029 |
| 03 | [Kimlik doğrulama ve yönlendirme](prompts/03-authentication.md) | FR-AUTH-01–08, FR-USR-07 | `lib/services/auth_service.dart`, `preferences_provider.dart`, `lib/repositories/user_repository.dart`, `role_repository.dart`, `gym_repository.dart`, `lib/providers/auth/*`, `lib/providers/user/user_providers.dart`, `lib/core/router/*`, `lib/screens/auth/*` (S01–S04, kurulum ekranı), `lib/screens/common/settings_screen.dart` (S07), `placeholder_screen.dart`, `role_shell.dart`, `role_menu_screen.dart`, `role_navigation.dart`, dört rol kabuğu | `test/unit/auth/` (7 dosya), `test/widget/auth/` (2 dosya), `test/repositories/auth_repositories_test.dart` | AC-3.1 – AC-3.18 (18) | G-030 – G-035 |
| 04 | [Kullanıcı ve rol yönetimi](prompts/04-user-role-management.md) | FR-USR-01–09 | `lib/repositories/user_repository.dart` (ek), `role_repository.dart` (ek), `trainer_profile_repository.dart`, `lib/core/utils/user_rules.dart`, `lib/providers/user/*`, `lib/providers/gym/gym_lookup_provider.dart`, `lib/screens/common/profile_screen.dart` (S05), `lib/screens/admin/users_screen.dart` (S41), `roles_screen.dart` (S42), `lib/screens/gym/trainers_screen.dart` (S36), `lib/widgets/app_feedback.dart` | `test/unit/user/` (2 dosya), `test/widget/user/` (3 dosya), `test/repositories/user_admin_repository_test.dart`, `trainer_profile_repository_test.dart` | AC-4.1 – AC-4.15 (15) | G-036 – G-039 |
| 05 | [Salon yönetimi](prompts/05-gym-management.md) | FR-GYM-01–14 | `lib/repositories/gym_application_repository.dart`, `gym_repository.dart` (ek), `user_repository.dart` (ek), `lib/core/utils/gym_rules.dart`, `lib/providers/gym/*`, `lib/screens/member/gym_list_screen.dart` (S11), `gym_detail_screen.dart` (S12), `gym_application_screen.dart` (S13), `lib/screens/gym/gym_settings_screen.dart` (S30), `lib/screens/admin/gym_applications_screen.dart` (S39), `gyms_screen.dart` (S40), `lib/app.dart` (tema bağlantısı) | `test/unit/gym/` (5 dosya), `test/widget/gym/` (4 dosya) | AC-5.1 – AC-5.14 (14) | G-040 – G-044 |
| 06 | [Üyelik ve ödeme](prompts/06-membership.md) | FR-MBR-01–13 | `lib/core/utils/membership_utils.dart`, `lib/repositories/membership_package_repository.dart`, `membership_repository.dart`, `payment_repository.dart`, `user_repository.dart` (ek), `lib/providers/membership/*`, `lib/screens/gym/packages_screen.dart` (S31), `members_screen.dart` (S32), `member_detail_screen.dart` ve `member_payments_section.dart` (S33), `membership_form_screen.dart` (S34), `lib/screens/member/membership_screen.dart` (S14), `gym_detail_screen.dart` (S12, paket bölümü) | `test/unit/membership/` (7 test dosyası), `test/widget/membership/` (6 test dosyası) | AC-6.1 – AC-6.18 (18) | G-045 – G-053 |
| 07 | [Giriş-çıkış](prompts/07-check-in.md) | FR-VIS-01–10 | `lib/core/utils/visit_utils.dart`, `lib/repositories/gym_visit_repository.dart`, `user_repository.dart` ve `membership_repository.dart` (ek), `lib/providers/visit/*`, `lib/screens/member/qr_screen.dart` (S15), `lib/screens/gym/check_in_screen.dart` (S35), `qr_scanner_view.dart`, `visit_tile.dart`, `member_detail_screen.dart` (S33, son girişler) | `test/unit/visit/` (3 dosya), `test/widget/visit/` (3 dosya), `firestore-tests/tests/05-app-flows.test.js` | AC-7.1 – AC-7.14 (14) | G-054 – G-057 |
| 08 | [Antrenör ve randevu](prompts/08-trainer-appointment.md) | FR-APT-01–16 | `lib/core/utils/slot_utils.dart`, `lib/repositories/appointment_repository.dart`, `trainer_availability_repository.dart`, `trainer_client_repository.dart`, `trainer_profile_repository.dart` (ek), `lib/providers/appointment/*`, `lib/screens/member/trainers_screen.dart` (S16), `trainer_detail_screen.dart` (S17), `appointments_screen.dart` (S18), `lib/screens/trainer/availability_screen.dart` (S23), `appointments_screen.dart` (S24), `clients_screen.dart` (S25), `client_detail_screen.dart` (S26), `lib/screens/common/appointment_tile.dart`, `trainer_profile_section.dart` (S05 eki), `lib/screens/gym/trainers_screen.dart` (S36 eki) | `test/unit/appointment/` (7 test dosyası), `test/widget/appointment/` (6 test dosyası), `firestore-tests/tests/05-app-flows.test.js` | AC-8.1 – AC-8.18 (18) | G-058 – G-066 |
| 09 | [Antrenman](prompts/09-workout.md) | FR-WRK-01–09 | `lib/core/utils/workout_utils.dart`, `lib/repositories/exercise_repository.dart`, `workout_program_repository.dart`, `lib/providers/workout/*`, `lib/screens/common/catalog_screen.dart` ve `catalog_exercises_tab.dart` (S09), `lib/screens/trainer/program_editor_screen.dart` (S27), `client_programs_tab.dart` (S26, Program sekmesi), `lib/screens/member/program_screen.dart` (S19) | `test/unit/workout/` (3 dosya), `test/widget/workout/` (3 dosya), `firestore-tests/tests/05-app-flows.test.js` | AC-9.1 – AC-9.14 (14) | G-067 – G-070 |
| 10 | [Takviye](prompts/10-supplement.md) | FR-SUP-01–06 | `lib/core/utils/supplement_utils.dart`, `lib/repositories/supplement_repository.dart`, `supplement_plan_repository.dart`, `lib/providers/supplement/*`, `lib/screens/common/catalog_list.dart` ve `catalog_supplements_tab.dart` (S09), `lib/screens/trainer/supplement_plan_editor_screen.dart` (S28), `client_supplement_plans_tab.dart` (S26, Takviye sekmesi), `lib/screens/member/supplement_plan_screen.dart` (S20) | `test/unit/supplement/` (2 dosya), `test/widget/supplement/` (3 dosya), `firestore-tests/tests/05-app-flows.test.js` | AC-10.1 – AC-10.11 (11) | G-071 – G-074 |
| 11 | [Vücut ölçümü](prompts/11-measurement.md) | FR-MSR-01–07 | `lib/core/utils/measurement_utils.dart`, `lib/repositories/body_measurement_repository.dart`, `lib/providers/measurement/measurement_providers.dart`, `lib/widgets/measurement_view.dart`, `lib/widgets/measurement_form_sheet.dart`, `lib/screens/member/measurements_screen.dart` (S21), `lib/screens/trainer/client_detail_screen.dart` (S26, Ölçümler sekmesi) | `test/unit/measurement/` (1 dosya), `test/widget/measurement/` (3 dosya), `firestore-tests/tests/05-app-flows.test.js` | AC-11.1 – AC-11.11 (11) | G-075 – G-077 |
| 12 | [Bildirim ve duyuru](prompts/12-notification.md) | FR-NTF-01–07 | `lib/core/constants/notification_texts.dart`, `lib/core/utils/announcement_utils.dart`, `lib/repositories/notification_repository.dart`, `announcement_repository.dart`, `lib/providers/notification/*`, `lib/widgets/notification_bell.dart`, `lib/screens/common/notifications_screen.dart` (S06), `announcements_screen.dart` (S08) | `test/unit/notification/` (4 dosya), `test/widget/notification/` (2 dosya), `firestore-tests/tests/05-app-flows.test.js` | AC-12.1 – AC-12.11 (11) | G-078 – G-081 |
| 13 | [Ana sayfa ve raporlama](prompts/13-dashboard-reporting.md) | FR-DSH-01–07 | `lib/providers/dashboard/*` (rapor hesapları, ana sayfa ve rapor provider'ları), `lib/core/utils/report_limits.dart`, `lib/repositories/trainer_review_repository.dart`, sekiz repository'de sayım ve aralık yöntemleri, `lib/widgets/dashboard_card.dart`, `lib/widgets/report_charts.dart`, `lib/screens/member/member_home_screen.dart` (S10), `lib/screens/trainer/trainer_home_screen.dart` (S22), `lib/screens/gym/gym_home_screen.dart` (S29), `lib/screens/admin/admin_home_screen.dart` (S38), `lib/screens/gym/reports_screen.dart` (S37) | `test/unit/dashboard/` (4 dosya), `test/widget/dashboard/` (5 dosya), `firestore-tests/tests/05-app-flows.test.js` | AC-13.1 – AC-13.17 (17) | G-082 – G-087 |
| 14 | [Test ve teslim](prompts/14-testing.md) | Tümü | `docs/test-report.md`, `docs/traceability.md`, `README.md`, `firestore-tests/tests/06-isolation.test.js`; düzeltmeler: `lib/repositories/trainer_review_repository.dart` ve iş kuralı işaretleri (G-088); yayın APK'sı (depoya girmez) | Tüm testler: `test/` (106 dosya), `firestore-tests/tests/` (6 dosya) | AC-14.1 – AC-14.10 (10) | G-088 – G-093 |

## 3. Ödevin zorunlu kriterleri (`01`, Bölüm 8)

| Kriter | Karşılığı | Kanıt |
|---|---|---|
| En az 15 koleksiyon | 24 koleksiyon | `04` Bölüm 3; `lib/core/constants/collections.dart`; tutarlılık denetimi (`test-report.md`, Bölüm 6) |
| En az 15 ekran | 43 ekran; 42'si yazıldı (S43 ikinci öncelikli) | `05` Bölüm 8; `lib/core/router/route_names.dart`; AC-13.16 testi |
| Online backend, mock veri yok | Tüm veri Cloud Firestore'da | `03`; `lib/repositories/` |
| Authentication | Firebase Authentication | `06` Bölüm 2; küme 03 |
| Authorization, backend'de de | Firestore Security Rules; 98 kural testi | `firestore.rules`; `firestore-tests/tests/` |
| Çoklu rol, farklı menü | Dört rol; role göre ana sayfa ve alt menü | `06` Bölüm 3; küme 03 ve 13 |
| Merkezi rol ve yetki yönetimi | Yetkiler `roles` koleksiyonunda; uygulama ve kurallar aynı kaydı okur | `06` Bölüm 4; küme 04 |
| İşlem bazında yetkilendirme | 37 yetki kodu; koleksiyon ve işlem bazında kurallar | `06` Bölüm 4 ve 6 |
| Yükleniyor, hata ve boş durumlar | `AsyncValueView` her veri ekranında | `05` Bölüm 5; widget testleri |
| Android | Hata ayıklama ve yayın APK'sı | `03`; AC-14.10 (elle) |
| PDD dokümantasyonu ve izlenebilirlik | `docs/` klasörü; bu doküman | `prompts/README.md`; `prompts/prompt-log.md` |

Bu tablodaki "Kanıt" sütunu kaynağı gösterir; kriterlerin uygulamada çalıştığını görmek öğrencinin elle testine bağlıdır (AC-14.9, `test-report.md` Bölüm 8).
