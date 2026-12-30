// P-6.2 – S31 Paketler ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/errors/failure_mapper.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/validators.dart';
import '../../models/membership_package.dart';
import '../../providers/membership/package_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_chip.dart';

/// Paketin süre ve fiyat metni: "30 gün • 1.500,00 ₺".
String packageSummary(MembershipPackage package) =>
    '${package.durationDays} gün • ${Formatters.money(package.price)}';

class PackagesScreen extends ConsumerWidget {
  const PackagesScreen({super.key});

  static const String addLabel = 'Paket ekle';

  static Future<void> _openForm(
    BuildContext context, [
    MembershipPackage? package,
  ]) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => PackageFormSheet(package: package),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packages = ref.watch(gymPackagesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(Routes.gymPackages.title)),
      floatingActionButton: PermissionGate(
        permission: Permissions.packageManage,
        child: FloatingActionButton.extended(
          onPressed: () => _openForm(context),
          icon: const Icon(Icons.add),
          label: const Text(addLabel),
        ),
      ),
      body: SafeArea(
        child: AsyncValueView<List<MembershipPackage>>(
          value: packages,
          onRetry: () => ref.invalidate(gymPackagesProvider),
          isEmpty: (items) => items.isEmpty,
          empty: EmptyState(
            icon: Icons.sell_outlined,
            title: 'Henüz paket tanımlamadınız',
            description: 'Üyelik verebilmek için önce paket ekleyin.',
            actionLabel: addLabel,
            onAction: () => _openForm(context),
          ),
          // Etkin paketler üstte gelir; sıralamayı repository yapar.
          builder: (items) => ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final package = items[index];
              return ListTile(
                title: Text(
                  package.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(packageSummary(package)),
                trailing: package.isActive
                    ? const Icon(Icons.chevron_right)
                    : const StatusChip(
                        label: 'Pasif',
                        tone: StatusTone.neutral,
                      ),
                onTap: () => _openForm(context, package),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Paket ekleme ve düzenleme alt sayfası.
class PackageFormSheet extends ConsumerStatefulWidget {
  const PackageFormSheet({super.key, this.package});

  /// Düzenlenen paket; yeni pakette null.
  final MembershipPackage? package;

  @override
  ConsumerState<PackageFormSheet> createState() => _PackageFormSheetState();
}

class _PackageFormSheetState extends ConsumerState<PackageFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _duration;
  late final TextEditingController _price;
  late bool _isActive;
  bool _submitted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final package = widget.package;
    _name = TextEditingController(text: package?.name ?? '');
    _description = TextEditingController(text: package?.description ?? '');
    _duration = TextEditingController(
      text: package == null ? '' : '${package.durationDays}',
    );
    _price = TextEditingController(
      text: package == null ? '' : _priceText(package.price),
    );
    _isActive = package?.isActive ?? true;
  }

  /// 1500.0 → "1500", 1499.9 → "1499,9".
  static String _priceText(double price) => price == price.roundToDouble()
      ? price.round().toString()
      : price.toString().replaceAll('.', ',');

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _duration.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final controller = ref.read(packagesControllerProvider.notifier);
    final ok = await controller.save(
      existing: widget.package,
      name: _name.text,
      description: _description.text,
      durationDays: int.parse(_duration.text.trim()),
      price: Validators.parseDecimal(_price.text)!,
      isActive: _isActive,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Paket kaydedildi.');
    } else {
      // Hata alt sayfanın içinde gösterilir; arkadaki ekranda görünmezdi.
      final error = ref.read(packagesControllerProvider).error;
      setState(() => _error = mapFailure(error ?? '').message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(packagesControllerProvider).isLoading;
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
              Text(
                widget.package == null
                    ? PackagesScreen.addLabel
                    : 'Paketi düzenle',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Paket adı',
                controller: _name,
                validator: MembershipValidators.packageName,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Açıklama',
                controller: _description,
                validator: MembershipValidators.packageDescription,
                maxLines: 2,
                isOptional: true,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Süre (gün)',
                controller: _duration,
                validator: MembershipValidators.durationDays,
                keyboardType: TextInputType.number,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Fiyat (₺)',
                controller: _price,
                validator: MembershipValidators.price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                enabled: !isSaving,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Etkin'),
                subtitle: const Text('Pasif paket yeni satışta seçilemez.'),
                value: _isActive,
                onChanged: isSaving
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Spacing.sm),
                  child: Text(
                    _error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: Spacing.sm),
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
