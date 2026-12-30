// P-6.4 – S34 Üyelik ve ödeme formu
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/validators.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/membership.dart';
import '../../models/membership_package.dart';
import '../../providers/membership/members_providers.dart';
import '../../providers/membership/membership_actions_controller.dart';
import '../../widgets/app_date_field.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';

class MembershipFormScreen extends ConsumerWidget {
  const MembershipFormScreen({super.key, required this.memberId});

  final String memberId;

  static const String noActivePackageMessage =
      'Üyelik verebilmek için önce etkin bir paket tanımlayın.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(membershipFormDataProvider(memberId));
    ref.listen(membershipActionsControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    return Scaffold(
      appBar: AppBar(title: Text(Routes.membershipForm.title)),
      body: SafeArea(
        child: AsyncValueView<MembershipFormData>(
          value: data,
          onRetry: () => ref.invalidate(gymMemberProvider(memberId)),
          isEmpty: (form) => form.member == null || form.activePackages.isEmpty,
          empty: data.value?.member == null
              ? const EmptyState(
                  icon: Icons.person_off_outlined,
                  title: AppStrings.errorNotFound,
                )
              : EmptyState(
                  icon: Icons.sell_outlined,
                  title: noActivePackageMessage,
                  actionLabel: Routes.gymPackages.title,
                  onAction: () => context.push(Routes.gymPackages.path),
                ),
          builder: (form) => MembershipForm(
            // Form, üye değişmedikçe yeniden kurulmaz; yazılanlar kaybolmaz.
            key: ValueKey(memberId),
            member: form.member!,
            packages: form.activePackages,
            memberships: form.memberships,
          ),
        ),
      ),
    );
  }
}

class MembershipForm extends ConsumerStatefulWidget {
  const MembershipForm({
    super.key,
    required this.member,
    required this.packages,
    required this.memberships,
  });

  final AppUser member;

  /// Yalnızca etkin paketler; boş olamaz.
  final List<MembershipPackage> packages;
  final List<Membership> memberships;

  @override
  ConsumerState<MembershipForm> createState() => _MembershipFormState();
}

class _MembershipFormState extends ConsumerState<MembershipForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  late String _packageId;
  late DateTime _startDate;
  late bool _takePayment;
  PaymentMethod? _method;
  bool _submitted = false;

  /// Seçili paket. Paket bu arada pasifleştirilip listeden çıktıysa ilk
  /// etkin pakete dönülür.
  MembershipPackage get _package => widget.packages.firstWhere(
    (package) => package.id == _packageId,
    orElse: () => widget.packages.first,
  );

  @override
  void initState() {
    super.initState();
    final first = widget.packages.first;
    _packageId = first.id;
    _startDate = MembershipUtils.startOfDay(DateTime.now());
    // Ücretsiz pakette ödeme alınmaz (BR-MBR-15).
    _takePayment = first.price > 0;
    _amount.text = _amountText(first.price);
  }

  /// 1500.0 → "1500", 1499.9 → "1499,9".
  static String _amountText(double amount) => amount == amount.roundToDouble()
      ? amount.round().toString()
      : amount.toString().replaceAll('.', ',');

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool isRenewal}) async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(membershipActionsControllerProvider.notifier)
        .grant(
          member: widget.member,
          package: _package,
          startDate: _startDate,
          isRenewal: isRenewal,
          paymentAmount: _takePayment
              ? Validators.parseDecimal(_amount.text)
              : null,
          paymentMethod: _takePayment ? _method : null,
          paymentNote: _note.text,
        );
    if (ok && mounted) {
      showAppMessage(
        context,
        isRenewal ? 'Üyelik yenilendi.' : 'Üyelik verildi.',
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = MembershipUtils.startOfDay(now);
    final isSaving = ref.watch(membershipActionsControllerProvider).isLoading;
    // Bitişi geçmemiş bir üyeliği varsa bu bir yenilemedir: başlangıç, o
    // üyeliğin bitişini izleyen gündür ve değiştirilemez (BR-MBR-06).
    final renewalBase = MembershipUtils.renewalBase(widget.memberships, now);
    final isRenewal = renewalBase != null;
    final start = isRenewal
        ? MembershipUtils.renewalStartDate(renewalBase, now)
        : _startDate;
    final package = _package;
    // BR-MBR-03
    final end = MembershipUtils.endDateFor(start, package.durationDays);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.screen),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _formKey,
            autovalidateMode: _submitted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.member.fullName, style: theme.textTheme.titleLarge),
                const SizedBox(height: Spacing.lg),
                if (isRenewal) ...[
                  InfoBanner(
                    message:
                        'Mevcut üyelik ${AppDateUtils.date(renewalBase.endDate)} '
                        'tarihinde bitiyor; yeni üyelik ertesi gün başlar.',
                  ),
                  const SizedBox(height: Spacing.lg),
                ],
                AppDropdown<String>(
                  label: 'Paket',
                  value: package.id,
                  items: {
                    for (final option in widget.packages)
                      option.id:
                          '${option.name} — ${option.durationDays} gün • '
                          '${Formatters.money(option.price)}',
                  },
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _packageId = value;
                      // Tutar, seçilen paketin fiyatıyla yeniden doldurulur.
                      _amount.text = _amountText(_package.price);
                    });
                  },
                  enabled: !isSaving,
                ),
                const SizedBox(height: Spacing.lg),
                AppDateField(
                  label: 'Başlangıç tarihi',
                  value: start,
                  firstDate: today,
                  // BR-MBR-04
                  lastDate: today.add(
                    const Duration(days: MembershipUtils.maxStartOffsetDays),
                  ),
                  onChanged: (value) => setState(() => _startDate = value),
                  enabled: !isSaving && !isRenewal,
                ),
                const SizedBox(height: Spacing.lg),
                // Bitiş tarihi hesaplanır; elle değiştirilemez.
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Bitiş tarihi',
                    enabled: false,
                  ),
                  child: Text(
                    AppDateUtils.date(end),
                    key: const ValueKey('membership-end-date'),
                  ),
                ),
                const SizedBox(height: Spacing.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ödeme al'),
                  value: _takePayment,
                  onChanged: isSaving
                      ? null
                      : (value) => setState(() => _takePayment = value),
                ),
                if (_takePayment) ...[
                  const SectionHeader(title: 'Ödeme'),
                  const SizedBox(height: Spacing.sm),
                  AppTextField(
                    label: 'Tutar (₺)',
                    controller: _amount,
                    validator: MembershipValidators.paymentAmount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    enabled: !isSaving,
                  ),
                  const SizedBox(height: Spacing.lg),
                  AppDropdown<PaymentMethod>(
                    label: 'Ödeme yöntemi',
                    value: _method,
                    items: {
                      for (final method in PaymentMethod.values)
                        method: method.label,
                    },
                    validator: (value) =>
                        value == null ? AppStrings.validationRequired : null,
                    onChanged: (value) => setState(() => _method = value),
                    enabled: !isSaving,
                  ),
                  const SizedBox(height: Spacing.lg),
                  AppTextField(
                    label: 'Not',
                    controller: _note,
                    validator: MembershipValidators.note,
                    maxLines: 2,
                    isOptional: true,
                    enabled: !isSaving,
                  ),
                ],
                const SizedBox(height: Spacing.xl),
                PrimaryButton(
                  label: isRenewal ? 'Üyeliği yenile' : 'Üyelik ver',
                  isLoading: isSaving,
                  onPressed: () => _submit(isRenewal: isRenewal),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
