// P-2.2 – Firestore verisini güvenle okuyan yardımcılar

// Modellerin `fromMap` kurucuları bu işlevleri kullanır. Alan eksikse ya da
// beklenmeyen türdeyse hata fırlatılmaz; varsayılan değer döner. Böylece
// veritabanındaki tek bir bozuk kayıt bütün ekranı çökertmez (docs/03,
// Bölüm 6).
import 'package:cloud_firestore/cloud_firestore.dart';

String readString(Map<String, dynamic> data, String key) =>
    readStringOrNull(data, key) ?? '';

String? readStringOrNull(Map<String, dynamic> data, String key) {
  final value = data[key];
  return value is String ? value : null;
}

int readInt(Map<String, dynamic> data, String key) =>
    readIntOrNull(data, key) ?? 0;

int? readIntOrNull(Map<String, dynamic> data, String key) {
  final value = data[key];
  return value is num ? value.toInt() : null;
}

double readDouble(Map<String, dynamic> data, String key) =>
    readDoubleOrNull(data, key) ?? 0;

double? readDoubleOrNull(Map<String, dynamic> data, String key) {
  final value = data[key];
  return value is num ? value.toDouble() : null;
}

/// Yalnızca açıkça `true` yazılmış alan true sayılır.
bool readBool(Map<String, dynamic> data, String key) => data[key] == true;

/// Zorunlu tarih alanı eksikse çağın başlangıcı (1970) döner; bu değer hiçbir
/// geçerlilik denetiminden geçmez.
DateTime readDate(Map<String, dynamic> data, String key) =>
    readDateOrNull(data, key) ?? DateTime.fromMillisecondsSinceEpoch(0);

/// Firestore tarihleri `Timestamp` olarak saklar; model `DateTime` kullanır.
DateTime? readDateOrNull(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

List<String> readStringList(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is String) item,
  ];
}

Map<String, dynamic> readMap(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! Map) return const {};
  return {
    for (final entry in value.entries)
      if (entry.key is String) entry.key as String: entry.value,
  };
}
