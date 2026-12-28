// P-2.11 – Başlangıç verisinin testi (AC-2.11)
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/app_constants.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/exercise.dart';
import 'package:yenifit/models/role.dart';
import 'package:yenifit/models/supplement.dart';

const _roleCodes = ['super_admin', 'gym_owner', 'trainer', 'member'];

/// docs/06 Bölüm 4.2'deki matristen rol → yetki listesi okur. İlk satır
/// ("Altı platform yetkisinin tümü") yerine platform yetkileri eklenir.
Map<String, List<String>> _documentedMatrix() {
  final lines = File('docs/06-authentication-authorization.md')
      .readAsLinesSync();
  final from = lines.indexWhere((l) => l.startsWith('### 4.2 Varsayılan'));
  final to = lines.indexWhere((l) => l.startsWith('### 4.3 Kapsam kuralları'));
  final matrix = {
    'super_admin': [...Permissions.platform],
    'gym_owner': <String>[],
    'trainer': <String>[],
    'member': <String>[],
  };
  for (final line in lines.sublist(from, to)) {
    final row = RegExp(r'^\| `([a-z_.]+)` \| (.*) \|$').firstMatch(line);
    if (row == null) continue;
    final cells = row.group(2)!.split('|').map((cell) => cell.trim()).toList();
    for (var i = 0; i < _roleCodes.length; i++) {
      if (cells[i] == '✓') matrix[_roleCodes[i]]!.add(row.group(1)!);
    }
  }
  return matrix;
}

List<Map<String, dynamic>> _readList(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync()) as List<dynamic>;
  return [for (final item in decoded) item as Map<String, dynamic>];
}

void main() {
  final roles = jsonDecode(
    File('assets/seed/roles.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('AC-2.11 roles.json dört rolü docs/06 daki yetkilerle içerir', () {
    final documented = _documentedMatrix();

    expect(roles.keys.toList(), _roleCodes);
    for (final code in _roleCodes) {
      final role = Role.fromMap(code, roles[code] as Map<String, dynamic>);
      expect(role.permissions, documented[code], reason: code);
      expect(role.name, UserRole.fromValue(code).label);
      expect(role.description, isNotEmpty);
      expect(role.sortOrder, _roleCodes.indexOf(code) + 1);
    }
  });

  test(
    'AC-2.11 yalnızca super_admin sistem rolüdür ve tüm yetkilere sahiptir',
    () {
      for (final code in _roleCodes) {
        final role = Role.fromMap(code, roles[code] as Map<String, dynamic>);
        expect(role.isSystem, code == 'super_admin', reason: code);
      }
      final admin = Role.fromMap(
        'super_admin',
        roles['super_admin'] as Map<String, dynamic>,
      );
      expect(admin.permissions.toSet(), Permissions.all.toSet());
      expect(admin.permissions, hasLength(37));
    },
  );

  test(
    'AC-2.11 gym_owner, trainer ve member rollerinde platform yetkisi yoktur',
    () {
      for (final code in ['gym_owner', 'trainer', 'member']) {
        final role = Role.fromMap(code, roles[code] as Map<String, dynamic>);
        expect(role.permissions, isNotEmpty);
        expect(
          role.permissions.where(Permissions.isPlatform),
          isEmpty,
          reason: code,
        );
        // Tanımsız yetki kodu da olmamalı.
        expect(Permissions.all, containsAll(role.permissions));
      }
    },
  );

  test('AC-2.11 exercises.json: ortak katalog, geçerli enum değerleri, sekiz kas grubu', () {
    final items = _readList('assets/seed/exercises.json');

    expect(items.length, inInclusiveRange(35, 45));
    for (final item in items) {
      final exercise = Exercise.fromMap('seed', item);
      expect(exercise.gymId, AppConstants.globalGymId);
      expect(exercise.name, isNotEmpty);
      expect(exercise.nameLower, isNotEmpty);
      expect(exercise.description, isNotEmpty);
      expect(exercise.isActive, isTrue);
      // Değer gerçekten tanımlı mı (fromValue tanınmayanı varsayılana çevirir).
      expect(exercise.muscleGroup.value, item['muscleGroup']);
      expect(exercise.equipment.value, item['equipment']);
      expect(exercise.difficulty.value, item['difficulty']);
    }
    expect(
      items.map((item) => item['muscleGroup']).toSet(),
      MuscleGroup.values.map((group) => group.value).toSet(),
    );
    expect(items.map((item) => item['name']).toSet(), hasLength(items.length));
  });

  test('AC-2.11 supplements.json: ortak katalog, yedi kategori, doz ve uyarı metni', () {
    final items = _readList('assets/seed/supplements.json');

    expect(items.length, inInclusiveRange(10, 14));
    for (final item in items) {
      final supplement = Supplement.fromMap('seed', item);
      expect(supplement.gymId, AppConstants.globalGymId);
      expect(supplement.name, isNotEmpty);
      expect(supplement.defaultDosage, isNotEmpty);
      expect(supplement.warnings, contains('hekiminize danışın'));
      expect(supplement.isActive, isTrue);
      expect(supplement.category.value, item['category']);
    }
    expect(
      items.map((item) => item['category']).toSet(),
      SupplementCategory.values.map((category) => category.value).toSet(),
    );
  });
}
