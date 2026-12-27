// P-1.5 – ErrorState testi (AC-1.17)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/widgets/error_state.dart';

import '../test_app.dart';

void main() {
  testWidgets(
    'AC-1.17 ErrorState mesajı ve "Yeniden dene" düğmesini gösterir',
    (tester) async {
      var retried = 0;
      await tester.pumpWidget(
        testApp(
          ErrorState(message: 'Kayıt bulunamadı.', onRetry: () => retried++),
        ),
      );

      expect(find.text('Kayıt bulunamadı.'), findsOneWidget);
      await tester.tap(find.text('Yeniden dene'));
      expect(retried, 1);
    },
  );

  testWidgets('AC-1.17 ErrorState geri çağrı verilmezse düğme göstermez', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(const ErrorState(message: 'Kayıt bulunamadı.')),
    );

    expect(find.text('Yeniden dene'), findsNothing);
  });
}
