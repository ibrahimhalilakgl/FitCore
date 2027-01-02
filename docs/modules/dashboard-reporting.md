# Modül: Ana Sayfa ve Raporlama (DSH)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.11, `04`, `05` Bölüm 3, `06` |
| **Prompt dokümanı** | `prompts/13-dashboard-reporting.md` |

## 1. Amaç ve kapsam

Her rolün uygulamayı açtığında gördüğü ana sayfa ve salon yöneticisinin rapor ekranı. Bu modül kendi koleksiyonuna sahip değildir; diğer modüllerin verisini özetler ve o modüllerin ekranlarına kısa yol sunar.

| Kapsam içi | Kapsam dışı |
|---|---|
| Dört role özgü ana sayfa ve alt menü | Raporu dosyaya (PDF, Excel) aktarma |
| Salon raporları: gelir, üyelik, giriş, randevu | Salonlar arası karşılaştırma raporu |
| Grafikle zaman serisi | Tahmin ve öngörü |
| Platform ana sayfasında sistem sayıları | |

## 2. Gereksinimler

FR-DSH-01 – FR-DSH-07 (`02`, Bölüm 3.11).

## 3. Veri

Bu modül yalnızca okur. Her kartın veri kaynağı Bölüm 4'te belirtilmiştir.

Hesaplama kuralları:

- Sayım gereken yerde Firestore'un toplama sorgusu (`count`) kullanılır; kayıtların tamamı indirilmez.
- Tutar toplamı ve güne göre dağılım için ilgili tarih aralığının kayıtları okunur ve istemcide toplanır. Rapor tarih aralığı en fazla 366 gündür; bir sorgu en fazla 2000 kayıt okur. Sınır aşılırsa "Seçilen aralık çok geniş; daha kısa bir aralık seçin." gösterilir.
- Rapor hesapları `providers/dashboard/` altında saf işlevlerle yapılır ve birim testleriyle doğrulanır.
- Sınırlar (`366` gün, `2000` kayıt) `core/constants/app_constants.dart` içindedir; repository, sınırı aşan sorguda hata verir.

## 4. Ekranlar

Tüm ana sayfalarda üst çubuk: salonun adı (ya da "YeniFit"), zil simgesi ve okunmamış bildirim rozeti. Kartlar bağımsız yüklenir; biri hata verirse yalnızca o kart hata durumunu gösterir, sayfanın geri kalanı çalışır.

### S10 – Üye ana sayfası

| Kart | İçerik | Veri kaynağı | Dokununca |
|---|---|---|---|
| Karşılama | "Merhaba, {ad}" ({ad}: ad soyadın ilk sözcüğü) | `users` | — |
| Üyelik | Paket, kalan gün, durum etiketi; bitişe 7 gün ya da az kaldıysa uyarı rengi | `memberships` | S14 |
| QR kodum | Büyük düğme | — | S15 |
| Doluluk | İçerideki kişi / kapasite, doluluk etiketi | `gyms` (canlı) | — |
| Sıradaki randevu | Antrenör, gün, saat, durum | `appointments` | S18 |
| Bugünün antrenmanı | Gün başlığı ve egzersiz sayısı (BR-WRK-12) | `workout_programs`, `program_exercises`, `workout_logs` | S19 |
| Son duyuru | En yeni duyurunun başlığı | `announcements` | S08 |

Özel durumlar:

- Salonu olmayan üye: kartlar yerine tek boş durum — "Henüz bir salona bağlı değilsiniz" — "Salon seç" (S11). Altında "Salon sahibi misiniz? Salon başvurusu yapın" bağlantısı (S13).
- Salonu var, üyeliği yok: Üyelik kartında "Etkin üyeliğiniz yok. Üyelik için salon yönetimine başvurun."
- Salon askıda: üstte uyarı bandı — "Salonunuz geçici olarak askıya alınmıştır." (BR-GYM-07). Aynı bant antrenör ve salon ana sayfasında da gösterilir.
- Salonun kapattığı modüle ait kart gösterilmez.
- Kartların veri yokken gösterdiği metinler: sıradaki randevu yoksa "Yaklaşan randevunuz yok"; etkin program yoksa "Etkin programınız yok"; duyuru yoksa "Henüz duyuru yok". "Son duyuru" yayın tarihi en yeni olan duyurudur (sabitleme dikkate alınmaz). Bugünün antrenmanı, antrenman kaydı (Ö2) bağlanana kadar programın ilk günüdür (BR-WRK-12).

### S22 – Antrenör ana sayfası

| Kart | İçerik | Veri kaynağı | Dokununca |
|---|---|---|---|
| Karşılama | "Merhaba, {ad}" | `users` | — |
| Bugünkü randevular | Bugünün onaylı randevuları saat sırasıyla | `appointments` | S24 |
| Bekleyen talepler | Yanıt bekleyen, başlangıcı gelecekteki talep sayısı (S24'ün "Talepler" bölümüyle aynı tanım) | `appointments` (sayım) | S24 |
| Etkin öğrenciler | Sayı | `trainer_clients` (sayım) | S25 |
| Puanım | Ortalama ve değerlendirme sayısı | `trainer_reviews` (toplama) | — |
| İşaretlenmeyi bekleyenler | Saati geçmiş, işaretlenmemiş randevu sayısı | `appointments` | S24 |
| Son duyuru | En yeni duyurunun başlığı | `announcements` | S08 |

Özel durum: müsaitlik tanımlamamış antrenöre bilgi bandı — "Müsaitlik saatlerinizi tanımlayın; üyeler ancak o zaman randevu isteyebilir." (S23).

Kartların veri yokken gösterdiği metinler: bugün onaylı randevu yoksa "Bugün onaylı randevunuz yok"; değerlendirme yoksa "Henüz değerlendirme yok". Puan bir ondalık basamakla yazılır ("4,3") ve altında değerlendirme sayısı yer alır. Sayım kartları ekran aşağı çekildiğinde yenilenir; bekleyen talep sayısı ayrıca canlı randevu listesi değiştiğinde yeniden sayılır. Salon askıdaysa ve salon randevu modülünü kapattıysa S10'daki kurallar geçerlidir.

### S29 – Salon ana sayfası

| Kart | İçerik | Veri kaynağı | Dokununca |
|---|---|---|---|
| İçeride | İçerideki kişi / kapasite, doluluk etiketi | `gyms` (canlı) | S35 |
| Etkin üye | Geçerli üyeliği olan üye sayısı | `memberships` | S32 |
| Bugünkü giriş | Bugünün giriş sayısı | `gym_visits` (sayım) | S35 |
| Bu ayın geliri | İptal edilmemiş ödemelerin toplamı | `payments` | S37 |
| Üyelik bekleyenler | Salona katılmış, hiç üyeliği olmayan kullanıcılar (ilk 5) | `users`, `memberships` | S33 |
| Yakında bitecekler | Bitişine 7 gün ya da az kalan üyelikler (ilk 5) | `memberships` | S33 |
| Hızlı işlemler | "Giriş-çıkış", "Üyeler", "Paketler" | — | S35, S32, S31 |

Ekran açıldığında BR-MBR-13 ve BR-MBR-11 uygulanır. Özel durum: paketi olmayan salona bilgi bandı — "Üyelik verebilmek için önce paket tanımlayın." (S31).

"Üyelik bekleyenler" ve "Yakında bitecekler" kartlarında her satır üyenin ayrıntısını (S33) açar; beşten fazla kayıt varsa altında "+{n} kişi daha" yazar ve "Tümünü gör" üyeler listesini (S32) açar. Yakında bitecekler bitiş tarihi en yakın olandan başlar. Veri yokken: "Üyelik bekleyen yok", "Yakında bitecek üyelik yok". "Bugünkü giriş" toplama sorgusuyla sayılır; giriş ya da çıkış yapıldığında (doluluk değiştiğinde) ve ekran aşağı çekildiğinde yeniden sayılır. "Bu ayın geliri" ayın ilk anından sonraki ödemeleri canlı dinler.

### S38 – Yönetici ana sayfası

| Kart | İçerik | Veri kaynağı | Dokununca |
|---|---|---|---|
| Bekleyen başvurular | Sayı; sıfırdan büyükse vurgulu | `gym_applications` (sayım) | S39 |
| Salonlar | Etkin ve askıdaki salon sayısı | `gyms` (sayım) | S40 |
| Kullanıcılar | Toplam kullanıcı sayısı | `users` (sayım) | S41 |
| Role göre dağılım | Dört rolün kullanıcı sayısı, çubuk grafik | `users` (rol başına sayım) | S41 |
| Son başvurular | En yeni 5 başvuru | `gym_applications` | S39 |

Özel durum: `roles` koleksiyonu boşsa kartlar yerine kurulum adımı gösterilir — "Varsayılan rolleri yükle" (`06`, Bölüm 8).

Bekleyen başvuru sayısı sıfırdan büyükse sayının yanında "İnceleme bekliyor" etiketi yer alır (vurgu yalnızca renkle verilmez). "Salonlar" kartında etkin ve askıdaki sayılar ayrı ayrı yazar. "Son başvurular" satırında salon adı, başvuran, başvuru tarihi ve durum etiketi bulunur; başvuru yoksa "Henüz başvuru yok" yazar. Sayılar ekran aşağı çekildiğinde, bekleyen başvuru sayısı ayrıca son başvurular değiştiğinde yeniden sayılır.

### S37 – Salon raporları

- Tarih aralığı seçici: Bu ay (varsayılan), Geçen ay, Son 3 ay, Özel aralık. "Bu ay" ayın ilk gününden bugüne; "Geçen ay" önceki ayın ilk gününden son gününe; "Son 3 ay" içinde bulunulan ay ile önceki iki ayı kapsar (iki ay öncesinin ilk gününden bugüne). Özel aralıkta başlangıç ve bitiş aynı gün olabilir.
- Özet kartları: toplam gelir, yeni üyelik sayısı, toplam giriş sayısı, tamamlanan randevu sayısı.
- Grafikler ve tablolar:

  | Rapor | Gösterim | Hesap |
  |---|---|---|
  | Gelir | Çubuk grafik; 31 güne kadar günlük, daha uzun aralıkta aylık | `status: completed` ödemelerin `paidAt`'e göre toplamı |
  | Ödeme yöntemine göre gelir | Üç satırlı tablo | Aynı ödemelerin `method`'a göre toplamı |
  | Yeni üyelikler | Çubuk grafik | `createdAt` aralıktaki üyeliklerin sayısı |
  | Pakete göre satış | Tablo: paket adı, adet, tutar | Aynı üyeliklerin `packageName`'e göre dağılımı |
  | Girişler | Çizgi grafik, günlük | `checkInAt` aralıktaki giriş kayıtlarının güne göre sayısı |
  | Antrenör başına randevu | Tablo: antrenör, tamamlanan, gelmedi, iptal | `startAt` aralıktaki randevuların `trainerName` ve `status`'a göre sayısı |

- Seçilen aralıkta veri yoksa her rapor kendi boş durumunu gösterir: "Bu aralıkta kayıt yok".
- "Özel aralık" seçilince başlangıç ve bitiş tarihi alanları ile "Uygula" düğmesi görünür; tarih seçicide bugünden sonrası seçilemez. Hata mesajları (Bölüm 6) bitiş alanının altında gösterilir. Seçili aralık, seçicinin altında "1 Ocak 2027 – 2 Ocak 2027" biçiminde yazar.
- Dört veri kaynağı (ödemeler, üyelikler, girişler, randevular) birbirinden bağımsız okunur: biri okunamazsa yalnızca ona bağlı özet kartı ve raporlar hata ve "Yeniden dene" gösterir. Kullanıcının bir kaynağı okuma yetkisi yoksa o kaynağa bağlı kart ve raporlar gösterilmez (Bölüm 7).
- Gelir ve yeni üyelik grafikleri 31 güne kadar günlük (eksende kısa tarih), daha uzun aralıkta aylık (eksende "Ara 2026") çizilir; giriş grafiği her zaman günlüktür. Gelir grafiğinin dikey ekseni ve tablolardaki tutarlar para biçimiyle yazılır. Sayım gösteren grafiklerin (yeni üyelik, giriş, role göre dağılım) dikey ekseninde yalnızca tam sayılar yazar. Yatay eksen etiketi çubuğunun ya da noktasının tam altında durur; sığmayan etiketler seyreltilir (ilk ve son her zaman yazar).

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-DSH-01 | Ana sayfa rol koduna göre seçilir: `member` → S10, `trainer` → S22, `gym_owner` → S29, `super_admin` → S38. |
| BR-DSH-02 | Ana sayfadaki bir kart, hedef ekranını açmaya yetkisi olmayan kullanıcıya gösterilmez. |
| BR-DSH-03 | Gelir, `status: completed` olan ödemelerin toplamıdır; iptal edilen ödemeler katılmaz. |
| BR-DSH-04 | "Etkin üye" sayısı geçerli üyelik tanımına (BR-MBR-07) göre hesaplanır; yalnızca `status` alanına bakılmaz. |
| BR-DSH-05 | "Bugün" ve ay sınırları cihazın yerel saatine göre belirlenir. |
| BR-DSH-06 | Ana sayfa kartları canlı veriyi ya da sayım sorgusunu kullanır; raporlar ekran açıldığında ve aralık değiştiğinde bir kez hesaplanır, aşağı çekilerek yenilenir. |
| BR-DSH-07 | Rapor aralığı en fazla 366 gündür ve bitiş bugünden sonra olamaz. |
| BR-DSH-08 | Raporlarda ve ana sayfada üyelerin ölçüm, program ve takviye verisi kullanılmaz (FR-MSR-07). |

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Özel aralık başlangıcı ve bitişi | Bitiş başlangıçtan sonra; bitiş bugünden sonra olamaz | "Bitiş, başlangıçtan sonra olmalıdır." |
| Özel aralık uzunluğu | En fazla 366 gün | "En fazla bir yıllık aralık seçebilirsiniz." |

## 7. Backend işlemleri

Bu modül yazma yapmaz (salon ana sayfasının tetiklediği BR-MBR-13 ve BR-MBR-11 üyelik modülüne aittir). Okuma yetkileri:

| Ekran | Gereken yetkiler |
|---|---|
| S10 | `membership.read_own`, `appointment.create`, `program.read_own`; duyuru ve salon okuma yetki gerektirmez |
| S22 | `appointment.respond`, `client.manage_own` |
| S29 | `membership.manage`, `payment.manage`, `visit.manage`, `user.read_gym` |
| S37 | `report.view_gym` ve raporun okuduğu koleksiyonun yetkisi: `payment.manage`, `membership.manage`, `visit.manage`, `appointment.manage_gym` |
| S38 | `gym.review`, `user.manage_all` |

## 8. Yetkilendirme

- `report.view_gym` yalnızca S37 ekranını açar; verinin kendisi ilgili koleksiyonların kurallarıyla korunur (`06`, Bölüm 6.2).
- Salon yöneticisi yalnızca kendi salonunun verisini raporlar; sorguların tamamı `gymId` koşulu içerir.

## 9. Hata durumları

| Durum | Davranış |
|---|---|
| Bir kartın verisi yüklenemedi | Yalnızca o kartta hata simgesi ve "Yeniden dene"; diğer kartlar çalışır |
| Rapor aralığı çok fazla kayıt içeriyor | "Seçilen aralık çok geniş; daha kısa bir aralık seçin." |
| Kullanıcının bir kartın verisine yetkisi yok | Kart gösterilmez (BR-DSH-02) |

## 10. Diğer modüllerle ilişkiler

Bu modül diğer tüm modüllerin repository'lerini kullanır ve onlardan sonra geliştirilir.

| Modül | Kullanılan veri |
|---|---|
| MBR | Üyelik durumu, kalan gün, gelir, üyelik bekleyenler, yakında bitecekler |
| VIS | Doluluk, giriş sayıları |
| APT | Sıradaki randevu, bugünkü randevular, talepler, öğrenci sayısı, puan |
| WRK | Bugünün antrenmanı |
| NTF | Okunmamış bildirim sayısı, son duyuru |
| GYM | Salon adı, tema, askı durumu, bekleyen başvurular, salon sayıları |
| USR | Kullanıcı sayıları |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-DSH-01 | Birim testi: gelirin güne ve aya göre toplanması | İptal edilen ödemeler katılmaz; toplamlar doğru |
| TC-DSH-02 | Birim testi: girişlerin güne göre sayılması | Kayıt olmayan günler sıfır olarak yer alır |
| TC-DSH-03 | Birim testi: antrenör başına randevu dağılımı | Durumlara göre sayılar doğru |
| TC-DSH-04 | Birim testi: tarih aralığı ön ayarları | "Bu ay", "Geçen ay", "Son 3 ay" doğru sınırları üretir |
| TC-DSH-05 | Dört rolün hesabıyla giriş yapılır | Her biri kendi ana sayfasını ve alt menüsünü görür |
| TC-DSH-06 | Salonsuz üye ana sayfayı açar | Salon seçme çağrısı görünür; alt menüde yalnızca Ana Sayfa ve Menü vardır |
| TC-DSH-07 | Üyeye üyelik verilir | Üye ana sayfasındaki üyelik kartı yenileme gerektirmeden güncellenir |
| TC-DSH-08 | Bir üye giriş yapar | Salon ana sayfasında "İçeride" ve "Bugünkü giriş", üye ana sayfasında doluluk artar |
| TC-DSH-09 | Ödeme kaydedilir, sonra iptal edilir | "Bu ayın geliri" önce artar, sonra azalır |
| TC-DSH-10 | Rapor ekranında her tarih ön ayarı ve özel aralık denenir | Özet kartları, grafikler ve tablolar aralığa göre değişir |
| TC-DSH-11 | Verisi olmayan bir aralık seçilir | Her rapor "Bu aralıkta kayıt yok" gösterir |
| TC-DSH-12 | Platform yöneticisi ana sayfayı açar | Sayılar Firestore'daki gerçek sayılarla aynıdır |
| TC-DSH-13 | Antrenör rolünden `client.manage_own` yetkisi kaldırılır | Antrenör ana sayfasında "Etkin öğrenciler" kartı görünmez |
| TC-DSH-14 | Ekran 360 dp ve 840 dp genişlikte, dikey ve yatay açılır | Kartlar taşmaz; geniş ekranda iki sütun olur |
