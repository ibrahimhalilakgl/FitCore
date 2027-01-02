# 13 – Ana Sayfa ve Raporlama

**Amaç:** Her rolün uygulamayı açtığında gördüğü ana sayfayı ve salon yöneticisinin rapor ekranını yazmak.

**Bağlam:** Bu küme yeni koleksiyon ya da alan eklemez; önceki kümelerin repository'lerini kullanır: P-6.1 – P-6.6 (üyelik, ödeme), P-7.2 (giriş-çıkış), P-8.4 – P-8.7 (randevu, öğrenci), P-9.2 (program, bugünün günü), P-12.2 ve P-12.3 (zil rozeti, duyurular), P-5.2 – P-5.5 (başvurular, salonlar), P-3.4 (rol kabukları ve geçici ana sayfalar). Dayanılan dokümanlar: `modules/dashboard-reporting.md` (tamamı), `docs/05` Bölüm 1, 3, 5, 7 ve 10, `docs/06` Bölüm 4.

**Karşılanan gereksinimler:** FR-DSH-01 – FR-DSH-07. **Ekranlar:** S10, S22, S29, S37, S38.

## Promptlar

### P-13.1 – Rapor hesapları ve sayım sorguları
```text
lib/providers/dashboard/report_calculations.dart: saf işlevler.
- dateRangePresets(now): "Bu ay", "Geçen ay", "Son 3 ay" için başlangıç ve bitiş. "Bugün" ve
  ay sınırları cihazın yerel saatine göre belirlenir (BR-DSH-05).
- revenueByDay ve revenueByMonth(payments): yalnızca status "completed" olanlar; iptal
  edilenler katılmaz (BR-DSH-03).
- revenueByMethod(payments); salesByPackage(memberships) → paket adı, adet, tutar.
- visitsByDay(visits, range): kayıt olmayan günler sıfır olarak yer alır.
- appointmentsByTrainer(appointments) → antrenör, tamamlanan, gelmedi, iptal.
- activeMemberCount(memberships, now): geçerli üyelik tanımına göre (BR-DSH-04, BR-MBR-07).
İlgili repository'lere, kayıtların tamamını indirmeden toplama sorgusuyla (count) çalışan
sayım yöntemleri ekle: bekleyen başvuru, etkin ve askıdaki salon, toplam kullanıcı, role
göre kullanıcı, bugünkü giriş, antrenörün bekleyen talebi, antrenörün etkin öğrencisi.
Rapor sorguları gymId ve tarih aralığı koşulu içerir; aralık en fazla 366 gün, bir sorgu en
fazla 2000 kayıt okur (BR-DSH-07).
test/unit/dashboard/ altında testleri yaz.
```

### P-13.2 – Üye ana sayfası
```text
S10 ekranını modules/dashboard-reporting.md Bölüm 4'teki kart tablosuna göre yaz: karşılama,
üyelik (paket, kalan gün, durum; bitişe 7 gün ya da az kaldıysa uyarı rengi), "QR kodum"
düğmesi, doluluk (canlı), sıradaki randevu, bugünün antrenmanı (todaysDayNumber), son duyuru.
Her kart dokununca tablodaki ekranı açar.
Özel durumlar:
- Salonu olmayan üye: kartlar yerine "Henüz bir salona bağlı değilsiniz" — "Salon seç";
  altında "Salon sahibi misiniz? Salon başvurusu yapın".
- Salonu var, üyeliği yok: üyelik kartında "Etkin üyeliğiniz yok. Üyelik için salon
  yönetimine başvurun."
Üst çubuk: salonun adı ve P-12.2'deki zil rozeti.
Her kartın kendi provider'ı olsun: kartlar birbirinden bağımsız yüklenir; biri hata verirse
yalnızca o kart hata durumunu gösterir. Bir kart, hedef ekranını açmaya yetkisi olmayan
kullanıcıya gösterilmez (BR-DSH-02).
```

### P-13.3 – Antrenör ana sayfası
```text
S22 ekranını kart tablosuna göre yaz: karşılama, bugünkü randevular (saat sırasıyla),
bekleyen talep sayısı, etkin öğrenci sayısı, puanım (ortalama ve değerlendirme sayısı;
değerlendirme yoksa "Henüz değerlendirme yok"), işaretlenmeyi bekleyen randevu sayısı, son
duyuru.
Müsaitlik tanımlamamış antrenöre bilgi bandı: "Müsaitlik saatlerinizi tanımlayın; üyeler
ancak o zaman randevu isteyebilir."
P-13.2'deki bağımsız kart ve yetki kuralları burada da geçerlidir.
```

### P-13.4 – Salon ana sayfası
```text
S29 ekranını kart tablosuna göre yaz: içeride (canlı; kişi / kapasite ve doluluk etiketi),
etkin üye sayısı, bugünkü giriş sayısı, bu ayın geliri, üyelik bekleyenler (salona katılmış,
hiç üyeliği olmayan ilk 5 kullanıcı; BR-MBR-19), yakında bitecekler (ilk 5; BR-MBR-18), hızlı
işlemler ("Giriş-çıkış", "Üyeler", "Paketler").
Ekran açıldığında üyelik modülünün iki toplu güncellemesini tetikle (BR-MBR-11, BR-MBR-13).
Paketi olmayan salona bilgi bandı: "Üyelik verebilmek için önce paket tanımlayın."
Bu ekranda üyelerin ölçüm, program ve takviye verisi kullanılmaz (BR-DSH-08).
```

### P-13.5 – Yönetici ana sayfası
```text
S38 ekranını kart tablosuna göre yaz: bekleyen başvuru sayısı (sıfırdan büyükse vurgulu),
etkin ve askıdaki salon sayısı, toplam kullanıcı sayısı, role göre kullanıcı dağılımı
(fl_chart ile çubuk grafik), en yeni 5 başvuru. Sayılar toplama sorgularıyla okunur.
roles koleksiyonu boşsa P-3.6'daki kurulum adımı gösterilmeye devam eder.
```

### P-13.6 – Salon raporları
```text
S37 ekranını yaz: tarih aralığı seçici (Bu ay varsayılan, Geçen ay, Son 3 ay, Özel aralık);
özet kartları (toplam gelir, yeni üyelik sayısı, toplam giriş sayısı, tamamlanan randevu
sayısı); altında modules/dashboard-reporting.md Bölüm 4'teki rapor tablosundaki altı rapor:
gelir (çubuk grafik; 31 güne kadar günlük, daha uzun aralıkta aylık), ödeme yöntemine göre
gelir (tablo), yeni üyelikler (çubuk grafik), pakete göre satış (tablo), girişler (çizgi
grafik), antrenör başına randevu (tablo).
- Raporlar ekran açıldığında ve aralık değiştiğinde bir kez hesaplanır; aşağı çekilerek
  yenilenir (BR-DSH-06).
- Veri yoksa her rapor "Bu aralıkta kayıt yok" gösterir. Sınır aşılırsa "Seçilen aralık çok
  geniş; daha kısa bir aralık seçin."
- Eksen etiketleri docs/05 Bölüm 10'daki tarih ve para biçimlerini kullanır.
- 360 dp'de tek sütun, 600 dp ve üstünde iki sütun.
```

## Kabul Kriterleri

- **AC-13.1** Gelir toplamına iptal edilen ödemeler katılmaz; güne ve aya göre toplamlar doğrudur (BR-DSH-03, TC-DSH-01). — birim testi
- **AC-13.2** `visitsByDay` kayıt olmayan günleri sıfır olarak içerir (TC-DSH-02). — birim testi
- **AC-13.3** `appointmentsByTrainer` durumlara göre doğru sayıları verir (TC-DSH-03). — birim testi
- **AC-13.4** Tarih ön ayarları doğru başlangıç ve bitişi üretir; yıl sınırında "Geçen ay" doğrudur (TC-DSH-04). — birim testi
- **AC-13.5** `activeMemberCount`, durumu `active` ama bitişi geçmiş üyeliği saymaz (BR-DSH-04). — birim testi
- **AC-13.6** Bir kart hata verdiğinde diğer kartlar çalışmaya devam eder. — widget testi
- **AC-13.7** Salonsuz üye ana sayfada salon seçme çağrısını görür (TC-DSH-06). — widget testi
- **AC-13.8** Dört rolün her biri kendi ana sayfasını görür (TC-DSH-05). — elle
- **AC-13.9** Üyeye üyelik verilince üye ana sayfasındaki üyelik kartı yenileme gerektirmeden güncellenir (TC-DSH-07). — widget testi, elle
- **AC-13.10** Bir üye giriş yapınca salon ana sayfasında "İçeride" ve "Bugünkü giriş", üye ana sayfasında doluluk artar (TC-DSH-08). — widget testi, elle
- **AC-13.11** Ödeme kaydedilip iptal edilince "Bu ayın geliri" önce artar, sonra azalır (TC-DSH-09). — widget testi, elle
- **AC-13.12** Rapor ekranında her ön ayar ve özel aralık, özet kartlarını, grafikleri ve tabloları değiştirir; verisiz aralıkta "Bu aralıkta kayıt yok" görünür (TC-DSH-10, TC-DSH-11). — widget testi, elle
- **AC-13.13** Yönetici ana sayfasındaki sayılar Firestore'daki gerçek sayılarla aynıdır (TC-DSH-12). — widget testi, elle
- **AC-13.14** Antrenör rolünden `client.manage_own` yetkisi kaldırılınca "Etkin öğrenciler" kartı görünmez (BR-DSH-02, TC-DSH-13). — widget testi, elle
- **AC-13.15** Ana sayfalar 360 dp ve 840 dp genişlikte, dikey ve yatay konumda taşmaz (TC-DSH-14). — widget testi, elle
- **AC-13.16** Yönlendiricide `PlaceholderScreen` kullanan Ö1 ekranı kalmamıştır; kalan Ö2 ekranları raporda listelenmiştir. — birim testi, elle
- **AC-13.17** Kural testleri: uygulamanın ana sayfa sayımları ve rapor sorguları emülatörde kurallardan geçer; başka salonun raporu, başka antrenörün sayımı ve salon yöneticisinin platform sayımları reddedilir (`firestore-tests/tests/05-app-flows.test.js`). — kural testi

## Kapsam Dışı

- Raporu dosyaya aktarma, salonlar arası karşılaştırma, tahmin.

## Çıktılar

`lib/providers/dashboard/*`, `lib/widgets/dashboard_card.dart`, `lib/widgets/report_charts.dart`, `lib/core/utils/report_limits.dart`, `lib/repositories/trainer_review_repository.dart`, `lib/screens/member/member_home_screen.dart`, `lib/screens/trainer/trainer_home_screen.dart`, `lib/screens/gym/gym_home_screen.dart`, `lib/screens/admin/admin_home_screen.dart`, `lib/screens/gym/reports_screen.dart`, ilgili repository'lere sayım yöntemleri, `test/unit/dashboard/*`, `test/widget/dashboard/*`
