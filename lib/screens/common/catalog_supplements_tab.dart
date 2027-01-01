// P-10.1 – S09 Katalog ekranının "Takviyeler" sekmesi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/errors/failure_mapper.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/supplement_utils.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/enums.dart';
import '../../models/supplement.dart';
import '../../providers/supplement/supplement_catalog_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import 'catalog_list.dart';

class SupplementCatalogTab extends ConsumerWidget {
  const SupplementCatalogTab({super.key});

  static const String addLabel = 'Takviye ekle';

  static void _openForm(BuildContext context, [Supplement? supplement]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SupplementFormSheet(supplement: supplement),
    );
  }

  static void _openDetail(
    BuildContext context,
    Supplement supplement, {
    required bool canEdit,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SupplementDetailSheet(
        supplement: supplement,
        // Düzenleme düğmesi yalnızca düzenleme yetkisi olan kayıtta görünür.
        onEdit: canEdit
            ? () {
                Navigator.of(sheetContext).pop();
                _openForm(context, supplement);
              }
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    final userGymId = ref.watch(
      currentUserProvider.select((user) => user.value?.gymId),
    );
    final catalog = ref.watch(supplementCatalogProvider);
    final canAdd =
        CatalogRules.gymIdForNewRecord(
          permissions: permissions,
          userGymId: userGymId,
        ) !=
        null;
    final canSeed =
        permissions.contains(Permissions.catalogManageGlobal) &&
        (catalog.value?.every(
              (supplement) => supplement.gymId != AppConstants.globalGymId,
            ) ??
            false);

    return Stack(
      children: [
        CatalogList<Supplement, SupplementCategory>(
          items: catalog,
          onRetry: () => ref.invalidate(supplementCatalogProvider),
          applyFilter: (all, search, category) =>
              SupplementUtils.filterSupplements(
                all,
                search: search,
                category: category,
              ),
          filterOptions: {
            for (final category in SupplementCategory.values)
              category: category.label,
          },
          searchHint: 'Takviye adına göre ara',
          emptyTitle: 'Katalogda takviye yok',
          emptyIcon: Icons.medication_outlined,
          header: canSeed ? const CatalogSeedButton() : null,
          bottomPadding: 88,
          itemBuilder: (context, supplement) => SupplementTile(
            supplement: supplement,
            onTap: () => _openDetail(
              context,
              supplement,
              // BR-SUP-02: egzersizlerle aynı kural.
              canEdit: CatalogRules.canEdit(
                recordGymId: supplement.gymId,
                permissions: permissions,
                userGymId: userGymId,
              ),
            ),
          ),
        ),
        if (canAdd)
          Positioned(
            right: Spacing.screen,
            bottom: Spacing.screen,
            child: FloatingActionButton.extended(
              heroTag: 'supplement-add',
              onPressed: () => _openForm(context),
              icon: const Icon(Icons.add),
              label: const Text(addLabel),
            ),
          ),
      ],
    );
  }
}

/// Katalog satırı: ad, kategori ve önerilen doz.
class SupplementTile extends StatelessWidget {
  const SupplementTile({super.key, required this.supplement, this.onTap});

  final Supplement supplement;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CatalogTile(
      title: supplement.name,
      subtitle: '${supplement.category.label} • ${supplement.defaultDosage}',
      isGymOnly: supplement.gymId != AppConstants.globalGymId,
      isActive: supplement.isActive,
      onTap: onTap,
    );
  }
}

/// Takviye ayrıntısı: açıklama ve uyarı metni.
class SupplementDetailSheet extends StatelessWidget {
  const SupplementDetailSheet({
    super.key,
    required this.supplement,
    this.onEdit,
  });

  final Supplement supplement;

  /// Verilirse "Düzenle" düğmesi gösterilir.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final warnings = supplement.warnings;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(supplement.name, style: theme.textTheme.titleLarge),
            const SizedBox(height: Spacing.xs),
            Text(
              '${supplement.category.label} • Önerilen doz: '
              '${supplement.defaultDosage}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Spacing.lg),
            Text(supplement.description ?? 'Açıklama eklenmemiş.'),
            if (warnings != null) ...[
              const SizedBox(height: Spacing.lg),
              Text('Uyarı', style: theme.textTheme.titleSmall),
              Text(warnings),
            ],
            if (onEdit != null) ...[
              const SizedBox(height: Spacing.xl),
              SecondaryButton(
                label: 'Düzenle',
                icon: Icons.edit_outlined,
                onPressed: onEdit,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Takviye ekleme ve düzenleme alt sayfası.
class SupplementFormSheet extends ConsumerStatefulWidget {
  const SupplementFormSheet({super.key, this.supplement});

  /// Düzenlenen takviye; yeni kayıtta null.
  final Supplement? supplement;

  @override
  ConsumerState<SupplementFormSheet> createState() =>
      _SupplementFormSheetState();
}

class _SupplementFormSheetState extends ConsumerState<SupplementFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.supplement?.name ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.supplement?.description ?? '',
  );
  late final TextEditingController _dosage = TextEditingController(
    text: widget.supplement?.defaultDosage ?? '',
  );
  late final TextEditingController _warnings = TextEditingController(
    text: widget.supplement?.warnings ?? '',
  );
  late SupplementCategory? _category = widget.supplement?.category;
  late bool _isActive = widget.supplement?.isActive ?? true;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_name, _description, _dosage, _warnings]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.supplement;
    final ok = await ref
        .read(supplementCatalogControllerProvider.notifier)
        .save(
          Supplement(
            id: existing?.id ?? '',
            // Yeni kayıtta katalog (ortak ya da salon) denetleyicide belirlenir.
            gymId: existing?.gymId ?? '',
            name: _name.text,
            nameLower: '',
            category: _category!,
            description: _description.text,
            defaultDosage: _dosage.text,
            warnings: _warnings.text,
            isActive: _isActive,
            createdBy: existing?.createdBy ?? '',
          ),
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Takviye kaydedildi.');
    } else {
      final error = ref.read(supplementCatalogControllerProvider).error;
      setState(() => _error = mapFailure(error ?? '').message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(supplementCatalogControllerProvider).isLoading;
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
                widget.supplement == null
                    ? SupplementCatalogTab.addLabel
                    : 'Takviyeyi düzenle',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Takviye adı',
                controller: _name,
                validator: SupplementValidators.name,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppDropdown<SupplementCategory>(
                label: 'Kategori',
                value: _category,
                items: {
                  for (final item in SupplementCategory.values)
                    item: item.label,
                },
                validator: WorkoutValidators.requiredChoice,
                onChanged: (value) => setState(() => _category = value),
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Açıklama',
                controller: _description,
                validator: SupplementValidators.longText,
                maxLines: 3,
                isOptional: true,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Önerilen doz',
                controller: _dosage,
                validator: SupplementValidators.defaultDosage,
                hintText: 'Örn. Günde 5 g',
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Uyarı metni',
                controller: _warnings,
                validator: SupplementValidators.longText,
                maxLines: 3,
                isOptional: true,
                enabled: !isSaving,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Etkin'),
                subtitle: const Text(
                  'Pasif takviye yeni plan kaleminde seçilemez.',
                ),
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
