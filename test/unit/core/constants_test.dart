// P-1.2 – Sabitlerin dokümanlarla birebir aynı olduğunun testi (AC-1.4)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/collections.dart';
import 'package:yenifit/core/constants/permissions.dart';

/// Bir dokümanın [start] ile başlayan satırından [end] ile başlayan satırına
/// kadarki bölümünü döndürür. Testler proje kökünden çalışır.
List<String> _section(String path, String start, String end) {
  final lines = File(path).readAsLinesSync();
  final from = lines.indexWhere((line) => line.startsWith(start));
  final to = lines.indexWhere((line) => line.startsWith(end), from + 1);
  // Bu işlev testlerin dışında çağrıldığı için expect yerine hata fırlatır.
  if (from < 0 || to <= from) {
    throw StateError('$path içinde "$start" bölümü bulunamadı');
  }
  return lines.sublist(from, to);
}

void main() {
  // docs/04 Bölüm 3'teki tablo: | 1 | `users` | AUTH, USR | ...
  final documentedCollections = [
    for (final line in _section(
      'docs/04-database-design.md',
      '## 3. Koleksiyon özeti',
      '## 4. Koleksiyon ayrıntıları',
    ))
      if (RegExp(r'^\| \d+ \| `([a-z_]+)` \|').firstMatch(line) case final m?)
        m.group(1)!,
  ];

  // docs/06 Bölüm 4.1'deki dört tablo: | `gym.review` | açıklama |
  final catalog = _section(
    'docs/06-authentication-authorization.md',
    '### 4.1 Yetki kataloğu',
    '### 4.2 Varsayılan rol–yetki matrisi',
  );
  final documentedPermissions = <String, String>{};
  final documentedGroups = <String, List<String>>{};
  var currentGroup = '';
  for (final line in catalog) {
    final title = RegExp(r'^\*\*(.+ yetkileri)\.\*\*').firstMatch(line);
    if (title != null) {
      currentGroup = title.group(1)!;
      documentedGroups[currentGroup] = [];
      continue;
    }
    final row = RegExp(r'^\| `([a-z_.]+)` \| (.+) \|$').firstMatch(line);
    if (row != null) {
      documentedPermissions[row.group(1)!] = row.group(2)!;
      documentedGroups[currentGroup]!.add(row.group(1)!);
    }
  }

  test('AC-1.4 collections.dart docs/04 teki 24 koleksiyon adını içerir', () {
    expect(documentedCollections, hasLength(24));
    expect(Collections.all, documentedCollections);
    expect(Collections.all.toSet(), hasLength(24));
  });

  test('AC-1.4 permissions.dart docs/06 daki 37 yetki kodunu içerir', () {
    expect(documentedPermissions, hasLength(37));
    expect(Permissions.all, documentedPermissions.keys.toList());
    expect(Permissions.all.toSet(), hasLength(37));
  });

  test('AC-1.4 altı platform yetkisi ayrı listededir', () {
    expect(Permissions.platform, hasLength(6));
    expect(Permissions.platform, documentedGroups['Platform yetkileri']);
    expect(Permissions.isPlatform(Permissions.roleManage), isTrue);
    expect(Permissions.isPlatform(Permissions.membershipManage), isFalse);
  });

  test('AC-1.4 yetkiler dokümandaki dört gruba ayrılmıştır', () {
    expect(Permissions.groups, documentedGroups);
    expect(Permissions.gym, hasLength(12));
    expect(Permissions.trainer, hasLength(8));
    expect(Permissions.member, hasLength(11));
  });

  test('AC-1.4 her yetkinin açıklaması dokümandaki metinle aynıdır', () {
    expect(Permissions.descriptions, documentedPermissions);
  });
}
