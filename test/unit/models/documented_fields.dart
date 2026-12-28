// P-2.5 – Model testleri için: docs/04'teki alan tablolarını okuyan yardımcı
import 'dart:io';

/// [collection] koleksiyonunun docs/04 Bölüm 4'teki tablosunda yazan alan
/// adlarını döndürür. Model testleri beklenen alanları elle yazılmış bir
/// listeden değil buradan alır; doküman ile kod ayrışırsa test kırılır.
Set<String> documentedFields(String collection) {
  final lines = File('docs/04-database-design.md').readAsLinesSync();
  final heading = RegExp('^### 4\\.\\d+ `$collection`\$');
  final start = lines.indexWhere(heading.hasMatch);
  if (start < 0) {
    throw StateError('docs/04 içinde `$collection` bölümü bulunamadı');
  }
  final fields = <String>{};
  for (final line in lines.skip(start + 1)) {
    final row = RegExp(r'^\| `([A-Za-z]+)` \| [^|]+ \| [EH] \|')
        .firstMatch(line);
    if (row != null) {
      fields.add(row.group(1)!);
    } else if (fields.isNotEmpty || line.startsWith('#')) {
      // İlk tablo bitti (ya da tablo başlamadan sonraki bölüme gelindi).
      break;
    }
  }
  return fields;
}
