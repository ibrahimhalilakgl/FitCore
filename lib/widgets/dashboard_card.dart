// P-13.2 – Ana sayfa kartı, kart ızgarası ve askıdaki salon bandı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/spacing.dart';
import '../core/theme/theme_colors.dart';
import 'async_value_view.dart';
import 'info_banner.dart';

/// Ana sayfa kartı: simge, başlık ve içerik. [onTap] verilirse kart
/// dokunulabilir olur ve hedef ekranı açar.
class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.onTap,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icon, color: theme.colorScheme.primary),
                  const SizedBox(width: Spacing.sm),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: Spacing.sm),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Verisi kendi provider'ından gelen kart. Kartlar birbirinden bağımsız
/// yüklenir: biri hata verirse yalnızca o kartta hata ve "Yeniden dene"
/// görünür, sayfanın geri kalanı çalışır.
class AsyncDashboardCard<T> extends StatelessWidget {
  const AsyncDashboardCard({
    super.key,
    required this.title,
    required this.icon,
    required this.value,
    required this.builder,
    this.onRetry,
    this.onTap,
  });

  final String title;
  final IconData icon;
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: title,
      icon: icon,
      onTap: onTap,
      child: AsyncValueView<T>(
        value: value,
        onRetry: onRetry,
        compact: true,
        builder: builder,
      ),
    );
  }
}

/// Kartın büyük yazılan ana değeri (sayı, ad, başlık).
class DashboardValue extends StatelessWidget {
  const DashboardValue(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleLarge,
    );
  }
}

/// Kartın ikincil, soluk yazılan açıklaması.
class DashboardNote extends StatelessWidget {
  const DashboardNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Kartları dizer: 600 dp altında tek sütun, 600 dp ve üstünde iki sütun
/// (docs/05, Bölüm 7).
class DashboardGrid extends StatelessWidget {
  const DashboardGrid({super.key, required this.children});

  final List<Widget> children;

  static const double breakpoint = 600;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= breakpoint ? 2 : 1;
        final width =
            (constraints.maxWidth - Spacing.md * (columns - 1)) / columns;
        return Wrap(
          spacing: Spacing.md,
          runSpacing: Spacing.md,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// Askıya alınan salonun kullanıcılarına ana sayfada gösterilen bant.
// BR-GYM-07
class SuspendedGymBanner extends StatelessWidget {
  const SuspendedGymBanner({super.key});

  static const String message = 'Salonunuz geçici olarak askıya alınmıştır.';

  @override
  Widget build(BuildContext context) {
    return const InfoBanner(
      message: message,
      tone: StatusTone.negative,
      icon: Icons.block,
    );
  }
}
