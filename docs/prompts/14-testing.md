# 14 – Test ve Teslim

**Amaç:** Her prompt kümesinin kabul kriterlerini doğrulamak, doküman ile kodun tutarlılığını denetlemek ve teslim paketini hazırlamak.

**Bağlam:** P-1 … P-13'ün tamamı. Dayanılan dokümanlar: `docs/02` (tamamı), `docs/06` Bölüm 9, tüm modül dokümanlarının "Test senaryoları" bölümleri, `prompts/README.md` Bölüm 5, `prompts/prompt-log.md`.

**Karşılanan gereksinimler:** Tümü.

## Test hesapları

Aşağıdaki hesaplar uygulamadan kayıt olunarak oluşturulur; şifreler hiçbir dosyaya yazılmaz.

| Hesap | Rol | Salon |
|---|---|---|
| Platform yöneticisi | `super_admin` | — |
| Salon yöneticisi A | `gym_owner` | Salon A |
| Salon yöneticisi B | `gym_owner` | Salon B |
| Antrenör A | `trainer` | Salon A |
| Üye A1, Üye A2 | `member` | Salon A |
| Üye B1 | `member` | Salon B |
| Salonsuz üye | `member` | — |

İkinci salon, bir salonun verisinin diğerinden görünmediğini doğrulamak içindir.

## Promptlar

### P-14.1 – Otomatik testlerin tamamlanması
```text
flutter analyze, flutter test ve firestore-tests içindeki kural testlerini çalıştır.
- docs/prompts/ altındaki 01–13 numaralı kümelerde "birim testi", "widget testi" ya da
  "kural testi" ile işaretli her kabul kriteri için adı o kriterin koduyla başlayan bir test
  bulunduğunu doğrula; eksikleri yaz.
- docs/06 Bölüm 9'daki RT-01 – RT-25'in her biri için bir kural testi bulunduğunu doğrula.
- Modül dokümanlarındaki her iş kuralının (BR) kodda "// BR-..." açıklamasıyla işaretli bir
  uygulaması olduğunu doğrula; bulamadıklarını listele.
- Modül dokümanlarındaki "Birim testi" ve "Widget testi" ile başlayan her test senaryosunun
  (TC) bir kabul kriteri testiyle karşılandığını doğrula.
- Geçmeyen her testi düzelt. Düzeltme bir iş kuralını değiştiriyorsa önce dokümanı
  güncellemem gerektiğini bildir; kendin karar verme.
Sonuçta bir tablo ver: kabul kriteri, test dosyası, durum.
```

### P-14.2 – Doküman ve kod tutarlılık denetimi
```text
Kod ile dokümanları karşılaştır ve farkları listele; hiçbir farkı sessizce düzeltme:
- collections.dart ↔ docs/04 Bölüm 3
- modellerin alanları ↔ docs/04 Bölüm 4
- enum değerleri ↔ docs/04 Bölüm 5
- permissions.dart ve assets/seed/roles.json ↔ docs/06 Bölüm 4
- firestore.rules ↔ docs/06 Bölüm 6.2 – 6.4
- route_names.dart ↔ docs/05 Bölüm 8
- firestore.indexes.json ↔ docs/04 Bölüm 7
- pubspec.yaml paketleri ↔ docs/03 Bölüm 9
- her kod dosyasının ilk satırındaki prompt numarası ↔ docs/prompts/ altındaki "Çıktılar"
Her fark için hangisinin doğru olduğuna ben karar vereceğim; karar verene kadar değişiklik
yapma.
```

### P-14.3 – Uçtan uca senaryolar ve salonlar arası yalıtım
```text
Bana adım adım izleyeceğim bir test listesi hazırla; her adımda hangi hesapla ne yapacağımı
ve ne görmem gerektiğini yaz:
- docs/02 Bölüm 5'teki altı akış, yukarıdaki test hesaplarıyla baştan sona.
- Yalıtım: Salon yöneticisi A, Antrenör A ve Üye A1 hesaplarıyla Salon B'ye ait hiçbir üye,
  üyelik, ödeme, randevu, duyuru ve salona özel katalog kaydının görünmediği.
- Durumlar: her veri ekranında yükleniyor, hata (uçak modu açılarak) ve boş durumları; 360 dp
  ve 840 dp genişlikte, dikey ve yatay konumda taşma olmaması; koyu temada okunabilirlik.
- Kabul kriterlerinde "elle" işaretli maddeler.
Ben denedikçe sonuçları sana bildireceğim; bulduğum hataları düzelt. Benim denemediğim bir
senaryoyu denenmiş gibi yazma.
```

### P-14.4 – Test raporu ve izlenebilirlik
```text
- docs/test-report.md: otomatik test sayıları ve sonuçları; her AC ve RT maddesinin durumu
  (geçti, kaldı, denenmedi); bulunan hatalar ve düzeltmeleri; bilinen açık sorunlar;
  yapılmayan Ö2 gereksinimleri "kapsam dışı bırakılanlar" başlığında.
- docs/traceability.md: docs/02'deki her gereksinim (FR) için karşılayan ekran, prompt
  (P-x.y), kod dosyaları ve kabul kriterleri (AC-x.y).
- docs/prompts/README.md Bölüm 5'teki tabloda her kümenin gerçek dosya adlarını, durumunu ve
  günlük numarasını güncelle.
"Geçti" yalnızca gerçekten çalıştırılıp geçen test için yazılır.
```

### P-14.5 – Teslim paketi
```text
- flutter build apk --release ile yayın APK'sı üret.
- README.md dosyasını tamamla: projenin tanımı, özellik ↔ prompt tablosu, ekran görüntüleri
  için bölüm, kurulum ve çalıştırma, test hesaplarının rolleri (şifresiz), kalite kapısı
  komutları, doküman haritası.
- Yapılmayan Ö2 gereksinimlerini docs/02 ve docs/05'te işaretle.
```

## Kabul Kriterleri

- **AC-14.1** `flutter analyze` 0 sorun; `flutter test` ve kural testlerinin tamamı yeşil. — komut
- **AC-14.2** 01–13 numaralı kümelerde otomatik doğrulanacak her kabul kriterinin, adı kriter koduyla başlayan bir testi vardır. — elle
- **AC-14.3** RT-01 – RT-25'in her birinin bir kural testi vardır. — elle
- **AC-14.4** Tutarlılık denetimindeki farkların tamamı giderilmiş ya da gerekçesiyle belgelenmiştir. — elle
- **AC-14.5** Her kod dosyasının ilk satırında üretildiği promptun numarası vardır. — elle
- **AC-14.6** `docs/02` Bölüm 5'teki altı akış uçtan uca çalışır. — elle
- **AC-14.7** Salonlar arası yalıtım doğrulanmıştır: bir salonun kullanıcısı diğer salonun hiçbir kaydını göremez. — elle, kural testi
- **AC-14.8** `docs/test-report.md` ve `docs/traceability.md` yazılmıştır; `prompts/README.md` Bölüm 5 günceldir. — elle
- **AC-14.9** Ödevin zorunlu kriterleri sağlanır: en az 15 koleksiyon, en az 15 ekran, online backend, kimlik doğrulama, backend'de yetkilendirme, çoklu rol, Android'de çalışan uygulama (`docs/01`, Bölüm 8). — elle
- **AC-14.10** Yayın APK'sı üretilmiş ve emülatörde ya da telefonda açılmıştır. — elle

## Kapsam Dışı

- Yeni özellik eklemek. Bu kümede yalnızca test, düzeltme ve belgeleme yapılır.

## Çıktılar

`docs/test-report.md`, `docs/traceability.md`, güncellenmiş `docs/prompts/README.md` ve `README.md`, eksik testler, yayın APK'sı
