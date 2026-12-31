// P-7.3 – S15 QR kodum ve giriş geçmişi ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/visit_utils.dart';
import '../../models/app_user.dart';
import '../../models/gym_visit.dart';
import '../../models/membership.dart';
import '../../providers/membership/my_membership_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../providers/visit/visit_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';
import '../gym/members_screen.dart' show memberStatusTone;
import '../gym/visit_tile.dart';

class QrScreen extends ConsumerWidget {
  const QrScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(Routes.memberQr.title)),
      body: SafeArea(
        child: AsyncValueView<AppUser?>(
          value: ref.watch(currentUserProvider),
          onRetry: () => ref.invalidate(currentUserProvider),
          isEmpty: (user) => user == null,
          empty: const EmptyState(
            icon: Icons.qr_code_2,
            title: 'Oturum bilgisi alınamadı',
          ),
          builder: (user) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.screen),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _QrCard(user: user!),
                    const SizedBox(height: Spacing.lg),
                    const _MembershipStatus(),
                    const SizedBox(height: Spacing.xl),
                    const _VisitHistory(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Üyenin adı ve büyük QR kod. Kodun içeriği yalnızca kullanıcı kimliğini
/// taşır (BR-VIS-01).
class _QrCard extends StatelessWidget {
  const _QrCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          user.fullName,
          style: theme.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Spacing.lg),
        // QR kod, koyu temada da okunabilsin diye her zaman beyaz zemin
        // üzerine siyah çizilir.
        Container(
          padding: const EdgeInsets.all(Spacing.md),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Spacing.radius),
          ),
          child: QrImageView(
            // İçerik anahtar olarak da verilir; kullanıcı değişirse kod yeniden
            // çizilir.
            key: ValueKey(VisitUtils.buildQrContent(user.id)),
            data: VisitUtils.buildQrContent(user.id),
            size: 240,
            backgroundColor: Colors.white,
            semanticsLabel: 'Giriş için QR kodunuz',
          ),
        ),
        const SizedBox(height: Spacing.sm),
        Text(
          'Girişte ve çıkışta bu kodu görevliye gösterin.',
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// QR kodun altındaki üyelik durumu; geçerli üyelik yoksa uyarı bandı.
class _MembershipStatus extends ConsumerWidget {
  const _MembershipStatus();

  static const String noValidMembershipMessage =
      'Geçerli üyeliğiniz yok. Girişte reddedilirsiniz.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView<List<Membership>>(
      value: ref.watch(myMembershipsProvider),
      onRetry: () => ref.invalidate(myMembershipsProvider),
      builder: (memberships) {
        final now = DateTime.now();
        final status = MembershipUtils.displayStatus(memberships, now);
        final current = MembershipUtils.currentMembership(memberships, now);
        // Girişte aranan, geçerli üyeliktir (BR-MBR-07); dondurulmuş ya da
        // henüz başlamamış üyelikle giriş yapılamaz.
        final isValid =
            current != null && MembershipUtils.isCurrentlyValid(current, now);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                StatusChip(label: status.label, tone: memberStatusTone(status)),
                if (isValid) ...[
                  const SizedBox(width: Spacing.sm),
                  Text(MembershipUtils.remainingLabel(current, now)),
                ],
              ],
            ),
            if (!isValid) ...[
              const SizedBox(height: Spacing.md),
              const InfoBanner(
                message: noValidMembershipMessage,
                tone: StatusTone.negative,
                icon: Icons.error_outline,
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Giriş-çıkış geçmişi: yeniden eskiye; "Daha fazla göster" ile sayfalanır.
class _VisitHistory extends ConsumerStatefulWidget {
  const _VisitHistory();

  @override
  ConsumerState<_VisitHistory> createState() => _VisitHistoryState();
}

class _VisitHistoryState extends ConsumerState<_VisitHistory> {
  int _limit = AppConstants.pageSize;

  @override
  Widget build(BuildContext context) {
    final visits = ref.watch(myVisitsProvider(_limit));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Giriş geçmişi'),
        AsyncValueView<List<GymVisit>>(
          value: visits,
          onRetry: () => ref.invalidate(myVisitsProvider(_limit)),
          isEmpty: (items) => items.isEmpty,
          empty: const EmptyState(
            icon: Icons.history,
            title: 'Henüz giriş kaydınız yok',
          ),
          builder: (items) => Column(
            children: [
              for (final visit in items) VisitTile(visit: visit),
              // Sınır kadar kayıt geldiyse devamı olabilir.
              if (items.length >= _limit)
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.sm),
                  child: SecondaryButton(
                    label: 'Daha fazla göster',
                    onPressed: () =>
                        setState(() => _limit += AppConstants.pageSize),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
