// P-10.1 – Katalog sekmelerinin ortak arama, süzgeç ve liste bileşenleri
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../providers/supplement/supplement_catalog_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_chips_bar.dart';
import '../../widgets/search_field.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';

/// Katalog kayıtlarının ortak etiketleri.
abstract final class CatalogLabels {
  static const String gymOnly = 'Salona özel';
  static const String passive = 'Pasif';
  static const String seed = 'Örnek kataloğu yükle';
  static const String all = 'Tümü';
}

/// Arama alanı, süzgeç çipleri ve liste: egzersiz ve takviye sekmeleri ile
/// katalog seçiciler aynı bileşeni kullanır. [T] kayıt türü, [F] süzgeç
/// türüdür (kas grubu ya da kategori).
class CatalogList<T, F> extends StatefulWidget {
  const CatalogList({
    super.key,
    required this.items,
    required this.onRetry,
    required this.applyFilter,
    required this.filterOptions,
    required this.searchHint,
    required this.emptyTitle,
    required this.emptyIcon,
    required this.itemBuilder,
    this.header,
    this.bottomPadding = 0,
    this.horizontalPadding = Spacing.screen,
  });

  /// Kataloğun tamamı; arama ve süzgeç istemcide uygulanır.
  final AsyncValue<List<T>> items;
  final VoidCallback onRetry;

  /// Arama metnine ve seçili süzgece göre gösterilecek kayıtlar.
  final List<T> Function(List<T> all, String search, F? filter) applyFilter;

  /// Süzgeç seçenekleri; "Tümü" seçeneği kendiliğinden eklenir.
  final Map<F, String> filterOptions;
  final String searchHint;

  /// Katalog boşken (arama ve süzgeç yokken) gösterilen başlık.
  final String emptyTitle;
  final IconData emptyIcon;
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Süzgeçlerin altında gösterilen ek bileşen (ör. "Örnek kataloğu yükle").
  final Widget? header;

  /// Listenin altında bırakılan boşluk (kayan düğmenin altında kalmasın).
  final double bottomPadding;
  final double horizontalPadding;

  @override
  State<CatalogList<T, F>> createState() => _CatalogListState<T, F>();
}

class _CatalogListState<T, F> extends State<CatalogList<T, F>> {
  String _search = '';

  /// Seçili süzgeç; null "Tümü" demektir.
  F? _filter;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items.whenData(
      (all) => widget.applyFilter(all, _search, _filter),
    );
    final isNarrowed = _search.isNotEmpty || _filter != null;
    final header = widget.header;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            widget.horizontalPadding,
            Spacing.sm,
            widget.horizontalPadding,
            Spacing.sm,
          ),
          child: SearchField(
            hintText: widget.searchHint,
            onChanged: (value) => setState(() => _search = value),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            left: widget.horizontalPadding,
            bottom: Spacing.sm,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FilterChipsBar<F?>(
              options: {null: CatalogLabels.all, ...widget.filterOptions},
              selected: _filter,
              onSelected: (value) => setState(() => _filter = value),
            ),
          ),
        ),
        if (header != null)
          Padding(
            padding: EdgeInsets.fromLTRB(
              widget.horizontalPadding,
              0,
              widget.horizontalPadding,
              Spacing.sm,
            ),
            child: header,
          ),
        Expanded(
          child: AsyncValueView<List<T>>(
            value: filtered,
            onRetry: widget.onRetry,
            isEmpty: (items) => items.isEmpty,
            empty: EmptyState(
              icon: isNarrowed ? Icons.search_off : widget.emptyIcon,
              title: isNarrowed
                  ? AppStrings.noSearchResults
                  : widget.emptyTitle,
            ),
            builder: (items) => ListView.builder(
              padding: EdgeInsets.only(bottom: widget.bottomPadding),
              itemCount: items.length,
              itemBuilder: (context, index) =>
                  widget.itemBuilder(context, items[index]),
            ),
          ),
        ),
      ],
    );
  }
}

/// Katalog satırı: ad ve özet; salona özel kayıtta "Salona özel", pasif
/// kayıtta "Pasif" etiketi.
class CatalogTile extends StatelessWidget {
  const CatalogTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isGymOnly,
    required this.isActive,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isGymOnly;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (isGymOnly || !isActive)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Wrap(
                spacing: Spacing.sm,
                children: [
                  if (isGymOnly)
                    const StatusChip(
                      label: CatalogLabels.gymOnly,
                      tone: StatusTone.info,
                    ),
                  if (!isActive)
                    const StatusChip(
                      label: CatalogLabels.passive,
                      tone: StatusTone.neutral,
                    ),
                ],
              ),
            ),
        ],
      ),
      onTap: onTap,
    );
  }
}

/// "Örnek kataloğu yükle": ortak egzersiz ve takviye kataloglarından boş
/// olanları örnek veriyle doldurur.
class CatalogSeedButton extends ConsumerWidget {
  const CatalogSeedButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(catalogSeedControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    return SecondaryButton(
      label: CatalogLabels.seed,
      icon: Icons.cloud_download_outlined,
      isLoading: ref.watch(catalogSeedControllerProvider).isLoading,
      onPressed: () async {
        final ok = await ref
            .read(catalogSeedControllerProvider.notifier)
            .seedSampleCatalogs();
        if (ok && context.mounted) {
          showAppMessage(context, 'Örnek katalog yüklendi.');
        }
      },
    );
  }
}
