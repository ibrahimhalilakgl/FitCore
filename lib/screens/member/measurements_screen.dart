// P-11.3 – S21 Ölçümlerim ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/route_names.dart';
import '../../models/app_user.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/measurement_view.dart';

/// Üyenin kendi ölçümleri: özet, grafik ve geçmiş. İçerik, antrenörün öğrenci
/// detayındaki "Ölçümler" sekmesiyle aynı bileşendir ([MeasurementView]).
class MemberMeasurementsScreen extends ConsumerWidget {
  const MemberMeasurementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(Routes.memberMeasurements.title)),
      body: SafeArea(
        child: AsyncValueView<AppUser?>(
          value: ref.watch(currentUserProvider),
          onRetry: () => ref.invalidate(currentUserProvider),
          isEmpty: (user) => user == null,
          empty: const EmptyState(
            icon: Icons.monitor_weight_outlined,
            title: 'Oturum bilgisi alınamadı',
          ),
          // Ölçümler oturumdaki üyenin kimliğiyle okunur.
          builder: (user) => MeasurementView(memberId: user!.id),
        ),
      ),
    );
  }
}
