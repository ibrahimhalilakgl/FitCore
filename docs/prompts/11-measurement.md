# 11 – Vücut Ölçümü

**Amaç:** Üyenin vücut ölçümlerini tarihli olarak kaydetmek ve gelişimini grafikle göstermek; ölçümü üyenin kendisi ya da antrenörü girebilir.

**Bağlam:** P-2.5 `BodyMeasurement` modeli, P-2.9 `body_measurements` kuralları, P-1.4 `parseDecimal`, P-8.7 `TrainerClientRepository` ve S26 çerçevesi. Dayanılan dokümanlar: `modules/measurement.md` (tamamı), `docs/04` Bölüm 4.22, `docs/06` Bölüm 4.3 ve 6.2, `docs/05` Bölüm 7 ve 10.

**Karşılanan gereksinimler:** FR-MSR-01 – FR-MSR-07. **Ekranlar:** S21; S26'ya Ölçümler sekmesi.

## Promptlar

### P-11.1 – Ölçüm verisi ve hesapları
```text
lib/repositories/body_measurement_repository.dart: bir üyenin ölçümlerini canlı dinleme
(memberId ile; kayıtta gymId yoktur), ekleme, düzenleme, silme.
- Antrenör yalnızca etkin öğrencisinin ölçümlerini görebilir ve ona ölçüm ekleyebilir
  (BR-MSR-04).
- Ekleme: recordedBy oturumdaki kullanıcı; recordedByRole, kaydı giren üyenin kendisiyse
  "member", antrenörse "trainer" (BR-MSR-08).
Saf işlevler:
- chartPoints(measurements, metric): ölçüm tarihine göre eskiden yeniye (tarih, değer)
  noktaları; seçilen metriğin değeri olmayan ölçümler atlanır (BR-MSR-02, BR-MSR-06).
  Metrikler: kilo, yağ oranı, kas kütlesi, göğüs, bel, kalça, kol, bacak.
- canModify(measurement, currentUserId): yalnızca kaydı giren kişi için true (BR-MSR-03).
test/unit/measurement/ altında testleri yaz.
```

### P-11.2 – Ortak ölçüm görünümü ve formu
```text
lib/widgets/measurement_view.dart: MeasurementView(memberId). Üç bölüm:
- Özet kartı: son ölçümün tarihi ve değerleri.
- Grafik: metrik seçici ve fl_chart ile çizgi grafik (chartPoints). İki ölçümden azsa grafik
  yerine "Grafik için en az iki ölçüm gerekir."
- Geçmiş: ölçümler yeniden eskiye; satırda tarih, kilo, girilen diğer değerler ve kaydı kimin
  girdiği ("Siz", "Antrenörünüz" ya da "Üye"). Düzenleme ve silme yalnızca canModify true ise
  görünür.
Ölçüm formu (alt sayfa): ölçüm tarihi (varsayılan bugün; gelecekte olamaz, BR-MSR-01), kilo
(zorunlu),
yağ oranı, kas kütlesi, göğüs, bel, kalça, kol, bacak, not. Sayı alanları parseDecimal ile
okunur. Sınırlar modules/measurement.md Bölüm 6'dadır.
Boş durum: "Henüz ölçüm yok" — "İlk ölçümünüzü ekleyerek gelişiminizi takip etmeye başlayın."
Grafik dar ve geniş ekranda taşmamalı; eksen etiketleri docs/05 Bölüm 10'daki kısa tarih
biçimini kullansın.
test/widget/measurement/ altında form testini yaz.
```

### P-11.3 – Ekranlar
```text
- S21 Ölçümlerim: MeasurementView'i oturumdaki üyenin kimliğiyle gösterir; "Ölçüm ekle".
- S26 Öğrenci detayına "Ölçümler" sekmesini yaz: MeasurementView'i öğrencinin kimliğiyle
  gösterir; "Ölçüm ekle" antrenör adına kayıt oluşturur.
Ölçümler kişisel sağlık verisidir: salon yöneticisinin ve platform yöneticisinin ekranlarına
ölçümle ilgili hiçbir bileşen ekleme (FR-MSR-07, BR-MSR-05). Öğrenci ilişkisi sonlanmışsa "Bu üye artık
öğrenciniz değil." gösterilir.
```

### P-11.4 – Fark özeti (Ö2)
```text
Saf işlev difference(measurements, metric): ilk ve son ölçüm arasındaki fark; işaretiyle
("−3,2 kg", "+1,5 cm"). Özet kartında gösterilir. Artış ya da azalış renkle iyi-kötü olarak
yorumlanmaz (BR-MSR-07). Testini yaz.
```

## Kabul Kriterleri

- **AC-11.1** Girilmeyen isteğe bağlı ölçüler kayıtta yer almaz ve okunurken boş gelir (TC-MSR-01). — birim testi
- **AC-11.2** `chartPoints` noktaları eskiden yeniye sıralar ve seçilen metriğin değeri olmayan ölçümleri atlar (BR-MSR-06). — birim testi
- **AC-11.3** `canModify` yalnızca kaydı giren kullanıcı için true döner (BR-MSR-03). — birim testi
- **AC-11.4** Form kilo girilmeden, sınır dışı değerle ya da gelecekteki tarihle gönderilemez; alan altında hata görünür (TC-MSR-06). — widget testi
- **AC-11.5** "72,5" ve "72.5" aynı değer olarak kaydedilir (TC-MSR-02). — widget testi
- **AC-11.6** Üye yalnızca kiloyla ölçüm ekler; kayıt geçmişte "Siz" olarak görünür (TC-MSR-04). — widget testi, elle
- **AC-11.7** İkinci ölçümden sonra grafik çizilir; metrik değiştirilince grafik değişir (TC-MSR-05). — widget testi, elle
- **AC-11.8** Tek ölçüm varken grafik yerine bilgi metni görünür (TC-MSR-09). — widget testi
- **AC-11.9** Antrenörün eklediği ölçümü üye "Antrenörünüz" olarak görür ve düzenleyemez (TC-MSR-07). — widget testi, elle
- **AC-11.10** Öğrenci ilişkisi sonlanınca antrenör üyenin ölçümlerine erişemez; üye kayıtlarını görmeye devam eder (TC-MSR-10). — widget testi, kural testi, elle
- **AC-11.11** Kural testleri: RT-16, RT-17; başka üye adına ölçüm ekleme; başkasının girdiği ölçümü güncelleme — hepsi reddedilir (TC-MSR-11). Ayrıca uygulamanın ölçüm işlemlerinde yaptığı yazmalar ve sorgular emülatörde kurallardan geçer (olumlu senaryolar, `firestore-tests/tests/05-app-flows.test.js`). — kural testi

## Kapsam Dışı

- Cihaz bağlantısı, fotoğrafla takip, sağlık yorumu, hedef belirleme.
- Son kilo ölçümünün ana sayfada gösterilmesi (küme 13).

## Çıktılar

`lib/core/utils/measurement_utils.dart`, `lib/repositories/body_measurement_repository.dart`, `lib/providers/measurement/*`, `lib/widgets/measurement_view.dart`, `lib/widgets/measurement_form_sheet.dart`, `lib/screens/member/measurements_screen.dart`, `lib/screens/trainer/client_detail_screen.dart` (Ölçümler sekmesi), `test/unit/measurement/*`, `test/widget/measurement/*`
