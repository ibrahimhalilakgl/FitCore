# Modül: Üyelik ve Ödeme (MBR)

| | |
|---|---|
| **Doküman sürümü** | 0.1 |
| **Son güncelleme** | 2026-12-09 |
| **Dayandığı dokümanlar** | `02` Bölüm 3.4, `04` Bölüm 4.6–4.8, `05`, `06` |
| **Prompt dokümanı** | `prompts/06-membership.md` |

## 1. Amaç ve kapsam

Salonun üyelik paketlerini tanımlaması, üyelerine üyelik vermesi ve bu üyeliklerin ömrünü (yenileme, dondurma, iptal, sürenin dolması) yönetmesi; ödemelerin kaydedilmesi; üyenin kendi üyeliğini ve kalan süresini görmesi.

| Kapsam içi | Kapsam dışı |
|---|---|
| Paket tanımlama | Çevrimiçi ödeme alma |
| Üyelik verme, yenileme, dondurma, iptal | Taksit ve borç takibi |
| Kalan gün hesabı, yakında bitecekler listesi | Fatura ve makbuz üretimi |
| Ödeme kaydı ve ödeme iptali | Para iadesi işlemi |
| Üyelik hatırlatma bildirimi | Otomatik (zamanlanmış) hatırlatma |

## 2. Gereksinimler

FR-MBR-01 – FR-MBR-13 (`02`, Bölüm 3.4).

## 3. Veri

| Koleksiyon | Kullanım |
|---|---|
| `membership_packages` | Salon yöneticisi yönetir; üyelik verirken seçilir |
| `memberships` | Üyelik kayıtları |
| `payments` | Ödeme kayıtları |
| `users` | Salonun kullanıcıları listelenir |
| `gyms` | `settings.freezeMaxDays` okunur |
| `notifications`, `audit_logs` | Üyelik bildirimleri ve işlem kayıtları |

Üyelik hesaplarının tamamı `core/utils/membership_utils.dart` içinde saf işlevler olarak yazılır ve birim testleriyle doğrulanır.

## 4. Ekranlar

### S31 – Paketler

- Salonun paketleri listelenir; etkin olanlar üstte. Satır: ad, süre, fiyat, pasifse "Pasif" etiketi.
- "Paket ekle" ve satıra dokununca düzenleme, alt sayfada açılır: ad, açıklama, süre (gün), fiyat, etkin anahtarı.
- Boş durum: "Henüz paket tanımlamadınız" — "Üyelik verebilmek için önce paket ekleyin." — "Paket ekle".

### S32 – Üyeler

- Salona bağlı, rolü `member` olan kullanıcılar ada göre listelenir.
- Arama: ada göre. Süzgeç: Tümü, Etkin, Yakında bitecek, Dondurulmuş, Süresi dolmuş, Üyeliği yok. "Etkin" süzgeci yakında bitecek üyelikleri de kapsar.
- Satır: avatar, ad, durum etiketi; etkin üyelikte kalan gün.
- Ekran açıldığında BR-MBR-13 (süresi dolanların işaretlenmesi) ve BR-MBR-11 (dondurma hakkı dolanların devam ettirilmesi) uygulanır.
- Boş durum: "Salonunuza katılan üye yok" — "Kullanıcılar uygulamadan salonunuzu seçerek katılır."

### S33 – Üye detayı

- Üst bölüm: ad, e-posta, telefon.
- **Üyelik kartı:** paket, başlangıç, bitiş, kalan gün, durum. İşlemler duruma göre gösterilir:

  | Üyeliğin durumu | Gösterilen işlemler |
  |---|---|
  | Üyelik yok ya da süresi dolmuş | "Üyelik ver" (S34) |
  | Etkin | "Yenile" (S34), "Dondur", "İptal et", bitişine 7 gün ya da az kaldıysa "Hatırlat" |
  | Dondurulmuş | "Devam ettir", "İptal et" |

- **Ödemeler:** yeniden eskiye liste; "Ödeme ekle" (alt sayfa: tür, tutar, yöntem, not); satırda "İptal et" (neden zorunlu). İptal edilen ödeme üstü çizili ve "İptal edildi" etiketiyle gösterilir.
- **Son girişler:** son 10 giriş-çıkış kaydı.
- **Geçmiş üyelikler:** önceki üyelik kayıtları.
- "Antrenör yap" işlemi (`modules/user-role-management.md`, BR-USR-04).

### S34 – Üyelik ve ödeme formu

- Alanlar: paket (etkin paketler), başlangıç tarihi, bitiş tarihi (hesaplanır, salt okunur).
- "Ödeme al" anahtarı açıkken: tutar (varsayılan paket fiyatı), yöntem, not.
- Yenilemede başlangıç tarihi BR-MBR-06'ya göre doldurulur ve değiştirilemez.
- Gönder düğmesi: "Üyelik ver" ya da "Üyeliği yenile".

### S14 – Üyeliğim

- Etkin üyelik kartı: paket adı, kalan gün (büyük ve halka göstergeyle), başlangıç ve bitiş tarihi, durum etiketi.
- Bitişine 7 gün ya da az kaldıysa uyarı bandı: "Üyeliğiniz {n} gün sonra bitiyor."; bitiş günündeyse "Üyeliğiniz bugün bitiyor."
- Dondurulmuşsa: "Üyeliğiniz {tarih} tarihinde donduruldu." bilgisi. Henüz başlamamışsa: "Üyeliğiniz {tarih} tarihinde başlıyor." bilgisi.
- Geçmiş üyelikler ve ödemeler iki ayrı liste.
- Boş durum: "Etkin üyeliğiniz yok" — "Üyelik için salonunuzun yönetimine başvurun."

## 5. İş kuralları

| No | Kural |
|---|---|
| BR-MBR-01 | Paket silinmez, pasifleştirilir. Pasif paket yeni satışta seçilemez. Paket değişikliği satılmış üyelikleri etkilemez; üyelik paket adını, süresini ve fiyatını kopyalar. |
| BR-MBR-02 | Aynı salonda aynı adla iki etkin paket olamaz. |
| BR-MBR-03 | Bitiş tarihi = başlangıç tarihi + süre − 1 gün; bitiş gününün son anıdır. Örnek: 1 Ocak'ta başlayan 30 günlük üyelik 30 Ocak 23:59'da biter. |
| BR-MBR-04 | Yeni üyeliğin başlangıç tarihi bugün ya da en fazla 30 gün sonrası olabilir. |
| BR-MBR-05 | Bir üyenin tarih aralıkları çakışan iki üyeliği olamaz. Üyelik verilmeden önce üyenin `active` ve `frozen` üyelikleri sorgulanır; çakışma varsa işlem yapılmaz. |
| BR-MBR-06 | Yenilemede yeni üyelik, mevcut üyeliğin bitişini izleyen gün başlar. Mevcut üyelik bitmişse bugün başlar. Üyenin ileri tarihli bir üyeliği de varsa bitişi en geç olan `active` üyelik esas alınır. Yenilemede BR-MBR-04'teki 30 gün sınırı uygulanmaz. |
| BR-MBR-07 | **Geçerli üyelik** tanımı: `status == active` ve `startDate ≤ şimdi ≤ endDate`. Giriş-çıkış, randevu ve ana sayfa bu tanımı kullanır; yalnızca `status` alanına bakılmaz (FR-MBR-13). |
| BR-MBR-08 | Kalan gün = bitiş ile şimdi arasındaki süre, tam güne yukarı yuvarlanır; bitiş günü içinde 1, bitiş geçtiyse 0'dır. Dondurulmuş üyelikte kalan gün, dondurma başlangıcındaki değerdir. Metin olarak (`05`, Bölüm 10): bitiş günündeki üyelik "Bugün bitiyor", süresi dolmuş üyelik "{n} gün önce bitti", diğerleri "{n} gün kaldı" yazar. |
| BR-MBR-09 | Dondurma yalnızca geçerli üyeliğe uygulanır. Kalan dondurma hakkı = `settings.freezeMaxDays − frozenDaysUsed`; sıfırsa dondurulamaz. Dondurulunca `status = frozen`, `freezeStartDate = şimdi`. |
| BR-MBR-10 | Devam ettirmede dondurulan gün sayısı = dondurma başlangıcından bugüne geçen gün (en az 1), kalan dondurma hakkıyla sınırlı. `endDate` bu kadar gün ileri alınır, `frozenDaysUsed` aynı kadar artar, `status = active`, `freezeStartDate` temizlenir. |
| BR-MBR-11 | Dondurma hakkı dolmuş dondurulmuş üyelikler, salon yöneticisi S29 ya da S32'yi açtığında BR-MBR-10'a göre devam ettirilir. |
| BR-MBR-12 | İptal nedeni zorunludur. İptal edilen üyelik geri alınamaz. İptal, ödeme kaydını değiştirmez; gerekiyorsa ödeme ayrıca iptal edilir. |
| BR-MBR-13 | Salon yöneticisi S29 ya da S32'yi açtığında, `status == active` ve `endDate < şimdi` olan üyelikler toplu yazmayla `expired` yapılır. |
| BR-MBR-14 | Üyelik verme tek toplu yazmadır: `memberships`; "Ödeme al" açıksa `payments`; üyeye `membership_granted` bildirimi; `membership.created` işlem kaydı. |
| BR-MBR-15 | Ödeme tutarı sıfırdan büyük olmalıdır. Ücretsiz üyelik için "Ödeme al" kapatılır; ödeme kaydı oluşmaz. |
| BR-MBR-16 | Ödeme silinemez ve tutarı değiştirilemez. İptal edilirken neden zorunludur; iptal edilen ödeme raporlarda gelire katılmaz. Ödeme iptali `payment.voided` işlem kaydı oluşturur. |
| BR-MBR-17 | Hatırlatma yalnızca bitişine 7 gün ya da az kalmış geçerli üyelik için gönderilebilir ve aynı üyelik için 24 saatte bir kez gönderilir (`lastReminderAt`). Hatırlatma, `membership_expiring` bildirimi ile `lastReminderAt` güncellemesinden oluşan tek toplu yazmadır. |
| BR-MBR-18 | "Yakında bitecek" = geçerli üyelik ve kalan gün ≤ 7. |
| BR-MBR-19 | Üyeliği yok sayılan kullanıcı: geçerli, dondurulmuş ya da ileri tarihli üyeliği olmayan salon üyesi. Salon ana sayfasındaki "üyelik bekleyenler" listesi bu kullanıcılardan, hiç üyelik kaydı olmayanları gösterir. |
| BR-MBR-20 | Dondurma, devam ettirme ve iptal işlemleri üyeye bildirim ve işlem kaydı oluşturur (aynı toplu yazmada). |

S32'de liste sayfalama yerine sınırla (en fazla 500 üye) okunur; üyelerin durumu, salonun `active`, `frozen` ve `expired` üyelikleriyle istemcide eşleştirilerek belirlenir. (`expired` üyelikler de okunur; yoksa süresi dolmuş üye, hiç üyeliği olmayandan ayırt edilemez.)

**Durum etiketi** (S32, S33, S14) şu sırayla belirlenir: geçerli üyeliği olan "Etkin", kalan günü 7 ya da azsa "Yakında bitecek"; dondurulmuş üyeliği olan "Dondurulmuş"; yalnızca ileri tarihli (henüz başlamamış) üyeliği olan "Etkin" sayılır ve kalan gün yerine "{tarih} tarihinde başlıyor" yazar; bunların hiçbiri yokken süresi dolmuş üyeliği olan "Süresi dolmuş"; hiçbiri olmayan "Üyeliği yok".

## 6. Doğrulama kuralları

| Alan | Kural | Mesaj |
|---|---|---|
| Paket adı | Zorunlu; 2–40 karakter; salonda benzersiz | "Paket adı 2 ile 40 karakter arasında olmalıdır."; "Bu adla etkin bir paket zaten var." |
| Paket açıklaması | İsteğe bağlı; en fazla 200 karakter | "En fazla 200 karakter girebilirsiniz." |
| Süre | Zorunlu; 1–730 gün | "Değer 1 ile 730 arasında olmalıdır." |
| Fiyat | Zorunlu; 0–1.000.000 | "Geçerli bir fiyat girin." |
| Başlangıç tarihi | Zorunlu; bugün ile bugün + 30 gün arası | "Başlangıç tarihi bugün ya da en fazla 30 gün sonrası olabilir." |
| Ödeme tutarı | "Ödeme al" açıksa zorunlu; 0'dan büyük | "Tutar sıfırdan büyük olmalıdır." |
| Ödeme yöntemi | "Ödeme al" açıksa zorunlu | "Bu alan zorunludur." |
| Not | İsteğe bağlı; en fazla 200 karakter | "En fazla 200 karakter girebilirsiniz." |
| İptal nedeni (üyelik, ödeme) | Zorunlu; 5–200 karakter | "İptal nedeni en az 5 karakter olmalıdır." |

## 7. Backend işlemleri

| İşlem | Yazılan kayıtlar | Gereken yetki |
|---|---|---|
| Paket ekleme, düzenleme, pasifleştirme | `membership_packages` | `package.manage` |
| Üye listesi | `users`, `memberships` okunur | `membership.manage`, `user.read_gym` |
| Üyelik verme, yenileme | `memberships`, `payments` (isteğe bağlı), `notifications`, `audit_logs` | `membership.manage`, ödeme varsa `payment.manage` |
| Dondurma, devam ettirme | `memberships`, `notifications`, `audit_logs` | `membership.manage` |
| İptal | `memberships`, `notifications`, `audit_logs` | `membership.manage` |
| Süresi dolanları işaretleme | `memberships` (toplu) | `membership.manage` |
| Hatırlatma gönderme | `memberships` (`lastReminderAt`), `notifications` | `membership.manage` |
| Ödeme ekleme | `payments` | `payment.manage` |
| Ödeme iptali | `payments`, `audit_logs` | `payment.manage` |
| Üyenin kendi üyelik ve ödemelerini görmesi | `memberships`, `payments` okunur | `membership.read_own`, `payment.read_own` |

## 8. Yetkilendirme

- `membership_packages`, `memberships`, `payments` kuralları: `06`, Bölüm 6.2.
- Üyelik oluşturulurken kural, üyenin o salona bağlı olduğunu ve salonun `active` olduğunu denetler.
- Üyelik güncellemesinde `gymId`, `memberId`, `packageId`, `price` ve `startDate` değiştirilemez.

## 9. Hata durumları

| Durum | Mesaj |
|---|---|
| Çakışan üyelik | "Üyenin bu tarihlerde zaten bir üyeliği var." |
| Etkin paket yok | "Üyelik verebilmek için önce etkin bir paket tanımlayın." |
| Seçilen paket bu arada pasifleştirilmiş | "Bu paket artık satışta değil." |
| Dondurma hakkı kalmamış | "Bu üyeliğin dondurma hakkı kalmadı." |
| Geçerli olmayan üyelik dondurulmak istenir | "Yalnızca geçerli üyelikler dondurulabilir." |
| Dondurulmuş olmayan üyelik devam ettirilmek istenir | "Yalnızca dondurulmuş üyelikler devam ettirilebilir." |
| Süresi dolmuş ya da iptal edilmiş üyelik iptal edilmek istenir | "Bu üyelik zaten sona ermiş." |
| Bitişine 7 günden fazla kalan ya da geçerli olmayan üyelik için hatırlatma | "Hatırlatma yalnızca bitişine 7 gün ya da az kalan üyelik için gönderilebilir." |
| 24 saat içinde ikinci hatırlatma | "Bu üyeye son 24 saat içinde hatırlatma gönderildi." |
| İptal edilmiş ödeme yeniden iptal edilmek istenir | "Bu ödeme zaten iptal edilmiş." |
| Kullanıcı bu arada salondan ayrılmış | "Bu kullanıcı artık salonunuza bağlı değil." |

## 10. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| GYM | Dondurma hakkı salon ayarından okunur; salon detayında paketler gösterilir |
| VIS | Girişte geçerli üyelik aranır (BR-MBR-07) |
| APT | Randevu talebi geçerli üyelik ister |
| NTF | Üyelik bildirimleri |
| DSH | Kalan gün üye ana sayfasında; gelir, üyelik bekleyenler ve yakında bitecekler salon ana sayfasında ve raporlarda |
| USR | "Antrenör yap" işlemi S33'ten başlatılır |

## 11. Test senaryoları

| No | Senaryo | Beklenen sonuç |
|---|---|---|
| TC-MBR-01 | Birim testi: bitiş tarihi hesabı (BR-MBR-03) | 30 günlük üyelik 30. günün sonunda biter |
| TC-MBR-02 | Birim testi: kalan gün (BR-MBR-08) | Etkin, bugün biten, dondurulmuş ve süresi dolmuş üyelikte doğru değer |
| TC-MBR-03 | Birim testi: geçerli üyelik (BR-MBR-07) | `status: active` ama bitişi geçmiş üyelik geçerli sayılmaz |
| TC-MBR-04 | Birim testi: dondurma ve devam (BR-MBR-09, BR-MBR-10) | Bitiş doğru gün kadar ileri alınır; hak aşılmaz |
| TC-MBR-05 | Birim testi: çakışma denetimi (BR-MBR-05) | Çakışan aralık reddedilir, bitişik aralık kabul edilir |
| TC-MBR-06 | Paket eklenir, düzenlenir, pasifleştirilir | Liste güncellenir; pasif paket S34'te görünmez |
| TC-MBR-07 | Üyeliği olmayan üyeye ödemeyle üyelik verilir | Üyelik ve ödeme oluşur; üye bildirim alır ve ana sayfasında kalan günü görür; işlem kaydı oluşur |
| TC-MBR-08 | "Ödeme al" kapalıyken üyelik verilir | Üyelik oluşur, ödeme kaydı oluşmaz |
| TC-MBR-09 | Etkin üyeliği olan üyeye çakışan tarihle üyelik verilmeye çalışılır | "Üyenin bu tarihlerde zaten bir üyeliği var." |
| TC-MBR-10 | Etkin üyelik yenilenir | Yeni üyelik eskisinin bitişini izleyen gün başlar |
| TC-MBR-11 | Üyelik dondurulur, sonra devam ettirilir | Durum ve bitiş tarihi BR-MBR-10'a göre değişir; üye iki bildirim alır |
| TC-MBR-12 | Dondurma hakkı sıfır olan salonda dondurma denenir | "Bu üyeliğin dondurma hakkı kalmadı." |
| TC-MBR-13 | Üyelik nedensiz iptal edilmeye çalışılır, sonra nedenle iptal edilir | İlkinde hata; ikincisinde durum `cancelled` olur |
| TC-MBR-14 | Ödeme iptal edilir | Ödeme "İptal edildi" görünür; rapordaki gelir azalır; kayıt silinmez |
| TC-MBR-15 | Bitişi geçmiş `active` üyelik varken S32 açılır | Üyelik `expired` olur; üye "Süresi dolmuş" süzgecinde görünür |
| TC-MBR-16 | Bitişine 5 gün kalan üyeye iki kez hatırlatma gönderilir | İlki bildirim oluşturur; ikincisi 24 saat uyarısı verir |
| TC-MBR-17 | S32'de her süzgeç ve arama denenir | Yalnızca eşleşen üyeler listelenir |
| TC-MBR-18 | Üye S14'ü açar | Kendi üyeliğini, geçmişini ve ödemelerini görür |
| TC-MBR-19 | Rules testleri: RT-06, RT-07, RT-08, RT-25 | Tümü reddedilir |
