// P-1.5, P-3.2 – PermissionGate testi (AC-1.13)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/providers/user/user_providers.dart';
import 'package:yenifit/widgets/permission_gate.dart';

import '../test_app.dart';

Widget _gate(Set<String> permissions) {
  return ProviderScope(
    overrides: [permissionsProvider.overrideWithValue(permissions)],
    child: testApp(
      const PermissionGate(
        permission: Permissions.membershipManage,
        child: Text('Üyelik ver'),
      ),
    ),
  );
}

void main() {
  testWidgets('AC-1.13 yetki varken PermissionGate içeriğini gösterir', (
    tester,
  ) async {
    await tester.pumpWidget(_gate({Permissions.membershipManage}));

    expect(find.text('Üyelik ver'), findsOneWidget);
  });

  testWidgets('AC-1.13 yetki yokken PermissionGate hiçbir şey göstermez', (
    tester,
  ) async {
    await tester.pumpWidget(_gate({Permissions.membershipReadOwn}));

    expect(find.text('Üyelik ver'), findsNothing);
  });

  testWidgets('AC-1.13 yetki kümesi boşken içerik gösterilmez', (tester) async {
    await tester.pumpWidget(_gate(const {}));

    expect(find.text('Üyelik ver'), findsNothing);
  });
}
