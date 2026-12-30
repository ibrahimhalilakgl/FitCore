// P-5.1 – S13 Salon başvurusu ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/gym_rules.dart';
import '../../models/enums.dart';
import '../../models/gym_application.dart';
import '../../providers/gym/gym_application_controller.dart';
import '../../repositories/gym_application_repository.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';

class GymApplicationScreen extends ConsumerWidget {
  const GymApplicationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(gymApplicationControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    return Scaffold(
      appBar: AppBar(title: Text(Routes.gymApplication.title)),
      body: SafeArea(
        child: AsyncValueView<GymApplication?>(
          value: ref.watch(myGymApplicationProvider),
          onRetry: () => ref.invalidate(myGymApplicationProvider),
          builder: (application) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.screen),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                // Ekran, başvurunun durumuna göre değişir.
                child: switch (application?.status) {
                  null => const GymApplicationForm(),
                  ApplicationStatus.pending => _PendingCard(
                    application: application!,
                  ),
                  ApplicationStatus.rejected => GymApplicationForm(
                    key: ValueKey(application!.updatedAt),
                    rejected: application,
                  ),
                  ApplicationStatus.approved => const InfoBanner(
                    message: 'Başvurunuz onaylandı; salonunuz oluşturuldu.',
                    tone: StatusTone.positive,
                    icon: Icons.check_circle_outline,
                  ),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bekleyen başvurunun özeti ve "Başvuruyu geri çek" işlemi.
class _PendingCard extends ConsumerWidget {
  const _PendingCard({required this.application});

  final GymApplication application;

  Future<void> _withdraw(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Başvuruyu geri çek',
      message:
          'Başvurunuz silinecek. İsterseniz sonra yeniden başvurabilirsiniz.',
      confirmLabel: 'Başvuruyu geri çek',
      isDestructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(gymApplicationControllerProvider.notifier)
        .withdraw();
    if (ok && context.mounted) {
      showAppMessage(context, 'Başvurunuz geri çekildi.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isBusy = ref.watch(gymApplicationControllerProvider).isLoading;
    final createdAt = application.createdAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        application.gymName,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    StatusChip(
                      label: application.status.label,
                      tone: StatusTone.warning,
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.sm),
                Text('${application.city} • ${application.address}'),
                Text('Telefon: ${application.phone}'),
                if (application.description != null) ...[
                  const SizedBox(height: Spacing.sm),
                  Text(application.description!),
                ],
                if (createdAt != null) ...[
                  const SizedBox(height: Spacing.sm),
                  Text(
                    'Başvuru tarihi: ${AppDateUtils.date(createdAt)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Spacing.md),
        const InfoBanner(
          message:
              'Başvurunuz platform yöneticisi tarafından inceleniyor. '
              'Sonuçlandığında bildirim alacaksınız.',
        ),
        const SizedBox(height: Spacing.lg),
        SecondaryButton(
          label: 'Başvuruyu geri çek',
          isLoading: isBusy,
          onPressed: () => _withdraw(context, ref),
        ),
      ],
    );
  }
}

/// Başvuru formu. [rejected] verildiyse ret nedeni gösterilir ve form önceki
/// bilgilerle dolu açılır.
class GymApplicationForm extends ConsumerStatefulWidget {
  const GymApplicationForm({super.key, this.rejected});

  final GymApplication? rejected;

  @override
  ConsumerState<GymApplicationForm> createState() => _GymApplicationFormState();
}

class _GymApplicationFormState extends ConsumerState<GymApplicationForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _gymName;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _description;
  String? _city;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final previous = widget.rejected;
    _gymName = TextEditingController(text: previous?.gymName ?? '');
    _address = TextEditingController(text: previous?.address ?? '');
    _phone = TextEditingController(text: previous?.phone ?? '');
    _description = TextEditingController(text: previous?.description ?? '');
    _city = AppConstants.cities.contains(previous?.city)
        ? previous?.city
        : null;
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    final input = GymApplicationInput(
      gymName: _gymName.text,
      city: _city!,
      address: _address.text,
      phone: _phone.text,
      description: _description.text,
    );
    final controller = ref.read(gymApplicationControllerProvider.notifier);
    final ok = widget.rejected == null
        ? await controller.submit(input)
        : await controller.resubmit(input);
    if (ok && mounted) showAppMessage(context, 'Başvurunuz gönderildi.');
  }

  @override
  void dispose() {
    _gymName.dispose();
    _address.dispose();
    _phone.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = ref.watch(gymApplicationControllerProvider).isLoading;
    final rejected = widget.rejected;
    return Form(
      key: _formKey,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rejected != null) ...[
            InfoBanner(
              message:
                  'Başvurunuz reddedildi. Neden: '
                  '${rejected.rejectionReason ?? 'belirtilmemiş'}',
              tone: StatusTone.negative,
              icon: Icons.error_outline,
            ),
            const SizedBox(height: Spacing.lg),
          ] else ...[
            const InfoBanner(
              message:
                  'Salonunuzu YeniFit\'e eklemek için başvurun. Başvurunuz '
                  'onaylanınca salon yöneticisi olursunuz.',
            ),
            const SizedBox(height: Spacing.lg),
          ],
          AppTextField(
            label: 'Salon adı',
            controller: _gymName,
            validator: GymValidators.gymName,
            textInputAction: TextInputAction.next,
            enabled: !isBusy,
          ),
          const SizedBox(height: Spacing.lg),
          AppDropdown<String>(
            label: 'Şehir',
            value: _city,
            items: {for (final city in AppConstants.cities) city: city},
            validator: GymValidators.city,
            onChanged: (value) => setState(() => _city = value),
            enabled: !isBusy,
          ),
          const SizedBox(height: Spacing.lg),
          AppTextField(
            label: 'Adres',
            controller: _address,
            validator: GymValidators.address,
            maxLines: 3,
            enabled: !isBusy,
          ),
          const SizedBox(height: Spacing.lg),
          AppTextField(
            label: 'Telefon',
            controller: _phone,
            validator: GymValidators.phone,
            keyboardType: TextInputType.phone,
            hintText: '3XXXXXXXXX',
            enabled: !isBusy,
          ),
          const SizedBox(height: Spacing.lg),
          AppTextField(
            label: 'Açıklama',
            controller: _description,
            validator: GymValidators.description,
            maxLines: 4,
            isOptional: true,
            enabled: !isBusy,
          ),
          const SizedBox(height: Spacing.xl),
          PrimaryButton(
            label: rejected == null ? 'Başvur' : 'Yeniden başvur',
            isLoading: isBusy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
