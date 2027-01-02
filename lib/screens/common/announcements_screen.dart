// P-12.3 – S08 Duyurular ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/errors/failure_mapper.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/announcement_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../models/announcement.dart';
import '../../models/enums.dart';
import '../../providers/notification/announcement_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_chip.dart';

class AnnouncementsScreen extends ConsumerWidget {
  const AnnouncementsScreen({super.key});

  static const String addLabel = 'Duyuru ekle';

  void _openForm(BuildContext context, [Announcement? announcement]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AnnouncementFormSheet(announcement: announcement),
    );
  }

  void _openDetail(
    BuildContext context,
    Announcement announcement, {
    required bool showAudience,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AnnouncementDetailSheet(
        announcement: announcement,
        showAudience: showAudience,
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Announcement announcement,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Duyuruyu sil',
      message: '${announcement.title} duyurusu kalıcı olarak silinecek.',
      confirmLabel: 'Sil',
      isDestructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(announcementControllerProvider.notifier)
        .delete(announcement.id);
    if (!context.mounted) return;
    if (ok) {
      showAppMessage(context, 'Duyuru silindi.');
    } else {
      showAppFailure(context, ref.read(announcementControllerProvider).error!);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    final gymId = ref.watch(
      currentUserProvider.select((user) => user.value?.gymId),
    );
    // Salon duyurusunu yalnızca announcement.manage_gym yetkili ve bir salona
    // bağlı kullanıcı yayınlar (BR-NTF-08).
    final canAdd =
        permissions.contains(Permissions.announcementManageGym) &&
        gymId != null;
    return Scaffold(
      appBar: AppBar(title: Text(Routes.announcements.title)),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(context),
              icon: const Icon(Icons.add),
              label: const Text(addLabel),
            )
          : null,
      body: SafeArea(
        child: AsyncValueView<List<Announcement>>(
          value: ref.watch(visibleAnnouncementsProvider),
          onRetry: () => ref.invalidate(announcementsProvider),
          isEmpty: (items) => items.isEmpty,
          empty: const EmptyState(
            icon: Icons.campaign_outlined,
            title: 'Henüz duyuru yok',
          ),
          builder: (items) => ListView(
            // Alttaki boşluk, son satırın "Duyuru ekle" düğmesinin altında
            // kalmaması içindir.
            padding: const EdgeInsets.fromLTRB(
              Spacing.screen,
              Spacing.screen,
              Spacing.screen,
              88,
            ),
            children: [
              for (final announcement in items)
                AnnouncementTile(
                  announcement: announcement,
                  canManage: AnnouncementUtils.canManage(
                    announcement,
                    permissions: permissions,
                    gymId: gymId,
                  ),
                  onTap: () =>
                      _openDetail(context, announcement, showAudience: canAdd),
                  onEdit: () => _openForm(context, announcement),
                  onDelete: () => _delete(context, ref, announcement),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Duyurunun yayın tarihi ve yayınlayanı: "2 Ocak 2027 • Salon Sahibi".
String announcementByline(Announcement announcement) =>
    '${AppDateUtils.date(announcement.publishedAt)} • '
    '${announcement.createdByName}';

/// Duyuru satırı: başlık, metnin ilk iki satırı, yayın tarihi ve yayınlayan;
/// sabitlenmişse iğne simgesi, sistem duyurusunda "Sistem" etiketi.
class AnnouncementTile extends StatelessWidget {
  const AnnouncementTile({
    super.key,
    required this.announcement,
    required this.canManage,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Announcement announcement;

  /// Düzenleme ve silme işlemleri gösterilsin mi.
  final bool canManage;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.sm,
            Spacing.sm,
            Spacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (announcement.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(right: Spacing.sm),
                      child: Icon(
                        Icons.push_pin,
                        size: 18,
                        color: colors.primary,
                        semanticLabel: 'Sabitlenmiş',
                      ),
                    ),
                  Expanded(
                    child: Text(
                      announcement.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (canManage)
                    PopupMenuButton<VoidCallback>(
                      tooltip: 'İşlemler',
                      onSelected: (action) => action(),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: onEdit,
                          child: const Text('Düzenle'),
                        ),
                        PopupMenuItem(
                          value: onDelete,
                          child: const Text('Sil'),
                        ),
                      ],
                    )
                  else
                    // Menü yokken de satır yüksekliği aynı kalsın.
                    const SizedBox(height: 48),
                ],
              ),
              Text(
                announcement.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: Spacing.sm),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (AnnouncementUtils.isSystem(announcement))
                    const StatusChip(label: 'Sistem', tone: StatusTone.info),
                  Text(
                    announcementByline(announcement),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Duyurunun tamamı.
class AnnouncementDetailSheet extends StatelessWidget {
  const AnnouncementDetailSheet({
    super.key,
    required this.announcement,
    required this.showAudience,
  });

  final Announcement announcement;

  /// Hedef kitle yalnızca duyuruyu yönetebilen kullanıcıya gösterilir.
  final bool showAudience;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Spacing.screen,
            0,
            Spacing.screen,
            Spacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(announcement.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: Spacing.xs),
              Text(announcementByline(announcement), style: muted),
              if (showAudience)
                Text(
                  'Hedef kitle: ${announcement.audience.label}',
                  style: muted,
                ),
              const SizedBox(height: Spacing.lg),
              Text(announcement.body),
            ],
          ),
        ),
      ),
    );
  }
}

/// Duyuru ekleme ve düzenleme formu: başlık, metin, hedef kitle, sabitle.
class AnnouncementFormSheet extends ConsumerStatefulWidget {
  const AnnouncementFormSheet({super.key, this.announcement});

  /// Düzenlenen duyuru; yeni duyuruda null.
  final Announcement? announcement;

  @override
  ConsumerState<AnnouncementFormSheet> createState() =>
      _AnnouncementFormSheetState();
}

class _AnnouncementFormSheetState extends ConsumerState<AnnouncementFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.announcement?.title ?? '',
  );
  late final TextEditingController _body = TextEditingController(
    text: widget.announcement?.body ?? '',
  );
  late Audience? _audience = widget.announcement?.audience;
  late bool _isPinned = widget.announcement?.isPinned ?? false;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  /// Bu duyuru sabitlenebilir mi: salonda en fazla üç sabit duyuru olur.
  // BR-NTF-10
  bool get _canPin {
    final gymId =
        widget.announcement?.gymId ??
        ref.read(currentUserProvider).value?.gymId;
    if (gymId == null) return false;
    return AnnouncementUtils.canPin(
      ref.read(announcementsProvider).value ?? const [],
      gymId: gymId,
      exceptId: widget.announcement?.id,
    );
  }

  void _togglePin(bool value) {
    if (value && !_canPin) {
      setState(() => _error = AnnouncementUtils.pinLimitMessage);
      return;
    }
    setState(() {
      _isPinned = value;
      _error = null;
    });
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.announcement;
    final ok = await ref
        .read(announcementControllerProvider.notifier)
        .save(
          existing: existing,
          title: _title.text,
          body: _body.text,
          audience: _audience!,
          isPinned: _isPinned,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(
        context,
        existing == null ? 'Duyuru yayınlandı.' : 'Duyuru güncellendi.',
      );
    } else {
      final error = ref.read(announcementControllerProvider).error;
      setState(() => _error = mapFailure(error ?? '').message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(announcementControllerProvider).isLoading;
    // Sabitleme sınırı canlı listeden hesaplanır; liste dinlenir.
    ref.watch(announcementsProvider);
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
                widget.announcement == null
                    ? AnnouncementsScreen.addLabel
                    : 'Duyuruyu düzenle',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Başlık',
                controller: _title,
                validator: AnnouncementValidators.title,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Metin',
                controller: _body,
                validator: AnnouncementValidators.body,
                maxLines: 5,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppDropdown<Audience>(
                label: 'Hedef kitle',
                value: _audience,
                items: {
                  for (final audience in Audience.values)
                    audience: audience.label,
                },
                validator: AnnouncementValidators.audience,
                onChanged: (value) => setState(() => _audience = value),
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sabitle'),
                subtitle: const Text(
                  'Sabitlenen duyuru listenin üstünde durur.',
                ),
                value: _isPinned,
                onChanged: isSaving ? null : _togglePin,
              ),
              if (_error != null) ...[
                const SizedBox(height: Spacing.sm),
                Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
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
