// P-1.5 – StatusChip testi (AC-1.17)
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/theme/theme_colors.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../test_app.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final tone in StatusTone.values) {
      testWidgets(
        'AC-1.17 StatusChip ${tone.name} anlamını ${brightness.name} temada '
        'kendi rengiyle gösterir',
        (tester) async {
          await tester.pumpWidget(
            testApp(
              Center(
                child: StatusChip(label: 'Etkin', tone: tone),
              ),
              brightness: brightness,
            ),
          );

          final expected = ThemeColors.status(tone, brightness);
          final container = tester.widget<Container>(
            find.descendant(
              of: find.byType(StatusChip),
              matching: find.byType(Container),
            ),
          );
          final text = tester.widget<Text>(find.text('Etkin'));

          expect(
            (container.decoration! as BoxDecoration).color,
            expected.background,
          );
          expect(text.style?.color, expected.foreground);
        },
      );
    }
  }
}
