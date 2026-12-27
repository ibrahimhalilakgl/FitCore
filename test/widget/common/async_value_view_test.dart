// P-1.5 – AsyncValueView testi (AC-1.12)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/widgets/async_value_view.dart';
import 'package:yenifit/widgets/empty_state.dart';
import 'package:yenifit/widgets/error_state.dart';
import 'package:yenifit/widgets/loading_view.dart';

import '../test_app.dart';

Widget _view(AsyncValue<List<String>> value, {VoidCallback? onRetry}) {
  return testApp(
    AsyncValueView<List<String>>(
      value: value,
      onRetry: onRetry,
      isEmpty: (items) => items.isEmpty,
      empty: const EmptyState(title: 'Henüz paket tanımlamadınız'),
      builder: (items) => Text(items.join(', ')),
    ),
  );
}

void main() {
  testWidgets('AC-1.12 yükleniyor durumunda LoadingView gösterilir', (
    tester,
  ) async {
    await tester.pumpWidget(_view(const AsyncLoading()));

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(ErrorState), findsNothing);
    expect(find.byType(EmptyState), findsNothing);
  });

  testWidgets('AC-1.12 hata durumunda mesaj ve "Yeniden dene" gösterilir', (
    tester,
  ) async {
    var retried = 0;
    await tester.pumpWidget(
      _view(
        const AsyncError(NetworkFailure(), StackTrace.empty),
        onRetry: () => retried++,
      ),
    );

    expect(find.byType(ErrorState), findsOneWidget);
    expect(
      find.text(
        'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip yeniden '
        'deneyin.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Yeniden dene'));
    expect(retried, 1);
  });

  testWidgets('AC-1.12 tanınmayan hata genel mesajla gösterilir', (
    tester,
  ) async {
    await tester.pumpWidget(
      _view(AsyncError(StateError('beklenmeyen'), StackTrace.empty)),
    );

    expect(
      find.text('Beklenmeyen bir hata oluştu. Lütfen yeniden deneyin.'),
      findsOneWidget,
    );
  });

  testWidgets('AC-1.12 veri boşsa EmptyState gösterilir', (tester) async {
    await tester.pumpWidget(_view(const AsyncData([])));

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Henüz paket tanımlamadınız'), findsOneWidget);
  });

  testWidgets('AC-1.12 veri varsa builder çizilir', (tester) async {
    await tester.pumpWidget(_view(const AsyncData(['Aylık', 'Yıllık'])));

    expect(find.text('Aylık, Yıllık'), findsOneWidget);
    expect(find.byType(LoadingView), findsNothing);
    expect(find.byType(EmptyState), findsNothing);
  });

  testWidgets('AC-1.12 liste olmayan veri için de kullanılabilir', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        AsyncValueView<String?>(
          value: const AsyncData(null),
          isEmpty: (membership) => membership == null,
          empty: const EmptyState(title: 'Etkin üyeliğiniz yok'),
          builder: (membership) => Text(membership!),
        ),
      ),
    );

    expect(find.text('Etkin üyeliğiniz yok'), findsOneWidget);
  });
}
