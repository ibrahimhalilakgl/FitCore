// P-1.5, P-13.2 – Yükleniyor, hata, boş ve veri durumlarını tek yerden gösteren
// bileşen
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/errors/failure_mapper.dart';
import '../core/theme/spacing.dart';
import 'empty_state.dart';
import 'error_state.dart';
import 'loading_view.dart';

/// Bir provider'dan gelen [AsyncValue]'yu açar ve dört durumdan uygun olanı
/// gösterir. Veri gösteren her ekran bunu kullanır; böylece yükleniyor, hata
/// ve boş durumları her ekranda aynı biçimde ele alınır (NFR-01).
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.builder,
    this.isEmpty,
    this.empty,
    this.onRetry,
    this.compact = false,
  }) : assert(
         (isEmpty == null) == (empty == null),
         'isEmpty ve empty birlikte verilmelidir.',
       );

  final AsyncValue<T> value;

  /// Veri varken çizilecek içerik.
  final Widget Function(T data) builder;

  /// "Boş mu" koşulunu çağıran verir; böylece liste olmayan veriler için de
  /// kullanılabilir (ör. `(list) => list.isEmpty` ya da `(m) => m == null`).
  final bool Function(T data)? isEmpty;

  /// Veri boşken gösterilecek bileşen; genellikle bir [EmptyState].
  final Widget? empty;

  /// Hata durumundaki "Yeniden dene" düğmesinin yaptığı iş; genellikle
  /// `() => ref.invalidate(provider)`.
  final VoidCallback? onRetry;

  // P-13.2
  /// Ana sayfa kartlarındaki küçük gösterim: yüklenirken küçük ilerleme
  /// göstergesi; hatada tek satırlık mesaj ve "Yeniden dene" (docs/05,
  /// Bölüm 5).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // Hata, yeniden deneme sürerken değil, deneme bittiğinde gösterilir.
    if (value.hasError && !value.isLoading) {
      if (compact) {
        return _CompactError(
          message: mapFailure(value.error!).message,
          onRetry: onRetry,
        );
      }
      return ErrorState(
        message: mapFailure(value.error!).message,
        onRetry: onRetry,
      );
    }
    // Veri varken yenileniyorsa eski veri ekranda kalır (docs/05, Bölüm 5).
    if (value.hasValue) {
      final data = value.requireValue;
      if (isEmpty != null && isEmpty!(data)) return empty!;
      return builder(data);
    }
    return compact ? const _CompactLoading() : const LoadingView();
  }
}

// P-13.2
class _CompactLoading extends StatelessWidget {
  const _CompactLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

// P-13.2
class _CompactError extends StatelessWidget {
  const _CompactError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
        if (onRetry != null)
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text(AppStrings.retry),
          ),
      ],
    );
  }
}
