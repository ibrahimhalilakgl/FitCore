# Modül: Kimlik Doğrulama (AUTH)

| | |
|---|---|
| **Doküman sürümü** | 0.2 |
| **Son güncelleme** | 2026-12-29 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.1, `03`, `05`, `06` Bölüm 2 |
| **Prompt dokümanı** | `prompts/03-authentication.md` |

## 1. Amaç ve kapsam

Kullanıcının hesap açması, giriş yapması, oturumunun sürdürülmesi ve kapatılması. Uygulamanın geri kalanı bu modülün sağladığı oturum ve kullanıcı bilgisine dayanır.

| Kapsam içi | Kapsam dışı |
|---|---|
| E-posta ve şifreyle kayıt, giriş, çıkış | Google, Apple ya da telefonla giriş |
| Şifre sıfırlama ve değiştirme | E-posta doğrulaması |
| Oturuma ve role göre yönlendirme | Hesap silme |
| Pasif hesabın engellenmesi | İki adımlı doğrulama |
| Açık/koyu tema tercihi (Ayarlar ekranı) | |

## 2. Gereksinimler

FR-AUTH-01 – FR-AUTH-08 (`02`, Bölüm 3.1).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `users` | Kayıtta oluşturulur; oturum boyunca canlı dinlenir |
| `roles` | Kullanıcının rol kaydı canlı dinlenir (yetkiler için) |
| `gyms` | Kullanıcı bir salona bağlıysa salon kaydı canlı dinlenir (tema ve ayarlar için) |

Authentication hesabı Firebase tarafından tutulur; Firestore'da şifre ya da belirteç saklanmaz.

## 4. Ekranlar

### S01 – Açılış

- Uygulama logosu ve ilerleme göstergesi.
- Oturum durumu ve kullanıcı kaydı yüklenene kadar gösterilir; sonra `03`, Bölüm 5'teki tabloya göre yönlendirir.
- Kullanıcı kaydı 10 saniye içinde yüklenemezse hata mesajı ve "Yeniden dene" düğmesi gösterilir. Oturum açıksa ayrıca "Çıkış yap" düğmesi gösterilir; böylece kaydı yüklenemeyen kullanıcı açılış ekranında kalmaz.
- Oturum var ama `users` kaydı yoksa kayıt, birkaç saniye beklendikten sonra yeniden oluşturulur (BR-AUTH-05); bekleme, yeni kayıt olan kullanıcının kaydının zaten yazılmakta olması ihtimali içindir.

### S02 – Giriş

- Alanlar: e-posta, şifre (göster/gizle düğmesiyle).
- İşlemler: "Giriş yap", "Şifremi unuttum" (S04), "Hesabınız yok mu? Kayıt olun" (S03).
- Pasif hesap nedeniyle buraya dönüldüyse ekranın üstünde uyarı bandı gösterilir (BR-AUTH-03).

### S03 – Kayıt

- Alanlar: ad soyad, e-posta, şifre, şifre tekrar.
- İşlemler: "Kayıt ol", "Zaten hesabınız var mı? Giriş yapın" (S02).
- Başarılı kayıttan sonra kullanıcı üye ana sayfasına (S10) yönlendirilir.

### S04 – Şifre sıfırlama

- Alan: e-posta.
- İşlem: "Sıfırlama bağlantısı gönder".
- Gönderimden sonra form yerine bilgi metni ve "Girişe dön" düğmesi gösterilir (BR-AUTH-04).

### S07 – Ayarlar

- Görünüm: tema seçimi (sistem, açık, koyu). Seçim cihazda saklanır.
- Hesap: "Şifre değiştir" (Ö2; mevcut şifre, yeni şifre, yeni şifre tekrar), "Çıkış yap" (onay penceresiyle).
- Hakkında: uygulama adı ve sürümü.

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-AUTH-01 | Kayıtta `users` kaydı her zaman `role: member`, `gymId: null`, `isActive: true` ile oluşturulur. Başka bir değerle oluşturma isteği Security Rules tarafından reddedilir. |
| BR-AUTH-02 | E-posta kaydedilmeden ve girişte kullanılmadan önce baştaki ve sondaki boşluklar atılır, küçük harfe çevrilir. |
| BR-AUTH-03 | `users.isActive` değeri `false` olan kullanıcının oturumu kapatılır ve giriş ekranında "Hesabınız devre dışı bırakılmış. Lütfen yönetimle iletişime geçin." mesajı gösterilir. Bu, oturum açıkken pasifleştirilen kullanıcı için de geçerlidir. |
| BR-AUTH-04 | Şifre sıfırlama isteğinden sonra, adres kayıtlı olsun ya da olmasın aynı mesaj gösterilir: "E-posta adresiniz kayıtlıysa sıfırlama bağlantısı gönderildi." |
| BR-AUTH-05 | Oturum var ama `users` kaydı yoksa kayıt, Authentication hesabındaki e-posta ve görünen adla yeniden oluşturulur (`06`, Bölüm 2.2). |
| BR-AUTH-06 | Çıkışta kullanıcıya bağlı tüm provider'lar sıfırlanır; sonraki kullanıcı öncekinin verisini göremez. |
| BR-AUTH-07 | Kullanıcının rolüne ait `roles` kaydı yoksa: platform yöneticisine "Varsayılan rolleri yükle" adımı, diğer kullanıcılara "Sistem kurulumu henüz tamamlanmadı." mesajı gösterilir (`06`, Bölüm 8). Kurulum ekranı ayrı bir rota değildir; kurulum tamamlanana kadar uygulamanın yerine gösterilir ve "Çıkış yap" düğmesi içerir. |
| BR-AUTH-08 | Şifre değiştirmeden önce kullanıcı mevcut şifresiyle yeniden doğrulanır. |
| BR-AUTH-09 | Yeni kayıtta uygulama, `users` kaydı sunucuya yazılana kadar kullanıcıyı hazır saymaz; rol kaydı ve diğer veriler ancak bundan sonra okunur. (Security Rules her istekte kullanıcının sunucudaki kaydına bakar; kayıt sunucuya ulaşmadan başlatılan okuma reddedilir.) Rol kaydı okunamazsa kurulum ekranı gösterilmez; kurulum ekranı yalnızca rol kaydı gerçekten yokken görünür. |

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Ad soyad | Zorunlu; 3–60 karakter | "Ad soyad en az 3 karakter olmalıdır." |
| E-posta | Zorunlu; e-posta biçimi | "Geçerli bir e-posta adresi girin." |
| Şifre (kayıt, yeni şifre) | Zorunlu; en az 8 karakter; en az bir harf ve bir rakam | "Şifre en az 8 karakter olmalı, en az bir harf ve bir rakam içermelidir." |
| Şifre tekrar | Şifre ile aynı | "Şifreler eşleşmiyor." |
| Şifre (giriş) | Zorunlu | "Bu alan zorunludur." |

## 7. Backend işlemleri

| İşlem | Yapılanlar | Gereken yetki |
|---|---|---|
| Kayıt | Authentication hesabı oluşturulur; görünen ad yazılır; `users/{uid}` oluşturulur | Yok (misafir) |
| Giriş | Authentication ile oturum açılır | Yok |
| Çıkış | Oturum kapatılır | Oturum |
| Şifre sıfırlama | Firebase sıfırlama e-postası gönderir | Yok |
| Şifre değiştirme | Yeniden doğrulama, sonra şifre güncelleme | Oturum |
| Oturum dinleme | `authStateProvider`, `currentUserProvider`, `currentRoleProvider`, `currentGymProvider` | Oturum |

## 8. Yetkilendirme

- S02, S03, S04 yalnızca oturum açmamış kullanıcıya açıktır; oturumu olan kullanıcı ana sayfasına yönlendirilir.
- S07 oturum açmış her kullanıcıya açıktır.
- `users` kaydının oluşturulma kuralı: `06`, Bölüm 6.2.

## 9. Hata durumları

Authentication hata kodlarının mesajları: `06`, Bölüm 2.5. Ek durumlar:

| Durum | Davranış |
|---|---|
| Kayıtta Authentication hesabı oluştu ama `users` kaydı yazılamadı | Hata mesajı gösterilir; sonraki açılışta BR-AUTH-05 uygulanır |
| Giriş sırasında bağlantı yok | "İnternet bağlantısı kurulamadı…" mesajı; form dolu kalır |
| Art arda hatalı giriş | Firebase'in `too-many-requests` hatası gösterilir |
| Şifre değiştirirken mevcut şifre yanlış (Ö2) | "Mevcut şifreniz hatalı." |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| USR | Profil düzenleme ve rol yönetimi `users` kaydını günceller; bu modül değişikliği canlı görür |
| GYM | `currentGymProvider` salonun tema rengini ve ayarlarını tüm uygulamaya sunar |
| DSH | Girişten sonra açılan ana sayfa role göre seçilir |
| Tümü | Diğer tüm modüller `currentUserProvider` ve `permissionsProvider`'ı kullanır |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-AUTH-01 | Geçerli bilgilerle kayıt olunur | Hesap açılır; `users` kaydı `member` rolüyle oluşur; S10 açılır |
| TC-AUTH-02 | Kayıtlı bir e-postayla yeniden kayıt denenir | "Bu e-posta adresiyle zaten bir hesap var." |
| TC-AUTH-03 | Kayıt formu boş, hatalı e-posta, kısa şifre ve eşleşmeyen şifreyle gönderilir | Her alanın altında kendi hata mesajı görünür; istek gönderilmez |
| TC-AUTH-04 | Doğru bilgilerle giriş yapılır | Rolün ana sayfası açılır |
| TC-AUTH-05 | Yanlış şifreyle giriş denenir | "E-posta ya da şifre hatalı." |
| TC-AUTH-06 | Uygulama kapatılıp yeniden açılır | Giriş istenmeden ana sayfa açılır |
| TC-AUTH-07 | Çıkış yapılır, sonra geri tuşuna basılır | Giriş ekranı kalır; korumalı ekrana dönülemez |
| TC-AUTH-08 | Şifre sıfırlama, kayıtlı ve kayıtsız e-postayla denenir | İkisinde de aynı bilgi mesajı görünür; kayıtlı adrese e-posta gelir |
| TC-AUTH-09 | Oturumu açık bir kullanıcı platform yöneticisi tarafından pasifleştirilir | Kullanıcının oturumu kapanır; giriş ekranında neden görünür |
| TC-AUTH-10 | Pasif hesapla giriş denenir | Giriş ekranında kalır; pasif hesap mesajı görünür |
| TC-AUTH-11 | Dört farklı roldeki hesapla sırayla giriş yapılır | Her biri kendi ana sayfasını ve alt menüsünü görür |
| TC-AUTH-12 | İnternet kapalıyken giriş denenir | Bağlantı hatası mesajı; uygulama çökmez |
| TC-AUTH-13 | Birim testi: doğrulayıcılar (e-posta, şifre, ad soyad) | Geçerli ve geçersiz girdilerde doğru sonuç |
| TC-AUTH-14 | Widget testi: giriş ve kayıt formları | Hata mesajları doğru alanlarda görünür |
| TC-AUTH-15 | Roller yüklüyken yeni bir hesap kayıt olur | Kayıttan hemen sonra üye ana sayfası açılır; "Sistem kurulumu henüz tamamlanmadı." mesajı görünmez |
