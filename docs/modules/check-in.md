# Modül: Giriş-Çıkış (VIS)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.5, `04` Bölüm 4.4 ve 4.9, `05`, `06` Bölüm 6.4 |
| **Prompt dokümanı** | `prompts/07-check-in.md` |

## 1. Amaç ve kapsam

Üyenin salona girişinin ve çıkışının kaydedilmesi, giriş anında üyeliğinin denetlenmesi ve salonun anlık doluluğunun izlenmesi.

| Kapsam içi | Kapsam dışı |
|---|---|
| Üyenin kişisel QR kodu | Turnike ya da kapı donanımı |
| Telefon kamerasıyla QR okutma | Süreli ya da tek kullanımlık QR kod |
| Elle giriş ve çıkış | Üyenin kendi kendine giriş yapması |
| Girişte üyelik denetimi | Misafir (üye olmayan) girişi |
| Anlık doluluk, içeridekiler, günlük liste | |
| Üyenin giriş-çıkış geçmişi | |

## 2. Gereksinimler

FR-VIS-01 – FR-VIS-10 (`02`, Bölüm 3.5).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `gym_visits` | Giriş ve çıkış kayıtları |
| `gyms` | `currentOccupancy` güncellenir; `settings.capacity` okunur |
| `memberships` | Girişte geçerli üyelik aranır |
| `users` | Okutulan ya da aranan üyenin kaydı okunur |

QR kodun içeriği `yenifit:member:{uid}` biçiminde düz metindir. Kod kişisel bilgi içermez; yalnızca kullanıcı kimliğini taşır.

## 4. Ekranlar

### S15 – QR kodum ve giriş geçmişi

- Üst bölüm: üyenin adı ve büyük QR kod.
- QR kodun altında üyelik durumu. Geçerli üyelik yoksa uyarı bandı: "Geçerli üyeliğiniz yok. Girişte reddedilirsiniz."
- Alt bölüm: giriş-çıkış geçmişi, yeniden eskiye; satırda tarih, giriş ve çıkış saati, kalış süresi. Çıkışı olmayan kayıtta "İçeride" etiketi.
- Boş durum (geçmiş): "Henüz giriş kaydınız yok".

### S35 – Giriş-çıkış

Üstte doluluk kartı: içerideki kişi sayısı / kapasite ve doluluk etiketi (BR-VIS-12). Altında dört sekme:

| Sekme | İçerik |
|---|---|
| QR Okut | Kamera görüntüsü ve altında son işlemin sonuç kartı |
| Elle | Ada göre üye arama; seçilen üye için "Giriş yap" ya da "Çıkış yap" |
| İçeridekiler | Çıkışı yapılmamış kayıtlar; satırda ad, giriş saati, "Çıkış yap" |
| Bugün | Bugünün tüm giriş-çıkış kayıtları, yeniden eskiye |

Sonuç kartı (QR okutma ve elle işlem sonrası):

| Sonuç | Kart |
|---|---|
| Giriş yapıldı | Yeşil; üyenin adı, paket adı, kalan gün, "Giriş yapıldı" |
| Çıkış yapıldı | Mavi; üyenin adı, kalış süresi, "Çıkış yapıldı" |
| Reddedildi | Kırmızı; üyenin adı (biliniyorsa) ve ret nedeni (BR-VIS-04) |

Kamera izni verilmemişse "QR Okut" sekmesinde açıklama ve "Elle giriş yap" bağlantısı gösterilir.

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-VIS-01 | QR içeriği `yenifit:member:{uid}` biçiminde değilse işlem yapılmaz: "Geçersiz QR kod." |
| BR-VIS-02 | Okutulan kullanıcı salon yöneticisinin salonuna bağlı değilse giriş reddedilir: "Bu kullanıcı salonunuzun üyesi değil." |
| BR-VIS-03 | Üyenin çıkışı yapılmamış kaydı varsa işlem çıkıştır; yoksa giriştir. |
| BR-VIS-04 | Girişte geçerli üyelik aranır (BR-MBR-07). Yoksa giriş reddedilir ve neden gösterilir: "Üyeliği yok", "Üyeliğinin süresi dolmuş", "Üyeliği dondurulmuş", "Üyeliği henüz başlamamış". |
| BR-VIS-05 | Giriş tek toplu yazmadır: `gym_visits` kaydı oluşturulur ve `gyms.currentOccupancy` bir artırılır. Çıkış tek toplu yazmadır: `checkOutAt` yazılır ve sayaç bir azaltılır. Sayaç sıfırın altına inmez. |
| BR-VIS-06 | Her işlemden sonra sonuç kartında üyenin adı gösterilir; görevli, kodu gösteren kişinin o üye olduğunu doğrular. |
| BR-VIS-07 | Aynı QR kod 5 saniye içinde yeniden okunursa ikinci okuma yok sayılır. |
| BR-VIS-08 | Elle işlem aynı kuralları uygular; kayıt `method: manual` ile oluşturulur. QR ile oluşturulan kayıtta `method: qr` yazar. |
| BR-VIS-09 | Kapasite dolmuşken girişte (Ö2) uyarı gösterilir: "Salon kapasitesi dolu ({n}/{kapasite}). Yine de giriş yapılsın mı?" Giriş engellenmez. |
| BR-VIS-10 | S35 açıldığında (Ö2), girişinin üzerinden 12 saat geçmiş ve çıkışı yapılmamış kayıtlar kapatılır: `checkOutAt = checkInAt + 12 saat`, `autoClosed = true`; sayaç buna göre azaltılır. |
| BR-VIS-11 | S35 açıldığında çıkışı yapılmamış kayıt sayısı ile `currentOccupancy` karşılaştırılır; farklıysa sayaç gerçek sayıya eşitlenir. |
| BR-VIS-12 | Doluluk etiketi: oran %60'ın altındaysa "Sakin" (yeşil), %60–85 arasıysa "Normal" (amber), %85'in üstündeyse "Yoğun" (kırmızı). |
| BR-VIS-13 | Geçerli üyelik denetimi Security Rules'ta da yapılır; uygulama atlatılsa bile geçersiz üyelikle giriş kaydı oluşturulamaz. |

## 6. Doğrulama kuralları

Bu modülde serbest metin girişi yoktur. Elle arama alanı en az 2 karakter girildiğinde arama yapar.

## 7. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Üyeyi bulma (QR ya da arama) | `users`, `memberships`, `gym_visits` okunur | `visit.manage`, `user.read_gym`, `membership.manage` |
| Giriş | `gym_visits` (yeni), `gyms.currentOccupancy` (+1) | `visit.manage` |
| Çıkış | `gym_visits` (`checkOutAt`), `gyms.currentOccupancy` (−1) | `visit.manage` |
| Açık kayıtları kapatma, sayaç düzeltme | `gym_visits`, `gyms` | `visit.manage` |
| İçeridekiler ve günlük liste | `gym_visits` canlı dinlenir | `visit.manage` |
| Üyenin kendi geçmişi | `gym_visits` okunur | `visit.read_own` |
| Doluluğu görme | `gyms` canlı dinlenir | Etkin oturum |

## 8. Yetkilendirme

- `gym_visits` kuralları: `06`, Bölüm 6.2. Üye kendi adına giriş kaydı oluşturamaz.
- Güncellemede yalnızca `checkOutAt`, `autoClosed` ve `updatedAt` değişebilir.
- `visit.manage` yetkisi olan kullanıcı `gyms` kaydında yalnızca `currentOccupancy` alanını değiştirebilir (salon ayarlarını değiştirmek `gym.manage_own` ister).

## 9. Hata durumları

| Durum | Mesaj |
|---|---|
| Geçersiz QR içeriği | "Geçersiz QR kod." |
| Başka salonun üyesi ya da salonsuz kullanıcı | "Bu kullanıcı salonunuzun üyesi değil." |
| Geçerli üyelik yok | BR-VIS-04'teki nedenlerden biri |
| Kamera izni reddedildi | "QR okutmak için kamera izni gerekiyor. İzin veremiyorsanız elle giriş yapabilirsiniz." |
| Kamera başka bir nedenle açılamadı (ör. cihazda kamera yok) | "Kamera kullanılamıyor. Elle giriş yapabilirsiniz." |
| Salon askıda | "Salonunuz askıda olduğu için giriş kaydı yapılamıyor." |
| Uygulama girişe izin verdi ama Security Rules reddetti (üyelik bu arada geçersiz olmuş) | "Üyeliği geçerli değil." |
| Çıkışı zaten yapılmış kayıt için yeniden çıkış | "Bu üyenin çıkışı zaten yapılmış." |
| Bağlantı yok | "İnternet bağlantısı kurulamadı…"; kayıt oluşturulmaz, işlem yeniden denenir |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| MBR | Geçerli üyelik tanımı (BR-MBR-07) ve kalan gün hesabı bu modülde kullanılır |
| GYM | Kapasite salon ayarından okunur |
| DSH | Doluluk üye ana sayfasında; bugünkü giriş sayısı salon ana sayfasında; günlük giriş sayıları raporlarda |
| MBR | Üye detayında (S33) son girişler gösterilir |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-VIS-01 | Birim testi: QR içeriğinin ayrıştırılması | Geçerli biçimde `uid` döner; geçersiz biçim reddedilir |
| TC-VIS-02 | Birim testi: doluluk etiketi (BR-VIS-12) | Sınır değerlerde doğru etiket |
| TC-VIS-03 | Geçerli üyeliği olan üyenin QR kodu okutulur | Giriş kaydı oluşur; doluluk bir artar; yeşil sonuç kartı üyenin adını gösterir |
| TC-VIS-04 | Aynı üyenin QR kodu yeniden okutulur | Çıkış kaydedilir; doluluk bir azalır; kalış süresi gösterilir |
| TC-VIS-05 | Süresi dolmuş üyeliği olan üyenin kodu okutulur | Giriş reddedilir: "Üyeliğinin süresi dolmuş"; kayıt oluşmaz |
| TC-VIS-06 | Dondurulmuş üyeliği olan üyenin kodu okutulur | Giriş reddedilir: "Üyeliği dondurulmuş" |
| TC-VIS-07 | Başka salonun üyesinin kodu okutulur | "Bu kullanıcı salonunuzun üyesi değil." |
| TC-VIS-08 | Uygulama dışı bir QR kod okutulur | "Geçersiz QR kod." |
| TC-VIS-09 | Aynı kod 5 saniye içinde iki kez okunur | Tek işlem yapılır |
| TC-VIS-10 | Elle arama ile giriş ve çıkış yapılır | QR ile aynı sonuç; kayıtta `method: manual` |
| TC-VIS-11 | "İçeridekiler" sekmesinden çıkış yapılır | Kayıt listeden kalkar; doluluk azalır |
| TC-VIS-12 | Üye ana sayfasında doluluk, giriş ve çıkıştan sonra izlenir | Değer yenileme gerektirmeden değişir |
| TC-VIS-13 | Üye S15'te geçmişini açar | Kendi kayıtlarını saat ve süreyle görür |
| TC-VIS-14 | Kamera izni reddedilir | Açıklama ve elle giriş bağlantısı görünür; uygulama çökmez |
| TC-VIS-15 | Rules testleri: RT-06, RT-09; üyenin kendi adına giriş kaydı oluşturması; çıkışta `memberId` alanının değiştirilmesi | Tümü reddedilir |
