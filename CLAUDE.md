# YeniFit – Yapay Zekâ Çalışma Kuralları

Bu depo bir dönem projesidir ve Prompt Driven Development (PDD) ile geliştirilir: önce doküman ve prompt yazılır, kod o prompttan üretilir. Bu dosya, depoda çalışan yapay zekâ aracının her oturumda uyacağı kalıcı kuralları içerir; `docs/prompts/README.md` Bölüm 4'teki "genel kurallar"ın karşılığıdır.

## Proje

YeniFit – Spor Salonu ve Kişisel Antrenör (PT) Yönetim Sistemi. Flutter + Firebase (Authentication, Firestore, Security Rules). Çok salonlu yapı, dört rol. Genel bakış: `docs/01-project-overview.md`.

## Bağlayıcı dokümanlar

| Konu | Doküman |
|---|---|
| Ne yapılacak (numaralı gereksinimler) | `docs/02-functional-requirements.md` |
| Mimari, klasör yapısı, kodlama standartları, paketler | `docs/03-technical-architecture.md` |
| Koleksiyonlar, alanlar, enum değerleri, dizinler | `docs/04-database-design.md` |
| Tema, ortak bileşenler, ekran listesi ve rotalar | `docs/05-ui-ux-guidelines.md` |
| Roller, yetki kodları, Security Rules tasarımı | `docs/06-authentication-authorization.md` |
| Modülün ekranları, iş kuralları, test senaryoları | `docs/modules/<modül>.md` |
| Kod üretim komutları (`P-x.y`) ve kabul kriterleri (`AC-x.y`) | `docs/prompts/<nn>-<konu>.md` |
| Yöntem, prompt şablonu, izlenebilirlik tablosu | `docs/prompts/README.md` |

## Çalışma kuralları

1. **Önce doküman.** Bir özelliğin kodu, modül dokümanı ve prompt kümesi olmadan yazılmaz. Kod değişecekse önce ilgili prompt ve dayandığı doküman güncellenir.
2. **Prompt komuttur.** Bir prompt (`P-x.y`) istendiğinde, bulunduğu dosyanın "Bağlam" bölümünde sayılan dokümanların ilgili bölümleri ve prompt metninin atıf yaptığı yerler okunur; sonra prompt uygulanır.
3. **Tek seferde tek prompt.** Varsayılan olarak tek bir prompt uygulanır; bitince durulur ve rapor verilir. Öğrenci aynı kümeden birden fazla promptu birlikte isteyebilir. Öğrenci istemeden sıradaki prompta geçilmez. Sıradaki küme `docs/prompts/README.md` Bölüm 5'teki durum tablosundan bulunur.
4. **Dokümanda olmayan eklenmez.** Dokümanlarda tanımlı olmayan koleksiyon, alan, enum değeri, yetki kodu, paket, ekran, rota ya da kullanıcıya görünen iş kuralı eklenmez. Gerekiyorsa kod yazılmadan önce bildirilir ve önce doküman güncellenir.
5. **Çelişkide dur.** Kod ile doküman ya da iki doküman çelişiyorsa tahmin yürütülmez; çelişki bildirilir.
6. **Adlar birebir.** Koleksiyon, alan, enum ve yetki adları `docs/04` ve `docs/06` ile harfi harfine aynıdır.
7. **İzlenebilirlik koda yazılır.**
   - Her kod dosyasının ilk satırı üretildiği prompttur: `// P-6.1 – Üyelik hesapları`. Birden fazla prompttan beslenen dosyada hepsi yazılır; dosya içindeki bölümler ilgili prompt numarasıyla işaretlenir.
   - İş kuralı uygulayan satırda kural numarası yazar: `// BR-MBR-05`.
   - Her testin adı doğruladığı kabul kriterinin koduyla başlar: `'AC-6.1 30 günlük üyelik 30. günün sonunda biter'`. Kural testlerinin adı `RT` numarasıyla başlar.
8. **Yetki iki yerde.** Arayüzde gizlenen her işlem `firestore.rules` içinde de yasaklanır. Arayüzde rol karşılaştırması değil yetki kodu kullanılır.
9. **Üç durum.** Veri gösteren her ekran yükleniyor, hata ve boş durumlarını `AsyncValueView` ile ele alır.
10. **Doğrula ve dürüst raporla.** Her promptun sonunda `flutter analyze` ve ilgili testler çalıştırılır. Geçmeyen test, çalıştırılamayan adım ya da yapılamayan iş açıkça yazılır. "Elle" işaretli kabul kriterleri denenmiş gibi raporlanmaz; öğrenciye bırakılır.
11. **Anlat.** Her promptun sonunda ne yapıldığı, neden öyle yapıldığı ve yeni geçen kavramlar sade Türkçe ile anlatılır; rapor `docs/prompts/README.md` Bölüm 8'deki başlıklarla verilir. Öğrenci projeyi sunacaktır; anlamadığı bir şey kalmamalıdır.
12. **Günlüğe işle.** Her promptun sonunda `docs/prompts/prompt-log.md` dosyasına kayıt eklenir (şablon: `docs/prompts/README.md` Bölüm 9).
13. **Kapsam dışına çıkma.** Promptta istenmeyen dosya değiştirilmez, istenmeyen özellik eklenmez. Başka bir kümenin dosyasında değişiklik gerekiyorsa nedeni raporda belirtilir.

## Git

- Commit ve push, öğrencinin talimatıyla (prompt günlüğü G-011, G-012) her prompt bitip doğrulandıktan sonra yapay zekâ aracı tarafından öğrencinin git kimliğiyle yapılır. Öğrenci bu talimatı geri alırsa commit ve push yapılmaz.
- Zorla push (`--force`) yapılmaz; geçmiş yeniden yazılmaz.
- Commit mesajına ve PR açıklamasına araç imzası ya da `Co-Authored-By` satırı eklenmez.
- Her prompt ayrı commit olur. Commit mesajı biçimi: `<tür>(<modül>): <özet> (P-x.y)`. Örnek: `feat(membership): üyelik hesapları ve testleri (P-6.1)`. Ayrıntı: `docs/03-technical-architecture.md`, Bölüm 12.
- Servis hesabı anahtarı, şifre ve benzeri gizli değerler depoya girmez.

## Dil

- Kod tanımlayıcıları, koleksiyon ve alan adları İngilizcedir.
- Arayüz metinleri, kod açıklamaları ve doküman içerikleri Türkçedir.
- Doküman dosya adları İngilizcedir.

## Komutlar

Proje kurulduktan sonra geçerlidir (`docs/prompts/01-project-setup.md`).

| İş | Komut |
|---|---|
| Bağımlılıkları yükle | `flutter pub get` |
| Statik analiz | `flutter analyze` |
| Testler | `flutter test` |
| Security Rules testleri | `cd firestore-tests && npm test` |
| Kuralları ve dizinleri yükle | `firebase deploy --only firestore` |
| Uygulamayı çalıştır | `flutter run` |
