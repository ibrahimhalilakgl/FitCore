// P-2.2, P-5.2 – `gyms` koleksiyonunun modeli (docs/04, Bölüm 4.4)
import 'enums.dart';
import 'map_readers.dart';

/// Salon profili, tema, kurallar, doluluk.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class Gym {
  const Gym({
    required this.id,
    required this.name,
    required this.nameLower,
    required this.ownerId,
    required this.applicationId,
    required this.city,
    required this.address,
    required this.phone,
    required this.themeColor,
    required this.workingHours,
    required this.settings,
    required this.currentOccupancy,
    required this.status,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory Gym.fromMap(String id, Map<String, dynamic> data) {
    return Gym(
      id: id,
      name: readString(data, 'name'),
      nameLower: readString(data, 'nameLower'),
      ownerId: readString(data, 'ownerId'),
      applicationId: readString(data, 'applicationId'),
      city: readString(data, 'city'),
      address: readString(data, 'address'),
      phone: readString(data, 'phone'),
      themeColor: readString(data, 'themeColor'),
      workingHours: DayHours.mapFrom(data['workingHours']),
      settings: GymSettings.fromMap(readMap(data, 'settings')),
      currentOccupancy: readInt(data, 'currentOccupancy'),
      status: GymStatus.fromValue(readStringOrNull(data, 'status')),
      description: readStringOrNull(data, 'description'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon adı.
  final String name;

  /// Arama için küçük harfli ad.
  final String nameLower;

  /// Salon yöneticisinin `uid`'si.
  final String ownerId;

  /// Doğduğu başvurunun kimliği.
  final String applicationId;

  /// Tanıtım yazısı.
  final String? description;

  /// Şehir.
  final String city;

  /// Adres.
  final String address;

  /// Telefon.
  final String phone;

  /// `#RRGGBB`; hazır renklerden biri (`05`, Bölüm 2).
  final String themeColor;

  /// Anahtarlar `mon`…`sun`; her biri `{ open: "07:00", close: "23:00", closed: false }`.
  final Map<String, DayHours> workingHours;

  /// Aşağıdaki tablo.
  final GymSettings settings;

  /// O an içerideki üye sayısı.
  final int currentOccupancy;

  /// Salon durumu.
  final GymStatus status;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'nameLower': nameLower,
      'ownerId': ownerId,
      'applicationId': applicationId,
      if (description != null) 'description': description,
      'city': city,
      'address': address,
      'phone': phone,
      'themeColor': themeColor,
      'workingHours': {
        for (final entry in workingHours.entries)
          entry.key: entry.value.toMap(),
      },
      'settings': settings.toMap(),
      'currentOccupancy': currentOccupancy,
      'status': status.value,
    };
  }

  Gym copyWith({
    String? name,
    String? nameLower,
    String? ownerId,
    String? applicationId,
    String? description,
    String? city,
    String? address,
    String? phone,
    String? themeColor,
    Map<String, DayHours>? workingHours,
    GymSettings? settings,
    int? currentOccupancy,
    GymStatus? status,
  }) {
    return Gym(
      id: id,
      name: name ?? this.name,
      nameLower: nameLower ?? this.nameLower,
      ownerId: ownerId ?? this.ownerId,
      applicationId: applicationId ?? this.applicationId,
      description: description ?? this.description,
      city: city ?? this.city,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      themeColor: themeColor ?? this.themeColor,
      workingHours: workingHours ?? this.workingHours,
      settings: settings ?? this.settings,
      currentOccupancy: currentOccupancy ?? this.currentOccupancy,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// Salonun kuralları (`gyms.settings`).
class GymSettings {
  const GymSettings({
    required this.capacity,
    required this.freezeMaxDays,
    required this.appointmentCancelHours,
    required this.sessionDurationMinutes,
    required this.modules,
  });

  /// Salon oluşturulurken verilen varsayılanlar (docs/04, Bölüm 4.4).
  factory GymSettings.defaults() {
    return const GymSettings(
      capacity: 100,
      freezeMaxDays: 30,
      appointmentCancelHours: 12,
      sessionDurationMinutes: 60,
      modules: GymModules(ptAppointments: true, supplements: true),
    );
  }

  /// Eksik alan varsayılan değerini alır.
  factory GymSettings.fromMap(Map<String, dynamic> data) {
    final defaults = GymSettings.defaults();
    return GymSettings(
      capacity: readIntOrNull(data, 'capacity') ?? defaults.capacity,
      freezeMaxDays:
          readIntOrNull(data, 'freezeMaxDays') ?? defaults.freezeMaxDays,
      appointmentCancelHours:
          readIntOrNull(data, 'appointmentCancelHours') ??
          defaults.appointmentCancelHours,
      sessionDurationMinutes:
          readIntOrNull(data, 'sessionDurationMinutes') ??
          defaults.sessionDurationMinutes,
      modules: GymModules.fromMap(readMap(data, 'modules')),
    );
  }

  /// Aynı anda içeride olabilecek kişi sayısı.
  final int capacity;

  /// Bir üyeliğin toplam dondurulabileceği gün.
  final int freezeMaxDays;

  /// Üyenin randevuyu en geç kaç saat önce iptal edebileceği.
  final int appointmentCancelHours;

  /// Bir PT dersinin süresi.
  final int sessionDurationMinutes;

  /// Salonun açıp kapatabildiği modüller.
  final GymModules modules;

  Map<String, dynamic> toMap() {
    return {
      'capacity': capacity,
      'freezeMaxDays': freezeMaxDays,
      'appointmentCancelHours': appointmentCancelHours,
      'sessionDurationMinutes': sessionDurationMinutes,
      'modules': modules.toMap(),
    };
  }

  GymSettings copyWith({
    int? capacity,
    int? freezeMaxDays,
    int? appointmentCancelHours,
    int? sessionDurationMinutes,
    GymModules? modules,
  }) {
    return GymSettings(
      capacity: capacity ?? this.capacity,
      freezeMaxDays: freezeMaxDays ?? this.freezeMaxDays,
      appointmentCancelHours:
          appointmentCancelHours ?? this.appointmentCancelHours,
      sessionDurationMinutes:
          sessionDurationMinutes ?? this.sessionDurationMinutes,
      modules: modules ?? this.modules,
    );
  }
}

/// Modül anahtarları (`gyms.settings.modules`). Kapalı modülün menü öğeleri o
/// salonun kullanıcılarına gösterilmez.
class GymModules {
  const GymModules({required this.ptAppointments, required this.supplements});

  /// Eksik alan açık sayılır; varsayılan değer budur.
  factory GymModules.fromMap(Map<String, dynamic> data) {
    return GymModules(
      ptAppointments: data['ptAppointments'] != false,
      supplements: data['supplements'] != false,
    );
  }

  /// PT randevu modülü açık mı.
  final bool ptAppointments;

  /// Takviye modülü açık mı.
  final bool supplements;

  Map<String, dynamic> toMap() {
    return {'ptAppointments': ptAppointments, 'supplements': supplements};
  }

  GymModules copyWith({bool? ptAppointments, bool? supplements}) {
    return GymModules(
      ptAppointments: ptAppointments ?? this.ptAppointments,
      supplements: supplements ?? this.supplements,
    );
  }
}

/// Bir günün çalışma saatleri (`gyms.workingHours` içindeki her değer).
class DayHours {
  const DayHours({
    required this.open,
    required this.close,
    required this.closed,
  });

  factory DayHours.fromMap(Map<String, dynamic> data) {
    return DayHours(
      open: readString(data, 'open'),
      close: readString(data, 'close'),
      closed: readBool(data, 'closed'),
    );
  }

  /// `workingHours` alanının anahtarları; pazartesiden pazara.
  static const List<String> weekdays = [
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];

  // P-5.2
  /// Yeni salonun çalışma saatleri: haftanın her günü aynı açılış ve kapanış
  /// saatiyle açık (BR-GYM-05).
  static Map<String, DayHours> defaultWeek({
    required String open,
    required String close,
  }) {
    return {
      for (final day in weekdays)
        day: DayHours(open: open, close: close, closed: false),
    };
  }

  /// `gyms.workingHours` haritasını okur; tanınmayan anahtarlar atlanır.
  static Map<String, DayHours> mapFrom(Object? value) {
    if (value is! Map) return const {};
    return {
      for (final day in weekdays)
        if (value[day] is Map)
          day: DayHours.fromMap({
            for (final entry in (value[day] as Map).entries)
              if (entry.key is String) entry.key as String: entry.value,
          }),
    };
  }

  /// Açılış saati, `HH:mm`.
  final String open;

  /// Kapanış saati, `HH:mm`.
  final String close;

  /// Salon o gün kapalı mı.
  final bool closed;

  Map<String, dynamic> toMap() {
    return {'open': open, 'close': close, 'closed': closed};
  }

  DayHours copyWith({String? open, String? close, bool? closed}) {
    return DayHours(
      open: open ?? this.open,
      close: close ?? this.close,
      closed: closed ?? this.closed,
    );
  }
}
