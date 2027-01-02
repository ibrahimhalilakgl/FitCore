# Test Raporu

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2027-01-02 |
| **Dayandığı dokümanlar** | `prompts/14-testing.md`, `02` Bölüm 5, modül dokümanlarının "Test senaryoları" bölümleri |

Bu dokümanın 1 – 7. bölümleri P-14.4'te eklenecektir. Şu an yalnızca öğrencinin izleyeceği elle test listesini içerir (P-14.3).

## 8. Elle test listesi

Bu bölüm öğrencinin uygulama üzerinde adım adım izleyeceği listedir. Buradaki hiçbir adım yapay zekâ aracı tarafından denenmedi; "Sonuç" sütunu öğrenci denedikçe doldurulur (Geçti, Kaldı ya da boş).

### 8.1 Test hesapları ve hazırlık

Hesaplar uygulamadan kayıt olunarak oluşturulur; şifreler hiçbir dosyaya yazılmaz.

| Kısaltma | Hesap | Rol | Salon |
|---|---|---|---|
| PY | Platform yöneticisi | `super_admin` | — |
| SY-A | Salon yöneticisi A | `gym_owner` | Salon A |
| SY-B | Salon yöneticisi B | `gym_owner` | Salon B |
| AN-A | Antrenör A | `trainer` | Salon A |
| A1, A2 | Üye A1, Üye A2 | `member` | Salon A |
| B1 | Üye B1 | `member` | Salon B |
| SZ | Salonsuz üye | `member` | — |

| No | Adım | Beklenen | Sonuç |
|---|---|---|---|
| H-1 | Yeni dizini ve kuralları yükle: `firebase deploy --only firestore --project yenifit-4b11b` | Yükleme hatasız biter; Firebase konsolunda `memberships` için `gymId, createdAt` dizini "Etkin" olur | |
| H-2 | `flutter emulators --launch YeniFit_Pixel_8`, sonra `flutter run` | Uygulama giriş ekranıyla açılır | |
| H-3 | PY hesabını kayıt et; Firebase konsolunda `users/{uid}` kaydının `role` alanını `super_admin` yap | Uygulama "İlk kurulum" ekranını gösterir | |
| H-4 | PY: "Varsayılan rolleri yükle" | Yönetici ana sayfası açılır; `roles` koleksiyonunda dört kayıt oluşur | |
| H-5 | PY: Menü → Katalog → örnek kataloğu yükle | Egzersiz ve takviye sekmelerinde ortak kayıtlar listelenir | |

### 8.2 Altı akış (`docs/02`, Bölüm 5)

| No | Hesap | Adım | Beklenen | Sonuç |
|---|---|---|---|---|
| 5.1-1 | SY-A | Kayıt ol; Menü → Salon Başvurusu; formu doldurup gönder | Başvuru "Bekliyor" olarak görünür | |
| 5.1-2 | PY | Başvurular → başvuruyu onayla | Ana sayfada bekleyen başvuru sayısı azalır; Salonlar'da Salon A görünür | |
| 5.1-3 | SY-A | Uygulamaya dön | Zilde bildirim vardır; ana sayfa salon ana sayfasına dönüşür; "Üyelik verebilmek için önce paket tanımlayın." bandı görünür | |
| 5.1-4 | SY-A | Menü → Salon Ayarları: tema rengini, kapasiteyi ve çalışma saatlerini değiştir | Uygulamanın rengi seçilen renge döner | |
| 5.1-5 | SY-A | Menü → Paketler → paket ekle | Paket listelenir; ana sayfadaki bant kaybolur | |
| 5.1-6 | SY-B, PY | Aynı adımları Salon B için yinele | Salon B oluşur | |
| 5.2-1 | A1 | Kayıt ol; "Salon seç" → Salon A → katıl | Ana sayfada kartlar görünür; üyelik kartında "Etkin üyeliğiniz yok…" yazar | |
| 5.2-2 | SY-A | Ana sayfa | A1 "Üyelik bekleyenler" kartında görünür | |
| 5.2-3 | SY-A | A1'e dokun → üyelik ver; "Ödeme al" açık | Üyelik ve ödeme kaydedilir; "Etkin üye" ve "Bu ayın geliri" artar | |
| 5.2-4 | A1 | Uygulamaya dön | Zil rozeti 1 olur; bildirim okunmamış görünür; üyelik kartında paket ve kalan gün yazar | |
| 5.3-1 | A1 | QR Kodum | QR kod ve geçerli üyelik bilgisi görünür | |
| 5.3-2 | SY-A | Giriş-Çıkış → kodu okut (ya da elle giriş) | "Giriş kaydedildi"; "İçeride" ve "Bugünkü giriş" bir artar; A1'in ana sayfasında doluluk artar | |
| 5.3-3 | SY-A | Aynı kodu yeniden okut | Çıkış kaydedilir; "İçeride" bir azalır | |
| 5.4-1 | AN-A | Kayıt ol ve Salon A'ya katıl (henüz üye) | Üye ana sayfası görünür | |
| 5.4-2 | SY-A | Menü → Antrenörler → Antrenör ekle → AN-A | AN-A antrenör listesinde görünür | |
| 5.4-3 | AN-A | Uygulamaya dön | Bildirim gelir; ana sayfa antrenör ana sayfasına döner; müsaitlik bandı görünür | |
| 5.4-4 | AN-A | Menü → Profil ve Müsaitlik: uzmanlık ve haftalık saatleri tanımla | Müsaitlik bandı kaybolur | |
| 5.4-5 | A1 | Menü → Antrenörler → AN-A → boş bir saat seç → randevu iste | Randevu "Bekliyor" olarak Randevular'da görünür | |
| 5.4-6 | AN-A | Randevular → talebi onayla | A1 Öğrenciler'de görünür; A1'e bildirim gider; "Etkin öğrenciler" 1 olur | |
| 5.4-7 | AN-A | Randevunun saati geçtikten sonra "Tamamlandı" işaretle | Randevu tamamlandı olur; salon raporunda "Tamamlanan randevu" artar | |
| 5.4-8 | A1 | Antrenörü değerlendir | Kapsam dışı: ikinci öncelikli (P-8.8), yapılmadı | — |
| 5.5-1 | AN-A | Öğrenciler → A1 → Ölçümler → ölçüm ekle | Ölçüm "Siz" olarak kaydedilir; A1 onu "Antrenörünüz" olarak görür | |
| 5.5-2 | AN-A | Program → yeni program; her güne egzersiz ekle; yayınla | Program "Etkin" olur; A1'e bildirim gider | |
| 5.5-3 | AN-A | Takviye → yeni plan; kalem ekle; kaydet | Plan etkin olur; A1'e bildirim gider; hekim uyarısı görünür | |
| 5.5-4 | A1 | Program, Takviye Planım, Ölçümlerim | Program ve plan görünür; ana sayfada "Bugünün antrenmanı" dolar | |
| 5.5-5 | A1 | Antrenmanını kaydet | Kapsam dışı: ikinci öncelikli (P-9.5), yapılmadı | — |
| 5.5-6 | A1 | Ölçümlerim → ikinci bir ölçüm ekle | Grafik çizilir; metrik değişince grafik değişir | |
| 5.6-1 | PY | Menü → Roller ve Yetkiler → Antrenör → `client.manage_own` yetkisini kapat | Kayıt başarıyla güncellenir | |
| 5.6-2 | AN-A | Uygulamaya dön (yeniden giriş yapmadan) | "Öğrenciler" sekmesi ve "Etkin öğrenciler" kartı kaybolur | |
| 5.6-3 | PY | Yetkiyi yeniden aç | AN-A'da sekme ve kart geri gelir | |

Akış 5.6'nın üçüncü adımı (doğrudan istek Security Rules tarafından reddedilir) uygulamadan denenemez; kural testleriyle doğrulanır (Bölüm 3).

### 8.3 Salonlar arası yalıtım

| No | Hesap | Adım | Beklenen | Sonuç |
|---|---|---|---|---|
| Y-1 | SY-A | Üyeler | B1 listede yoktur | |
| Y-2 | SY-A | Raporlar ve ana sayfa | Salon B'nin geliri, üyeliği, girişi ve randevusu sayılara katılmaz | |
| Y-3 | SY-A, AN-A, A1 | Menü → Duyurular | Salon B'nin duyurusu görünmez | |
| Y-4 | SY-A, AN-A | Menü → Katalog | Salon B'nin eklediği salona özel egzersiz ve takviye görünmez | |
| Y-5 | A1 | Menü → Antrenörler | Salon B'nin antrenörü listede yoktur | |
| Y-6 | SY-B, B1 | Aynı ekranlar | Salon A'nın kayıtları görünmez | |
| Y-7 | SZ | Ana sayfa ve Menü | Salon seçme çağrısı görünür; alt menüde yalnızca Ana Sayfa ve Menü vardır | |

Aynı yalıtım Security Rules düzeyinde kural testleriyle doğrulandı (`firestore-tests/tests/06-isolation.test.js`, AC-14.7).

### 8.4 Durumlar ve görünüm

| No | Adım | Beklenen | Sonuç |
|---|---|---|---|
| D-1 | Veri gösteren bir ekrandayken uçak modunu aç ve ekranı yeniden aç | Hata durumu ve "Yeniden dene" görünür; uygulama çökmez | |
| D-2 | Uçak modunu kapat; "Yeniden dene" | Veri yüklenir | |
| D-3 | Yeni oluşturulmuş salonda Üyeler, Paketler, Antrenörler, Duyurular, Bildirimler | Her ekran kendi boş durum metnini gösterir | |
| D-4 | Telefonu yatay çevir; ana sayfaları ve rapor ekranını aç | Taşma çizgisi (sarı-siyah şerit) görünmez; geniş ekranda kartlar iki sütun olur | |
| D-5 | Menü → Ayarlar → koyu tema | Metinler ve durum etiketleri okunur | |
| D-6 | Sistem yazı boyutunu büyüt | Metinler taşmaz | |
| D-7 | Gerçek telefonda kamera ile QR okut | Kod okunur; giriş kaydedilir | |

### 8.5 "Elle" işaretli kabul kriterleri

74 kabul kriteri "elle" işaretlidir. Otomatik testi de olanların otomatik kısmı Bölüm 2'de "Geçti" olarak yer alır; aşağıdaki "Elle sonuç" sütunu öğrencinin uygulamada denemesini bekler.

| Kriter | Açıklama | Otomatik kısım | Elle sonuç |
|---|---|---|---|
| AC-1.2 | Uygulama emülatörde açılır, Firebase başlatılır ve açılış ekranı görünür. | — | |
| AC-1.3 | `lib/` klasör yapısı `docs/03` Bölüm 3 ile aynıdır. | — | |
| AC-1.5 | `pubspec.yaml` içinde `docs/03` Bölüm 9'daki liste dışında paket yoktur. | — | |
| AC-1.15 | Depoda servis hesabı anahtarı ya da şifre yoktur. | — | |
| AC-2.12 | `firestore.indexes.json`, `docs/04` Bölüm 7'deki dizinleri içerir. | — | |
| AC-2.13 | Kurallar ve dizinler Firebase projesine yüklendi. | — | |
| AC-2.14 | Asistanın raporunda, dokümandaki kural tablosu ile yazılan kurallar arasındaki her fark listelenmiştir. | — | |
| AC-3.1 | Geçerli bilgilerle kayıt olunca `users` kaydı `role: member`, `gymId: null`, `isActive: true` ile oluşur ve üye ana sayfası açılır (TC-AUTH-01). | Geçti | |
| AC-3.2 | Kayıtlı bir e-postayla kayıt "Bu e-posta adresiyle zaten bir hesap var." mesajını verir (TC-AUTH-02). | — | |
| AC-3.4 | Yanlış şifreyle giriş "E-posta ya da şifre hatalı." mesajını verir (TC-AUTH-05). | — | |
| AC-3.5 | Uygulama kapatılıp açılınca giriş istenmeden ana sayfa açılır (TC-AUTH-06). | — | |
| AC-3.6 | Çıkıştan sonra geri tuşuyla korumalı ekrana dönülemez (TC-AUTH-07). | — | |
| AC-3.7 | Şifre sıfırlama, kayıtlı ve kayıtsız e-postada aynı bilgi mesajını gösterir (TC-AUTH-08). | — | |
| AC-3.8 | Oturumu açık bir kullanıcı pasifleştirilince oturumu kapanır ve giriş ekranında neden görünür (TC-AUTH-09). | Geçti | |
| AC-3.12 | Dört rolün her biri `docs/05` Bölüm 3'teki alt menüyü görür (TC-AUTH-11); sekme ve menü öğeleri yetkiye, salona ve salonun açık modüllerine göre süzülür. | Geçti | |
| AC-3.14 | `roles` boşken platform yöneticisi rolleri yükleyebilir; diğer kullanıcılar kurulum mesajını görür (BR-AUTH-07). | Geçti | |
| AC-3.15 | İnternet kapalıyken giriş denemesi bağlantı hatası mesajı gösterir; uygulama çökmez (TC-AUTH-12). | — | |
| AC-4.1 | Profilde ad ve telefon değiştirilip kaydedilince kayıt güncellenir ve ad uygulamada yeni hâliyle görünür (TC-USR-01). | — | |
| AC-4.4 | Platform yöneticisi bir üyeyi platform yöneticisi yapınca kullanıcı yeniden giriş yapmadan yönetici ana sayfasını görür ve işlem kaydı oluşur (TC-USR-03). | — | |
| AC-4.6 | Pasifleştirilen kullanıcı uygulamadan atılır; etkinleştirilince yeniden girebilir (TC-USR-05). | — | |
| AC-4.8 | Antrenör rolünden bir yetki kapatılınca, o roldeki açık oturumun ilgili menü ve düğmesi yeniden giriş yapılmadan kaybolur (TC-USR-09). | — | |
| AC-5.1 | Salonsuz kullanıcı geçerli bilgilerle başvurunca kayıt `pending` olur ve S13 durum kartını gösterir (TC-GYM-01). | — | |
| AC-5.5 | Onaylanan kullanıcı yeniden giriş yapmadan salon yöneticisi ana sayfasına geçer (TC-GYM-04). | — | |
| AC-5.6 | Nedensiz ret engellenir; nedenle retten sonra başvuran nedeni görür (TC-GYM-05). | Geçti | |
| AC-5.10 | Salon yöneticisi tema rengini değiştirince kendi ekranı ve salonun üyesinin açık oturumu yeni renge döner (TC-GYM-07). | Geçti | |
| AC-5.11 | Üye salon arar, şehre göre süzer ve bir salona katılır; `gymId` atanır (TC-GYM-09). | — | |
| AC-6.10 | Etkin üyeliği olan üyeye çakışan tarihle üyelik verilemez: "Üyenin bu tarihlerde zaten bir üyeliği var." (TC-MBR-09). | Geçti | |
| AC-6.12 | Üyelik nedensiz iptal edilemez; nedenle iptalden sonra durum `cancelled` olur (TC-MBR-13). | Geçti | |
| AC-6.13 | İptal edilen ödeme silinmez, "İptal edildi" görünür (TC-MBR-14). | Geçti | |
| AC-6.17 | Üye S14'te yalnızca kendi üyeliğini, geçmişini ve ödemelerini görür (TC-MBR-18). | Geçti | |
| AC-7.8 | Giriş ve çıkıştan sonra `gyms.currentOccupancy`, açık kayıt sayısına eşittir. | Geçti | |
| AC-7.10 | Elle giriş ve çıkış QR ile aynı sonucu verir; kayıtta `method: manual` yazar (TC-VIS-10). | Geçti | |
| AC-7.11 | Doluluk, giriş ve çıkıştan sonra ekranlarda yenileme gerektirmeden değişir (TC-VIS-12). | — | |
| AC-8.9 | İki üye aynı saati iki ayrı oturumdan istediğinde yalnızca biri başarılı olur (TC-APT-08). | — | |
| AC-8.12 | Geçerli üyeliği olmayan üye S17'de saatler yerine bilgi bandını görür (TC-APT-09). | Geçti | |
| AC-8.13 | İptal süresi geçtikten sonra üyenin ekranında "İptal et" yerine "İptal süresi doldu" görünür (TC-APT-13). | Geçti | |
| AC-8.14 | Antrenör saati geçmiş randevuyu "Tamamlandı" ya da "Gelmedi" olarak işaretler; saati gelmemiş randevuda bu düğmeler görünmez (TC-APT-14). | Geçti | |
| AC-8.15 | İlişki sonlandırılınca üye S25'ten kalkar (TC-APT-16). | Geçti | |
| AC-9.6 | Platform yöneticisi örnek kataloğu yükleyince ortak egzersizler her salonda görünür (TC-WRK-03). | — | |
| AC-9.7 | Antrenörün eklediği salona özel egzersiz yalnızca o salonda görünür (TC-WRK-04). | — | |
| AC-9.9 | Taslak program üyeye görünmez; yayınlanınca üye bildirim alır ve S19'da görür (TC-WRK-06, TC-WRK-08). | Geçti | |
| AC-9.11 | Antrenör etkin programda bir satırı değiştirince üyenin ekranı yenileme gerektirmeden güncellenir (TC-WRK-10). | Geçti | |
| AC-10.6 | Antrenörün eklediği salona özel takviye yalnızca o salonda görünür (TC-SUP-03). | — | |
| AC-10.7 | Antrenör üç kalemli plan hazırlayınca üye bildirim alır ve S20'de kalemleri zamana göre gruplanmış görür (TC-SUP-04). | Geçti | |
| AC-10.8 | Antrenör etkin planda bir dozu değiştirince üyenin ekranı güncellenir (TC-SUP-07). | Geçti | |
| AC-10.10 | Uyarı metni olan takviye plandaysa üye S20'de o kalemin altında uyarıyı görür (TC-SUP-09). | Geçti | |
| AC-11.6 | Üye yalnızca kiloyla ölçüm ekler; kayıt geçmişte "Siz" olarak görünür (TC-MSR-04). | Geçti | |
| AC-11.7 | İkinci ölçümden sonra grafik çizilir; metrik değiştirilince grafik değişir (TC-MSR-05). | Geçti | |
| AC-11.9 | Antrenörün eklediği ölçümü üye "Antrenörünüz" olarak görür ve düzenleyemez (TC-MSR-07). | Geçti | |
| AC-11.10 | Öğrenci ilişkisi sonlanınca antrenör üyenin ölçümlerine erişemez; üye kayıtlarını görmeye devam eder (TC-MSR-10). | Geçti | |
| AC-12.5 | Üyeye üyelik verilince zil rozeti bir artar ve bildirim S06'da okunmamış görünür (TC-NTF-03). | Geçti | |
| AC-12.6 | Bildirime dokununca okundu olur ve rozet azalır; "Tümünü okundu yap" rozeti kaldırır (TC-NTF-04, TC-NTF-05). | Geçti | |
| AC-12.7 | Bildirim yana kaydırılarak silinir (TC-NTF-06). | Geçti | |
| AC-12.8 | Yalnızca üyelere yönelik sabitlenmiş duyuruyu üyeler en üstte görür, antrenörler görmez (TC-NTF-07). | Geçti | |
| AC-12.9 | Başka salonun üyesi bu salonun duyurusunu görmez (TC-NTF-09). | Geçti | |
| AC-12.10 | Olay denetimi: Ö2 olmayan her olay doğru alıcıda, doğru tür, başlık ve metinle bildirim oluşturur; sonuç raporda olay olay listelenmiştir (TC-NTF-11). | Geçti | |
| AC-13.8 | Dört rolün her biri kendi ana sayfasını görür (TC-DSH-05). | — | |
| AC-13.9 | Üyeye üyelik verilince üye ana sayfasındaki üyelik kartı yenileme gerektirmeden güncellenir (TC-DSH-07). | Geçti | |
| AC-13.10 | Bir üye giriş yapınca salon ana sayfasında "İçeride" ve "Bugünkü giriş", üye ana sayfasında doluluk artar (TC-DSH-08). | Geçti | |
| AC-13.11 | Ödeme kaydedilip iptal edilince "Bu ayın geliri" önce artar, sonra azalır (TC-DSH-09). | Geçti | |
| AC-13.12 | Rapor ekranında her ön ayar ve özel aralık, özet kartlarını, grafikleri ve tabloları değiştirir; verisiz aralıkta "Bu aralıkta kayıt yok" görünür (TC-DSH-10, TC-DSH-11). | Geçti | |
| AC-13.13 | Yönetici ana sayfasındaki sayılar Firestore'daki gerçek sayılarla aynıdır (TC-DSH-12). | Geçti | |
| AC-13.14 | Antrenör rolünden `client.manage_own` yetkisi kaldırılınca "Etkin öğrenciler" kartı görünmez (BR-DSH-02, TC-DSH-13). | Geçti | |
| AC-13.15 | Ana sayfalar 360 dp ve 840 dp genişlikte, dikey ve yatay konumda taşmaz (TC-DSH-14). | Geçti | |
| AC-13.16 | Yönlendiricide `PlaceholderScreen` kullanan Ö1 ekranı kalmamıştır; kalan Ö2 ekranları raporda listelenmiştir. | Geçti | |
| AC-14.2 | 01–13 numaralı kümelerde otomatik doğrulanacak her kabul kriterinin, adı kriter koduyla başlayan bir testi vardır. | — | |
| AC-14.3 | RT-01 – RT-25'in her birinin bir kural testi vardır. | — | |
| AC-14.4 | Tutarlılık denetimindeki farkların tamamı giderilmiş ya da gerekçesiyle belgelenmiştir. | — | |
| AC-14.5 | Her kod dosyasının ilk satırında üretildiği promptun numarası vardır. | — | |
| AC-14.6 | `docs/02` Bölüm 5'teki altı akış uçtan uca çalışır. | — | |
| AC-14.7 | Salonlar arası yalıtım doğrulanmıştır: bir salonun kullanıcısı diğer salonun hiçbir kaydını göremez. | Geçti | |
| AC-14.8 | `docs/test-report.md` ve `docs/traceability.md` yazılmıştır; `prompts/README.md` Bölüm 5 günceldir. | — | |
| AC-14.9 | Ödevin zorunlu kriterleri sağlanır: en az 15 koleksiyon, en az 15 ekran, online backend, kimlik doğrulama, backend'de yetkilendirme, çoklu rol, Android'de çalışan uygulama (`docs/01`, Bölüm 8). | — | |
| AC-14.10 | Yayın APK'sı üretilmiş ve emülatörde ya da telefonda açılmıştır. | — | |
