// P-10.3 – S28 Takviye planı düzenleyici ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/supplement_utils.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/enums.dart';
import '../../models/supplement.dart';
import '../../models/supplement_plan.dart';
import '../../models/trainer_client.dart';
import '../../providers/appointment/client_providers.dart';
import '../../providers/supplement/supplement_catalog_providers.dart';
import '../../providers/supplement/supplement_plan_providers.dart';
import '../../widgets/app_date_field.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';
import '../common/catalog_list.dart';
import '../common/catalog_supplements_tab.dart' show SupplementTile;
import 'client_supplement_plans_tab.dart' show planStatusTone;

/// Takviye ekranlarında her zaman görünen, kapatılamayan hekim uyarısı.
// BR-SUP-08
class DoctorWarningBanner extends StatelessWidget {
  const DoctorWarningBanner({super.key});

  static const String message = 'Takviye kullanmadan önce hekiminize danışın.';

  @override
  Widget build(BuildContext context) {
    return const InfoBanner(
      message: message,
      tone: StatusTone.warning,
      icon: Icons.health_and_safety_outlined,
    );
  }
}

class SupplementPlanEditorScreen extends ConsumerStatefulWidget {
  const SupplementPlanEditorScreen({
    super.key,
    required this.memberId,
    required this.planId,
  });

  final String memberId;

  /// Düzenlenen planın kimliği; yeni plan için "new".
  final String planId;

  static const String notClientMessage = 'Bu üye artık öğrenciniz değil.';

  @override
  ConsumerState<SupplementPlanEditorScreen> createState() =>
      _SupplementPlanEditorScreenState();
}

class _SupplementPlanEditorScreenState
    extends ConsumerState<SupplementPlanEditorScreen> {
  /// Plan henüz kaydedilmediyse null; ilk "Kaydet"ten sonra oluşan planın
  /// kimliğini alır.
  late String? _planId = widget.planId == AppConstants.newRecordId
      ? null
      : widget.planId;

  @override
  Widget build(BuildContext context) {
    ref.listen(supplementPlanControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final link = ref.watch(clientLinkProvider(widget.memberId));
    final planId = _planId;
    return Scaffold(
      appBar: AppBar(title: Text(Routes.supplementPlanEditor.title)),
      body: SafeArea(
        child: Column(
          children: [
            // Uyarı bandı ekranın üstünde sabittir; içerik altında kayar.
            const Padding(
              padding: EdgeInsets.fromLTRB(
                Spacing.screen,
                Spacing.sm,
                Spacing.screen,
                0,
              ),
              child: DoctorWarningBanner(),
            ),
            Expanded(
              child: AsyncValueView<TrainerClient?>(
                value: link,
                onRetry: () =>
                    ref.invalidate(clientLinkProvider(widget.memberId)),
                // BR-SUP-10: ilişki sonlandıysa antrenör planı göremez.
                isEmpty: (client) =>
                    client == null || client.status != ClientStatus.active,
                empty: const EmptyState(
                  icon: Icons.person_off_outlined,
                  title: SupplementPlanEditorScreen.notClientMessage,
                ),
                builder: (client) {
                  if (planId == null) {
                    return SupplementPlanForm(
                      key: const ValueKey('new'),
                      client: client!,
                      plan: null,
                      onCreated: (id) => setState(() => _planId = id),
                    );
                  }
                  return AsyncValueView<SupplementPlan?>(
                    value: ref.watch(supplementPlanProvider(planId)),
                    onRetry: () =>
                        ref.invalidate(supplementPlanProvider(planId)),
                    isEmpty: (plan) => plan == null,
                    empty: const EmptyState(
                      icon: Icons.medication_outlined,
                      title: AppStrings.errorNotFound,
                    ),
                    // Form plan kimliğiyle anahtarlanır: canlı güncellemede
                    // yeniden kurulmaz, yazılanlar kaybolmaz. Durum
                    // değişince (arşivleme) salt okunur hâle geçmek için
                    // durum da anahtara katılır.
                    builder: (plan) => SupplementPlanForm(
                      key: ValueKey('${plan!.id}-${plan.status.value}'),
                      client: client!,
                      plan: plan,
                      onCreated: (_) {},
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plan formu: başlık, tarihler, genel not ve kalemler. "Kaydet" planı ve
/// kalemlerini birlikte kaydeder.
class SupplementPlanForm extends ConsumerStatefulWidget {
  const SupplementPlanForm({
    super.key,
    required this.client,
    required this.plan,
    required this.onCreated,
  });

  final TrainerClient client;

  /// Düzenlenen plan; yeni planda null.
  final SupplementPlan? plan;

  /// Plan ilk kez kaydedildiğinde oluşan kimlikle çağrılır.
  final ValueChanged<String> onCreated;

  static const String addItemLabel = 'Kalem ekle';
  static const String archiveLabel = 'Arşivle';

  @override
  ConsumerState<SupplementPlanForm> createState() => _SupplementPlanFormState();
}

class _SupplementPlanFormState extends ConsumerState<SupplementPlanForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.plan?.title ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.plan?.generalNote ?? '',
  );
  late DateTime _startDate =
      widget.plan?.startDate ?? MembershipUtils.startOfDay(DateTime.now());
  late DateTime? _endDate = widget.plan?.endDate;

  /// Kalemler kaydedilene kadar burada tutulur; planla birlikte yazılır.
  late final List<SupplementPlanItem> _items = [...?widget.plan?.items];
  bool _submitted = false;
  String? _itemsError;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<SupplementPlanItem?> _openItemSheet({
    required String supplementId,
    required String supplementName,
    required String dosage,
    SupplementPlanItem? item,
  }) {
    return showModalBottomSheet<SupplementPlanItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => PlanItemSheet(
        supplementId: supplementId,
        supplementName: supplementName,
        initialDosage: dosage,
        item: item,
      ),
    );
  }

  Future<void> _addItem() async {
    final supplement = await showModalBottomSheet<Supplement>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const SupplementPickerSheet(),
    );
    if (supplement == null || !mounted) return;
    final item = await _openItemSheet(
      supplementId: supplement.id,
      supplementName: supplement.name,
      // Doz, katalogdaki önerilen dozla dolu gelir; antrenör değiştirebilir.
      dosage: supplement.defaultDosage,
    );
    if (item == null || !mounted) return;
    // BR-SUP-04
    if (SupplementUtils.hasDuplicateItem(_items, item)) {
      showAppMessage(context, SupplementUtils.duplicateItemMessage);
      return;
    }
    setState(() {
      _items.add(item);
      _itemsError = null;
    });
  }

  Future<void> _editItem(int index) async {
    final current = _items[index];
    final item = await _openItemSheet(
      supplementId: current.supplementId,
      supplementName: current.supplementName,
      dosage: current.dosage,
      item: current,
    );
    if (item == null || !mounted) return;
    if (SupplementUtils.hasDuplicateItem(_items, item, exceptIndex: index)) {
      showAppMessage(context, SupplementUtils.duplicateItemMessage);
      return;
    }
    setState(() => _items[index] = item);
  }

  Future<void> _save() async {
    final itemsError = SupplementUtils.itemsError(_items);
    setState(() {
      _submitted = true;
      _itemsError = itemsError;
    });
    if (!_formKey.currentState!.validate() || itemsError != null) return;
    final controller = ref.read(supplementPlanControllerProvider.notifier);
    final plan = widget.plan;
    if (plan == null) {
      final id = await controller.create(
        memberId: widget.client.memberId,
        memberName: widget.client.memberName,
        title: _title.text,
        items: List.of(_items),
        startDate: _startDate,
        endDate: _endDate,
        generalNote: _note.text,
      );
      if (id != null && mounted) {
        showAppMessage(context, 'Takviye planı kaydedildi.');
        widget.onCreated(id);
      }
      return;
    }
    final ok = await controller.saveChanges(
      planId: plan.id,
      title: _title.text,
      items: List.of(_items),
      startDate: _startDate,
      endDate: _endDate,
      generalNote: _note.text,
    );
    if (ok && mounted) showAppMessage(context, 'Takviye planı kaydedildi.');
  }

  Future<void> _archive() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Planı arşivle',
      message:
          'Arşivlenen plan üyenin etkin planı olmaktan çıkar ve artık '
          'değiştirilemez.',
      confirmLabel: SupplementPlanForm.archiveLabel,
      isDestructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(supplementPlanControllerProvider.notifier)
        .archive(widget.plan!.id);
    if (ok && mounted) showAppMessage(context, 'Plan arşivlendi.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = widget.plan;
    final isSaving = ref.watch(supplementPlanControllerProvider).isLoading;
    final readOnly = plan?.status == PlanStatus.archived;
    final enabled = !isSaving && !readOnly;
    final today = MembershipUtils.startOfDay(DateTime.now());
    final canAddMore = _items.length < SupplementUtils.maxItems;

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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.client.memberName,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    if (plan != null)
                      StatusChip(
                        label: plan.status.label,
                        tone: planStatusTone(plan.status),
                      ),
                  ],
                ),
                if (readOnly) ...[
                  const SizedBox(height: Spacing.md),
                  const InfoBanner(
                    message: 'Bu plan arşivlendi; değiştirilemez.',
                  ),
                ],
                const SizedBox(height: Spacing.lg),
                AppTextField(
                  label: 'Plan başlığı',
                  controller: _title,
                  validator: SupplementValidators.planTitle,
                  enabled: enabled,
                ),
                const SizedBox(height: Spacing.lg),
                AppDateField(
                  label: 'Başlangıç tarihi',
                  value: _startDate,
                  firstDate: DateTime(today.year - 1, today.month, today.day),
                  lastDate: DateTime(today.year + 2, today.month, today.day),
                  onChanged: (value) => setState(() => _startDate = value),
                  enabled: enabled,
                ),
                const SizedBox(height: Spacing.lg),
                AppDateField(
                  label: 'Bitiş tarihi',
                  value: _endDate,
                  firstDate: DateTime(today.year - 1, today.month, today.day),
                  lastDate: DateTime(today.year + 3, today.month, today.day),
                  validator: (value) =>
                      SupplementValidators.endDate(value, _startDate),
                  onChanged: (value) => setState(() => _endDate = value),
                  isOptional: true,
                  enabled: enabled,
                ),
                const SizedBox(height: Spacing.lg),
                AppTextField(
                  label: 'Genel not',
                  controller: _note,
                  validator: SupplementValidators.note,
                  maxLines: 2,
                  isOptional: true,
                  enabled: enabled,
                ),
                const SizedBox(height: Spacing.xl),
                SectionHeader(
                  title:
                      'Kalemler (${_items.length}/${SupplementUtils.maxItems})',
                ),
                if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
                    child: Text(
                      'Plana henüz takviye eklenmedi.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (var index = 0; index < _items.length; index++)
                  PlanItemCard(
                    item: _items[index],
                    actions: readOnly
                        ? const []
                        : [
                            IconButton(
                              tooltip: 'Düzenle',
                              onPressed: enabled
                                  ? () => _editItem(index)
                                  : null,
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Çıkar',
                              onPressed: enabled
                                  ? () => setState(() => _items.removeAt(index))
                                  : null,
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                  ),
                if (_itemsError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Spacing.xs),
                    child: Text(
                      _itemsError!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                if (!readOnly) ...[
                  const SizedBox(height: Spacing.sm),
                  SecondaryButton(
                    label: SupplementPlanForm.addItemLabel,
                    icon: Icons.add,
                    // BR-SUP-04: bir plan en fazla 10 kalem içerir.
                    onPressed: enabled && canAddMore ? _addItem : null,
                  ),
                  const SizedBox(height: Spacing.xl),
                  PrimaryButton(
                    label: AppStrings.save,
                    isLoading: isSaving,
                    onPressed: _save,
                  ),
                  if (plan != null) ...[
                    const SizedBox(height: Spacing.sm),
                    SecondaryButton(
                      label: SupplementPlanForm.archiveLabel,
                      icon: Icons.archive_outlined,
                      onPressed: enabled ? _archive : null,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Plan kalemi: takviye adı, doz, kullanım zamanı ve not. [footnote] verilirse
/// kalemin altında gösterilir (üyenin ekranında katalogdaki uyarı metni).
class PlanItemCard extends StatelessWidget {
  const PlanItemCard({
    super.key,
    required this.item,
    this.actions = const [],
    this.showTiming = true,
    this.footnote,
  });

  final SupplementPlanItem item;
  final List<Widget> actions;

  /// false ise kullanım zamanı yazılmaz (kalemler zamana göre gruplandıysa).
  final bool showTiming;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final note = item.note;
    return Card(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.lg,
          Spacing.md,
          Spacing.sm,
          Spacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.supplementName, style: theme.textTheme.titleMedium),
            const SizedBox(height: Spacing.xs),
            // Doz, antrenörün yazdığı metin olarak gösterilir.
            Text(
              showTiming
                  ? '${item.dosage} • ${item.timing.label}'
                  : item.dosage,
            ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: Spacing.xs),
                child: Text('Not: $note', style: muted),
              ),
            if (footnote != null)
              Padding(
                padding: const EdgeInsets.only(top: Spacing.xs),
                child: Text('Uyarı: $footnote', style: muted),
              ),
            if (actions.isNotEmpty)
              Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
          ],
        ),
      ),
    );
  }
}

/// Katalog seçici: arama ve kategori süzgeci; yalnızca etkin takviyeler.
/// Seçilen takviyeyle kapanır.
class SupplementPickerSheet extends ConsumerWidget {
  const SupplementPickerSheet({super.key});

  static const String emptyMessage =
      'Katalogda takviye yok. Önce katalogdan takviye ekleyin.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Takviye seç', style: theme.textTheme.titleLarge),
              Expanded(
                child: CatalogList<Supplement, SupplementCategory>(
                  items: ref.watch(supplementCatalogProvider),
                  onRetry: () => ref.invalidate(supplementCatalogProvider),
                  // BR-SUP-01: pasif takviye yeni kalemde seçilemez.
                  applyFilter: (all, search, category) =>
                      SupplementUtils.filterSupplements(
                        all,
                        search: search,
                        category: category,
                        activeOnly: true,
                      ),
                  filterOptions: {
                    for (final category in SupplementCategory.values)
                      category: category.label,
                  },
                  searchHint: 'Takviye adına göre ara',
                  emptyTitle: emptyMessage,
                  emptyIcon: Icons.medication_outlined,
                  horizontalPadding: 0,
                  itemBuilder: (context, supplement) => SupplementTile(
                    supplement: supplement,
                    onTap: () => Navigator.of(context).pop(supplement),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kalem alt sayfası: doz, kullanım zamanı ve not. "Kaydet" ile girilen
/// kalemle kapanır.
class PlanItemSheet extends StatefulWidget {
  const PlanItemSheet({
    super.key,
    required this.supplementId,
    required this.supplementName,
    required this.initialDosage,
    this.item,
  });

  final String supplementId;
  final String supplementName;
  final String initialDosage;

  /// Düzenlenen kalem; yeni kalemde null.
  final SupplementPlanItem? item;

  @override
  State<PlanItemSheet> createState() => _PlanItemSheetState();
}

class _PlanItemSheetState extends State<PlanItemSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _dosage = TextEditingController(
    text: widget.initialDosage,
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.item?.note ?? '',
  );
  late SupplementTiming? _timing = widget.item?.timing;

  @override
  void dispose() {
    _dosage.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final note = _note.text.trim();
    Navigator.of(context).pop(
      SupplementPlanItem(
        supplementId: widget.supplementId,
        supplementName: widget.supplementName,
        dosage: _dosage.text.trim(),
        timing: _timing!,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.supplementName, style: theme.textTheme.titleLarge),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Doz',
                controller: _dosage,
                validator: SupplementValidators.itemDosage,
              ),
              const SizedBox(height: Spacing.lg),
              AppDropdown<SupplementTiming>(
                label: 'Kullanım zamanı',
                value: _timing,
                items: {
                  for (final timing in SupplementTiming.values)
                    timing: timing.label,
                },
                validator: WorkoutValidators.requiredChoice,
                onChanged: (value) => setState(() => _timing = value),
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Not',
                controller: _note,
                validator: SupplementValidators.note,
                maxLines: 2,
                isOptional: true,
              ),
              const SizedBox(height: Spacing.lg),
              PrimaryButton(label: AppStrings.save, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
