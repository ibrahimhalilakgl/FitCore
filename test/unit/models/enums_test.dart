// P-2.1 – Enum testleri (AC-2.4)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/enums.dart';

/// docs/04 Bölüm 5'teki tablodan enum başlığı → değer listesi okur.
Map<String, List<String>> _documentedEnums() {
  final lines = File('docs/04-database-design.md').readAsLinesSync();
  final from = lines.indexWhere((l) => l.startsWith('## 5. Enum değerleri'));
  final to = lines.indexWhere((l) => l.startsWith('Randevu durum geçişleri'));
  final result = <String, List<String>>{};
  for (final line in lines.sublist(from, to)) {
    final row = RegExp(r'^\| ([^|]+) \| `[^`]+` \| (.+) \|$').firstMatch(line);
    if (row == null) continue;
    result[row.group(1)!.trim()] = [
      for (final m in RegExp(r'`([^`]+)`').allMatches(row.group(2)!))
        m.group(1)!,
    ];
  }
  return result;
}

void main() {
  final documented = _documentedEnums();

  test('AC-2.4 docs/04 teki 24 enum un tamamı vardır', () {
    expect(documented, hasLength(24));
  });

  test(
    'AC-2.4 Rol: değerler dokümanla aynı, tanınmayan değer varsayılana düşer',
    () {
      expect(UserRole.values.map((e) => e.value).toList(), documented['Rol']);
      for (final item in UserRole.values) {
        expect(UserRole.fromValue(item.value), item);
        expect(item.label, isNotEmpty);
      }
      expect(UserRole.fromValue('bilinmeyen_deger'), UserRole.member);
      expect(UserRole.fromValue(null), UserRole.member);
      expect(UserRole.fromValue(''), UserRole.member);
    },
  );

  test('AC-2.4 Cinsiyet: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(Gender.values.map((e) => e.value).toList(), documented['Cinsiyet']);
    for (final item in Gender.values) {
      expect(Gender.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(Gender.fromValue('bilinmeyen_deger'), Gender.other);
    expect(Gender.fromValue(null), Gender.other);
    expect(Gender.fromValue(''), Gender.other);
  });

  test('AC-2.4 Salon durumu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      GymStatus.values.map((e) => e.value).toList(),
      documented['Salon durumu'],
    );
    for (final item in GymStatus.values) {
      expect(GymStatus.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(GymStatus.fromValue('bilinmeyen_deger'), GymStatus.suspended);
    expect(GymStatus.fromValue(null), GymStatus.suspended);
    expect(GymStatus.fromValue(''), GymStatus.suspended);
  });

  test('AC-2.4 Başvuru durumu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      ApplicationStatus.values.map((e) => e.value).toList(),
      documented['Başvuru durumu'],
    );
    for (final item in ApplicationStatus.values) {
      expect(ApplicationStatus.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      ApplicationStatus.fromValue('bilinmeyen_deger'),
      ApplicationStatus.pending,
    );
    expect(ApplicationStatus.fromValue(null), ApplicationStatus.pending);
    expect(ApplicationStatus.fromValue(''), ApplicationStatus.pending);
  });

  test('AC-2.4 Üyelik durumu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      MembershipStatus.values.map((e) => e.value).toList(),
      documented['Üyelik durumu'],
    );
    for (final item in MembershipStatus.values) {
      expect(MembershipStatus.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      MembershipStatus.fromValue('bilinmeyen_deger'),
      MembershipStatus.expired,
    );
    expect(MembershipStatus.fromValue(null), MembershipStatus.expired);
    expect(MembershipStatus.fromValue(''), MembershipStatus.expired);
  });

  test('AC-2.4 Ödeme türü: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      PaymentType.values.map((e) => e.value).toList(),
      documented['Ödeme türü'],
    );
    for (final item in PaymentType.values) {
      expect(PaymentType.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(PaymentType.fromValue('bilinmeyen_deger'), PaymentType.other);
    expect(PaymentType.fromValue(null), PaymentType.other);
    expect(PaymentType.fromValue(''), PaymentType.other);
  });

  test('AC-2.4 Ödeme yöntemi: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      PaymentMethod.values.map((e) => e.value).toList(),
      documented['Ödeme yöntemi'],
    );
    for (final item in PaymentMethod.values) {
      expect(PaymentMethod.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(PaymentMethod.fromValue('bilinmeyen_deger'), PaymentMethod.cash);
    expect(PaymentMethod.fromValue(null), PaymentMethod.cash);
    expect(PaymentMethod.fromValue(''), PaymentMethod.cash);
  });

  test('AC-2.4 Ödeme durumu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      PaymentStatus.values.map((e) => e.value).toList(),
      documented['Ödeme durumu'],
    );
    for (final item in PaymentStatus.values) {
      expect(PaymentStatus.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      PaymentStatus.fromValue('bilinmeyen_deger'),
      PaymentStatus.completed,
    );
    expect(PaymentStatus.fromValue(null), PaymentStatus.completed);
    expect(PaymentStatus.fromValue(''), PaymentStatus.completed);
  });

  test('AC-2.4 Giriş yöntemi: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      VisitMethod.values.map((e) => e.value).toList(),
      documented['Giriş yöntemi'],
    );
    for (final item in VisitMethod.values) {
      expect(VisitMethod.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(VisitMethod.fromValue('bilinmeyen_deger'), VisitMethod.manual);
    expect(VisitMethod.fromValue(null), VisitMethod.manual);
    expect(VisitMethod.fromValue(''), VisitMethod.manual);
  });

  test('AC-2.4 Uzmanlık alanı: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      Specialty.values.map((e) => e.value).toList(),
      documented['Uzmanlık alanı'],
    );
    for (final item in Specialty.values) {
      expect(Specialty.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(Specialty.fromValue('bilinmeyen_deger'), Specialty.functional);
    expect(Specialty.fromValue(null), Specialty.functional);
    expect(Specialty.fromValue(''), Specialty.functional);
  });

  test('AC-2.4 İlişki durumu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      ClientStatus.values.map((e) => e.value).toList(),
      documented['İlişki durumu'],
    );
    for (final item in ClientStatus.values) {
      expect(ClientStatus.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(ClientStatus.fromValue('bilinmeyen_deger'), ClientStatus.ended);
    expect(ClientStatus.fromValue(null), ClientStatus.ended);
    expect(ClientStatus.fromValue(''), ClientStatus.ended);
  });

  test('AC-2.4 İlişkinin kaynağı: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      ClientSource.values.map((e) => e.value).toList(),
      documented['İlişkinin kaynağı'],
    );
    for (final item in ClientSource.values) {
      expect(ClientSource.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(ClientSource.fromValue('bilinmeyen_deger'), ClientSource.assigned);
    expect(ClientSource.fromValue(null), ClientSource.assigned);
    expect(ClientSource.fromValue(''), ClientSource.assigned);
  });

  test('AC-2.4 Randevu durumu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      AppointmentStatus.values.map((e) => e.value).toList(),
      documented['Randevu durumu'],
    );
    for (final item in AppointmentStatus.values) {
      expect(AppointmentStatus.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      AppointmentStatus.fromValue('bilinmeyen_deger'),
      AppointmentStatus.cancelled,
    );
    expect(AppointmentStatus.fromValue(null), AppointmentStatus.cancelled);
    expect(AppointmentStatus.fromValue(''), AppointmentStatus.cancelled);
  });

  test('AC-2.4 Kas grubu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      MuscleGroup.values.map((e) => e.value).toList(),
      documented['Kas grubu'],
    );
    for (final item in MuscleGroup.values) {
      expect(MuscleGroup.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(MuscleGroup.fromValue('bilinmeyen_deger'), MuscleGroup.fullBody);
    expect(MuscleGroup.fromValue(null), MuscleGroup.fullBody);
    expect(MuscleGroup.fromValue(''), MuscleGroup.fullBody);
  });

  test('AC-2.4 Ekipman: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      Equipment.values.map((e) => e.value).toList(),
      documented['Ekipman'],
    );
    for (final item in Equipment.values) {
      expect(Equipment.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(Equipment.fromValue('bilinmeyen_deger'), Equipment.other);
    expect(Equipment.fromValue(null), Equipment.other);
    expect(Equipment.fromValue(''), Equipment.other);
  });

  test('AC-2.4 Zorluk: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      Difficulty.values.map((e) => e.value).toList(),
      documented['Zorluk'],
    );
    for (final item in Difficulty.values) {
      expect(Difficulty.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(Difficulty.fromValue('bilinmeyen_deger'), Difficulty.beginner);
    expect(Difficulty.fromValue(null), Difficulty.beginner);
    expect(Difficulty.fromValue(''), Difficulty.beginner);
  });

  test('AC-2.4 Program hedefi: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      ProgramGoal.values.map((e) => e.value).toList(),
      documented['Program hedefi'],
    );
    for (final item in ProgramGoal.values) {
      expect(ProgramGoal.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      ProgramGoal.fromValue('bilinmeyen_deger'),
      ProgramGoal.generalFitness,
    );
    expect(ProgramGoal.fromValue(null), ProgramGoal.generalFitness);
    expect(ProgramGoal.fromValue(''), ProgramGoal.generalFitness);
  });

  test('AC-2.4 Program durumu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      ProgramStatus.values.map((e) => e.value).toList(),
      documented['Program durumu'],
    );
    for (final item in ProgramStatus.values) {
      expect(ProgramStatus.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(ProgramStatus.fromValue('bilinmeyen_deger'), ProgramStatus.draft);
    expect(ProgramStatus.fromValue(null), ProgramStatus.draft);
    expect(ProgramStatus.fromValue(''), ProgramStatus.draft);
  });

  test('AC-2.4 Takviye kategorisi: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      SupplementCategory.values.map((e) => e.value).toList(),
      documented['Takviye kategorisi'],
    );
    for (final item in SupplementCategory.values) {
      expect(SupplementCategory.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      SupplementCategory.fromValue('bilinmeyen_deger'),
      SupplementCategory.other,
    );
    expect(SupplementCategory.fromValue(null), SupplementCategory.other);
    expect(SupplementCategory.fromValue(''), SupplementCategory.other);
  });

  test('AC-2.4 Kullanım zamanı: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      SupplementTiming.values.map((e) => e.value).toList(),
      documented['Kullanım zamanı'],
    );
    for (final item in SupplementTiming.values) {
      expect(SupplementTiming.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      SupplementTiming.fromValue('bilinmeyen_deger'),
      SupplementTiming.withMeal,
    );
    expect(SupplementTiming.fromValue(null), SupplementTiming.withMeal);
    expect(SupplementTiming.fromValue(''), SupplementTiming.withMeal);
  });

  test('AC-2.4 Plan durumu: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      PlanStatus.values.map((e) => e.value).toList(),
      documented['Plan durumu'],
    );
    for (final item in PlanStatus.values) {
      expect(PlanStatus.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(PlanStatus.fromValue('bilinmeyen_deger'), PlanStatus.archived);
    expect(PlanStatus.fromValue(null), PlanStatus.archived);
    expect(PlanStatus.fromValue(''), PlanStatus.archived);
  });

  test('AC-2.4 Bildirim türü: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      NotificationType.values.map((e) => e.value).toList(),
      documented['Bildirim türü'],
    );
    for (final item in NotificationType.values) {
      expect(NotificationType.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      NotificationType.fromValue('bilinmeyen_deger'),
      NotificationType.system,
    );
    expect(NotificationType.fromValue(null), NotificationType.system);
    expect(NotificationType.fromValue(''), NotificationType.system);
  });

  test('AC-2.4 Hedef kitle: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      Audience.values.map((e) => e.value).toList(),
      documented['Hedef kitle'],
    );
    for (final item in Audience.values) {
      expect(Audience.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(Audience.fromValue('bilinmeyen_deger'), Audience.all);
    expect(Audience.fromValue(null), Audience.all);
    expect(Audience.fromValue(''), Audience.all);
  });

  test('AC-2.4 İşlem türü: değerler dokümanla aynı, tanınmayan değer varsayılana düşer', () {
    expect(
      AuditAction.values.map((e) => e.value).toList(),
      documented['İşlem türü'],
    );
    for (final item in AuditAction.values) {
      expect(AuditAction.fromValue(item.value), item);
      expect(item.label, isNotEmpty);
    }
    expect(
      AuditAction.fromValue('bilinmeyen_deger'),
      AuditAction.userRoleChanged,
    );
    expect(AuditAction.fromValue(null), AuditAction.userRoleChanged);
    expect(AuditAction.fromValue(''), AuditAction.userRoleChanged);
  });

  test('AC-2.4 rol adları dokümandaki gibidir', () {
    expect(UserRole.superAdmin.label, 'Platform Yöneticisi');
    expect(UserRole.gymOwner.label, 'Salon Yöneticisi');
    expect(UserRole.trainer.label, 'Antrenör');
    expect(UserRole.member.label, 'Üye');
  });
}
