// P-4.2 – Rol geçişi kuralının testi (AC-4.3)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/user_rules.dart';
import 'package:yenifit/models/enums.dart';

void main() {
  test('AC-4.3 izinli rol geçişleri yalnızca BR-USR-02 deki üç geçiştir', () {
    expect(allowedRoleTransitions(UserRole.member), [UserRole.superAdmin]);
    expect(allowedRoleTransitions(UserRole.superAdmin), [UserRole.member]);
    expect(allowedRoleTransitions(UserRole.trainer), [UserRole.member]);
  });

  test('AC-4.3 gym_owner için hiçbir geçiş yoktur', () {
    expect(allowedRoleTransitions(UserRole.gymOwner), isEmpty);
  });

  test('AC-4.3 hiçbir geçiş antrenör ya da salon yöneticisi rolü vermez', () {
    for (final role in UserRole.values) {
      final targets = allowedRoleTransitions(role);
      expect(targets, isNot(contains(UserRole.trainer)));
      expect(targets, isNot(contains(UserRole.gymOwner)));
      expect(targets, isNot(contains(role)));
    }
  });
}
