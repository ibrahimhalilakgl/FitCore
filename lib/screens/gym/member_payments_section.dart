// P-6.6 – S33 Üye detayının Ödemeler bölümü
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/errors/failure_mapper.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/validators.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/payment.dart';
import '../../providers/membership/payment_providers.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';

/// Ödeme satırı: tutar, tür, yöntem ve tarih. İptal edilen ödeme üstü çizili
/// ve "İptal edildi" etiketiyle gösterilir; kayıt silinmez (BR-MBR-16).
/// [onVoid] verilirse tamamlanmış ödemede "İptal et" düğmesi görünür.
class PaymentTile extends StatelessWidget {
  const PaymentTile({super.key, required this.payment, this.onVoid});

  final Payment payment;
  final VoidCallback? onVoid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVoided = payment.status == PaymentStatus.voided;
    final details = [
      '${payment.type.label} • ${payment.method.label} • '
          '${AppDateUtils.date(payment.paidAt)}',
      if (payment.note != null) 'Not: ${payment.note}',
      if (isVoided && payment.voidReason != null)
        'İptal nedeni: ${payment.voidReason}',
    ];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        Formatters.money(payment.amount),
        style: theme.textTheme.titleMedium?.copyWith(
          decoration: isVoided ? TextDecoration.lineThrough : null,
          color: isVoided ? theme.colorScheme.onSurfaceVariant : null,
        ),
      ),
      subtitle: Text(details.join('\n')),
      isThreeLine: details.length > 1,
      trailing: isVoided
          ? StatusChip(label: payment.status.label, tone: StatusTone.negative)
          : (onVoid == null
                ? null
                : TextButton(
                    onPressed: onVoid,
                    child: const Text(AppStrings.cancelAction),
                  )),
    );
  }
}

/// Salon yöneticisinin üye detayında gördüğü ödemeler: yeniden eskiye liste,
/// "Ödeme ekle" ve satırda "İptal et".
class MemberPaymentsSection extends ConsumerWidget {
  const MemberPaymentsSection({super.key, required this.member});

  final AppUser member;

  Future<void> _void(
    BuildContext context,
    WidgetRef ref,
    Payment payment,
  ) async {
    final reason = await ConfirmDialog.showWithReason(
      context,
      title: 'Ödemeyi iptal et',
      message:
          '${Formatters.money(payment.amount)} tutarındaki ödeme iptal '
          'edilecek. Kayıt silinmez; "İptal edildi" olarak görünür ve gelire '
          'katılmaz.',
      confirmLabel: AppStrings.cancelAction,
      reasonLabel: 'İptal nedeni',
      reasonValidator: MembershipValidators.cancelReason,
      isDestructive: true,
    );
    if (reason == null) return;
    final ok = await ref
        .read(paymentsControllerProvider.notifier)
        .voidPayment(payment, reason);
    if (ok && context.mounted) showAppMessage(context, 'Ödeme iptal edildi.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isBusy = ref.watch(paymentsControllerProvider).isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Ödemeler'),
        AsyncValueView<List<Payment>>(
          value: ref.watch(memberPaymentsProvider(member.id)),
          onRetry: () => ref.invalidate(memberPaymentsProvider(member.id)),
          isEmpty: (items) => items.isEmpty,
          empty: Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
            child: Text(
              'Ödeme kaydı yok.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          builder: (items) => Column(
            children: [
              for (final payment in items)
                PaymentTile(
                  payment: payment,
                  onVoid: isBusy ? null : () => _void(context, ref, payment),
                ),
            ],
          ),
        ),
        const SizedBox(height: Spacing.sm),
        SecondaryButton(
          label: AddPaymentSheet.title,
          icon: Icons.add,
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => AddPaymentSheet(member: member),
          ),
        ),
      ],
    );
  }
}

/// "Ödeme ekle" alt sayfası: tür, tutar, yöntem, not.
class AddPaymentSheet extends ConsumerStatefulWidget {
  const AddPaymentSheet({super.key, required this.member});

  static const String title = 'Ödeme ekle';

  final AppUser member;

  @override
  ConsumerState<AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends ConsumerState<AddPaymentSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  PaymentType? _type;
  PaymentMethod? _method;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(paymentsControllerProvider.notifier)
        .add(
          member: widget.member,
          type: _type!,
          amount: Validators.parseDecimal(_amount.text)!,
          method: _method!,
          note: _note.text,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Ödeme kaydedildi.');
    } else {
      // Hata alt sayfanın içinde gösterilir; arkadaki ekranda görünmezdi.
      final error = ref.read(paymentsControllerProvider).error;
      setState(() => _error = mapFailure(error ?? '').message);
    }
  }

  static String? _required(Object? value) =>
      value == null ? AppStrings.validationRequired : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(paymentsControllerProvider).isLoading;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AddPaymentSheet.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: Spacing.lg),
              AppDropdown<PaymentType>(
                label: 'Ödeme türü',
                value: _type,
                items: {
                  for (final type in PaymentType.values) type: type.label,
                },
                validator: _required,
                onChanged: (value) => setState(() => _type = value),
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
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
                validator: _required,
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
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.sm),
                  child: Text(
                    _error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: Spacing.lg),
              PrimaryButton(
                label: AppStrings.save,
                isLoading: isSaving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
