// P-1.2, P-3.6, P-5.2, P-9.3 – Uygulama genelinde kullanılan sabit değerler

abstract final class AppConstants {
  /// Tüm salonların gördüğü ortak katalog ve duyuru kayıtlarındaki `gymId`
  /// değeri (docs/04, Bölüm 1).
  static const String globalGymId = 'global';

  // P-9.3
  /// Düzenleyici rotalarında yeni kayıt için kullanılan kimlik
  /// (`/trainer/clients/u1/programs/new`; docs/05, Bölüm 3).
  static const String newRecordId = 'new';

  // P-5.2
  /// Yeni salonun tema rengi; docs/05 Bölüm 2.1'deki varsayılan renk.
  static const String defaultThemeColorHex = '#F4511E';

  /// Yeni salonun her gün için açılış ve kapanış saati (BR-GYM-05).
  static const String defaultOpeningTime = '07:00';
  static const String defaultClosingTime = '23:00';

  // P-3.6
  /// Ayarlar ekranında gösterilen uygulama sürümü; pubspec.yaml ile aynıdır.
  static const String appVersion = '1.0.0';

  // P-13.1
  /// Rapor aralığının en fazla gün sayısı ve bir rapor sorgusunun okuyacağı
  /// en fazla kayıt sayısı (BR-DSH-07).
  static const int reportMaxDays = 366;
  static const int reportMaxRecords = 2000;

  /// Uzun listelerde bir sayfada getirilen kayıt sayısı (docs/03, Bölüm 6).
  static const int pageSize = 20;

  /// Türkiye'nin 81 ili, Türkçe alfabe sırasıyla. Salonun şehir alanı serbest
  /// metin değildir; bu listeden seçilir (docs/modules/gym-management.md).
  static const List<String> cities = [
    'Adana',
    'Adıyaman',
    'Afyonkarahisar',
    'Ağrı',
    'Aksaray',
    'Amasya',
    'Ankara',
    'Antalya',
    'Ardahan',
    'Artvin',
    'Aydın',
    'Balıkesir',
    'Bartın',
    'Batman',
    'Bayburt',
    'Bilecik',
    'Bingöl',
    'Bitlis',
    'Bolu',
    'Burdur',
    'Bursa',
    'Çanakkale',
    'Çankırı',
    'Çorum',
    'Denizli',
    'Diyarbakır',
    'Düzce',
    'Edirne',
    'Elazığ',
    'Erzincan',
    'Erzurum',
    'Eskişehir',
    'Gaziantep',
    'Giresun',
    'Gümüşhane',
    'Hakkari',
    'Hatay',
    'Iğdır',
    'Isparta',
    'İstanbul',
    'İzmir',
    'Kahramanmaraş',
    'Karabük',
    'Karaman',
    'Kars',
    'Kastamonu',
    'Kayseri',
    'Kırıkkale',
    'Kırklareli',
    'Kırşehir',
    'Kilis',
    'Kocaeli',
    'Konya',
    'Kütahya',
    'Malatya',
    'Manisa',
    'Mardin',
    'Mersin',
    'Muğla',
    'Muş',
    'Nevşehir',
    'Niğde',
    'Ordu',
    'Osmaniye',
    'Rize',
    'Sakarya',
    'Samsun',
    'Siirt',
    'Sinop',
    'Sivas',
    'Şanlıurfa',
    'Şırnak',
    'Tekirdağ',
    'Tokat',
    'Trabzon',
    'Tunceli',
    'Uşak',
    'Van',
    'Yalova',
    'Yozgat',
    'Zonguldak',
  ];
}
