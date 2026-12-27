// P-1.5 – EmptyState testi (AC-1.17)
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/widgets/empty_state.dart';

import '../test_app.dart';

void main() {
  testWidgets('AC-1.17 EmptyState başlık, açıklama ve düğmeyi gösterir', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      testApp(
        EmptyState(
          title: 'Henüz paket tanımlamadınız',
          description: 'Üyelik verebilmek için önce paket ekleyin.',
          actionLabel: 'Paket ekle',
          onAction: () => tapped++,
        ),
      ),
    );

    expect(find.text('Henüz paket tanımlamadınız'), findsOneWidget);
    expect(
      find.text('Üyelik verebilmek için önce paket ekleyin.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Paket ekle'));
    expect(tapped, 1);
  });

  testWidgets('AC-1.17 EmptyState işlem verilmezse düğme göstermez', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(const EmptyState(title: 'Bekleyen randevu talebi yok')),
    );

    expect(find.text('Bekleyen randevu talebi yok'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
}
