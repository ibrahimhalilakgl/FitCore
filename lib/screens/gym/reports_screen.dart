// P-13.6 – S37 Salon raporları ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/membership_utils.dart';
import '../../models/appointment.dart';
import '../../models/gym_visit.dart';
import '../../models/membership.dart';
import '../../models/payment.dart';
import '../../providers/dashboard/report_calculations.dart';
import '../../providers/dashboard/report_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_date_field.dart';
import '../../widgets/dashboard_card.dart';
import '../../widgets/filter_chips_bar.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/report_charts.dart';

class GymReportsScreen extends ConsumerStatefulWidget {
  const GymReportsScreen({super.key});

  @override
  ConsumerState<GymReportsScreen> createState() => _GymReportsScreenState();
}

class _GymReportsScreenState extends ConsumerState<GymReportsScreen> {
  ReportPreset _preset = ReportPreset.thisMonth;

  /// Raporların hesaplandığı aralık; açılışta "Bu ay".
  late ReportRange _range = ReportCalculations.dateRangePresets(
    DateTime.now(),
  )[ReportPreset.thisMonth]!;

  void _selectPreset(ReportPreset preset) {
    final presets = ReportCalculations.dateRangePresets(DateTime.now());
    setState(() {
      _preset = preset;
      // Özel aralıkta raporlar, kullanıcı "Uygula"ya basana kadar değişmez.
      if (preset != ReportPreset.custom) _range = presets[preset]!;
    });
  }

  /// Raporları yeniden hesaplar (aşağı çekince).
  Future<void> _refresh() async {
    ref
      ..invalidate(reportPaymentsProvider(_range))
      ..invalidate(reportMembershipsProvider(_range))
      ..invalidate(reportVisitsProvider(_range))
      ..invalidate(reportAppointmentsProvider(_range));
    await ref
        .read(reportPaymentsProvider(_range).future)
        .then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final permissions = ref.watch(permissionsProvider);
    // Kullanıcının okuma yetkisi olmayan kaynağa bağlı kart ve raporlar
    // gösterilmez (docs/modules/dashboard-reporting.md, Bölüm 7).
    final canPayments = permissions.contains(Permissions.paymentManage);
    final canMemberships = permissions.contains(Permissions.membershipManage);
    final canVisits = permissions.contains(Permissions.visitManage);
    final canAppointments = permissions.contains(
      Permissions.appointmentManageGym,
    );
    final range = _range;
    final isDaily = ReportCalculations.isDaily(range);
    final payments = ref.watch(reportPaymentsProvider(range));
    final memberships = ref.watch(reportMembershipsProvider(range));
    final visits = ref.watch(reportVisitsProvider(range));
    final appointments = ref.watch(reportAppointmentsProvider(range));

    return Scaffold(
      appBar: AppBar(title: Text(Routes.gymReports.title)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(Spacing.screen),
            children: [
              FilterChipsBar<ReportPreset>(
                options: {
                  for (final preset in ReportPreset.values)
                    preset: preset.label,
                },
                selected: _preset,
                onSelected: _selectPreset,
              ),
              if (_preset == ReportPreset.custom) ...[
                const SizedBox(height: Spacing.md),
                CustomRangeForm(
                  initial: range,
                  onApply: (custom) => setState(() => _range = custom),
                ),
              ],
              const SizedBox(height: Spacing.sm),
              Text(
                AppDateUtils.range(range.start, range.end),
                key: const ValueKey('report-range'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Spacing.lg),
              // Özet kartları
              DashboardGrid(
                children: [
                  if (canPayments)
                    AsyncDashboardCard<List<Payment>>(
                      title: 'Toplam gelir',
                      icon: Icons.payments_outlined,
                      value: payments,
                      onRetry: () =>
                          ref.invalidate(reportPaymentsProvider(range)),
                      builder: (items) => DashboardValue(
                        Formatters.money(
                          ReportCalculations.totalRevenue(items),
                        ),
                      ),
                    ),
                  if (canMemberships)
                    AsyncDashboardCard<List<Membership>>(
                      title: 'Yeni üyelik',
                      icon: Icons.card_membership_outlined,
                      value: memberships,
                      onRetry: () =>
                          ref.invalidate(reportMembershipsProvider(range)),
                      builder: (items) => DashboardValue('${items.length}'),
                    ),
                  if (canVisits)
                    AsyncDashboardCard<List<GymVisit>>(
                      title: 'Toplam giriş',
                      icon: Icons.login,
                      value: visits,
                      onRetry: () =>
                          ref.invalidate(reportVisitsProvider(range)),
                      builder: (items) => DashboardValue('${items.length}'),
                    ),
                  if (canAppointments)
                    AsyncDashboardCard<List<Appointment>>(
                      title: 'Tamamlanan randevu',
                      icon: Icons.event_available,
                      value: appointments,
                      onRetry: () =>
                          ref.invalidate(reportAppointmentsProvider(range)),
                      builder: (items) => DashboardValue(
                        '${ReportCalculations.completedAppointmentCount(items)}',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
              // Grafikler ve tablolar
              DashboardGrid(
                children: [
                  if (canPayments)
                    AsyncDashboardCard<List<Payment>>(
                      title: 'Gelir',
                      icon: Icons.bar_chart,
                      value: payments,
                      onRetry: () =>
                          ref.invalidate(reportPaymentsProvider(range)),
                      builder: (items) => RevenueChart(
                        payments: items,
                        range: range,
                        isDaily: isDaily,
                      ),
                    ),
                  if (canPayments)
                    AsyncDashboardCard<List<Payment>>(
                      title: 'Ödeme yöntemine göre gelir',
                      icon: Icons.account_balance_wallet_outlined,
                      value: payments,
                      onRetry: () =>
                          ref.invalidate(reportPaymentsProvider(range)),
                      builder: (items) => RevenueByMethodTable(items),
                    ),
                  if (canMemberships)
                    AsyncDashboardCard<List<Membership>>(
                      title: 'Yeni üyelikler',
                      icon: Icons.bar_chart,
                      value: memberships,
                      onRetry: () =>
                          ref.invalidate(reportMembershipsProvider(range)),
                      builder: (items) => NewMembershipsChart(
                        memberships: items,
                        range: range,
                        isDaily: isDaily,
                      ),
                    ),
                  if (canMemberships)
                    AsyncDashboardCard<List<Membership>>(
                      title: 'Pakete göre satış',
                      icon: Icons.sell_outlined,
                      value: memberships,
                      onRetry: () =>
                          ref.invalidate(reportMembershipsProvider(range)),
                      builder: (items) => PackageSalesTable(items),
                    ),
                  if (canVisits)
                    AsyncDashboardCard<List<GymVisit>>(
                      title: 'Girişler',
                      icon: Icons.show_chart,
                      value: visits,
                      onRetry: () =>
                          ref.invalidate(reportVisitsProvider(range)),
                      builder: (items) =>
                          VisitsChart(visits: items, range: range),
                    ),
                  if (canAppointments)
                    AsyncDashboardCard<List<Appointment>>(
                      title: 'Antrenör başına randevu',
                      icon: Icons.sports,
                      value: appointments,
                      onRetry: () =>
                          ref.invalidate(reportAppointmentsProvider(range)),
                      builder: (items) => TrainerAppointmentsTable(items),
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

/// Özel aralık: başlangıç ve bitiş tarihi ile "Uygula". Bitiş başlangıçtan
/// önce ve bugünden sonra olamaz; aralık en fazla 366 gündür.
// BR-DSH-07
class CustomRangeForm extends StatefulWidget {
  const CustomRangeForm({
    super.key,
    required this.initial,
    required this.onApply,
  });

  final ReportRange initial;
  final ValueChanged<ReportRange> onApply;

  static const String applyLabel = 'Uygula';

  @override
  State<CustomRangeForm> createState() => _CustomRangeFormState();
}

class _CustomRangeFormState extends State<CustomRangeForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late DateTime _start = widget.initial.start;
  late DateTime _end = MembershipUtils.startOfDay(widget.initial.end);

  void _apply() {
    if (!_formKey.currentState!.validate()) return;
    widget.onApply(ReportCalculations.rangeOf(_start, _end));
  }

  @override
  Widget build(BuildContext context) {
    final today = MembershipUtils.startOfDay(DateTime.now());
    final earliest = DateTime(today.year - 5, today.month, today.day);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppDateField(
            label: 'Başlangıç',
            value: _start,
            firstDate: earliest,
            lastDate: today,
            onChanged: (value) => setState(() => _start = value),
          ),
          const SizedBox(height: Spacing.md),
          AppDateField(
            label: 'Bitiş',
            value: _end,
            firstDate: earliest,
            // Bitiş bugünden sonra olamaz.
            lastDate: today,
            validator: (value) => value == null
                ? null
                : ReportCalculations.rangeError(_start, value, DateTime.now()),
            onChanged: (value) => setState(() => _end = value),
          ),
          const SizedBox(height: Spacing.md),
          PrimaryButton(label: CustomRangeForm.applyLabel, onPressed: _apply),
        ],
      ),
    );
  }
}

/// Verisi olmayan raporun metni.
class _NoRecords extends StatelessWidget {
  const _NoRecords();

  @override
  Widget build(BuildContext context) =>
      const DashboardNote(ReportCalculations.noRecordsMessage);
}

/// Grafiğin yatay eksenindeki tarih: günlükte kısa tarih, aylıkta ay ve yıl.
String _axisDate(DateTime date, {required bool isDaily}) =>
    isDaily ? AppDateUtils.shortDate(date) : AppDateUtils.monthYear(date);

/// Eksen etiketinin yaklaşık genişliği: kısa tarih ("09.12.2026") ay
/// etiketinden ("Ara 2026") geniştir.
double _axisLabelWidth({required bool isDaily}) => isDaily ? 72 : 56;

/// Gelir: çubuk grafik; 31 güne kadar günlük, daha uzun aralıkta aylık.
class RevenueChart extends StatelessWidget {
  const RevenueChart({
    super.key,
    required this.payments,
    required this.range,
    required this.isDaily,
  });

  final List<Payment> payments;
  final ReportRange range;
  final bool isDaily;

  @override
  Widget build(BuildContext context) {
    if (ReportCalculations.completed(payments).isEmpty) {
      return const _NoRecords();
    }
    final series = isDaily
        ? ReportCalculations.revenueByDay(payments, range)
        : ReportCalculations.revenueByMonth(payments, range);
    return SimpleBarChart(
      entries: [
        for (final item in series)
          (label: _axisDate(item.date, isDaily: isDaily), value: item.amount),
      ],
      formatValue: Formatters.money,
      semanticLabel:
          'Gelir grafiği: toplam '
          '${Formatters.money(ReportCalculations.totalRevenue(payments))}',
      // Para biçimi ("10.000,00 ₺") geniş yer tutar.
      axisWidth: 84,
      labelWidth: _axisLabelWidth(isDaily: isDaily),
    );
  }
}

/// Yeni üyelikler: çubuk grafik; 31 güne kadar günlük, daha uzun aralıkta
/// aylık.
class NewMembershipsChart extends StatelessWidget {
  const NewMembershipsChart({
    super.key,
    required this.memberships,
    required this.range,
    required this.isDaily,
  });

  final List<Membership> memberships;
  final ReportRange range;
  final bool isDaily;

  @override
  Widget build(BuildContext context) {
    if (memberships.isEmpty) return const _NoRecords();
    final dates = [
      for (final membership in memberships)
        if (membership.createdAt != null) membership.createdAt!,
    ];
    final series = isDaily
        ? ReportCalculations.countByDay(dates, range)
        : ReportCalculations.countByMonth(dates, range);
    return SimpleBarChart(
      entries: [
        for (final item in series)
          (
            label: _axisDate(item.date, isDaily: isDaily),
            value: item.count.toDouble(),
          ),
      ],
      formatValue: (value) => value.round().toString(),
      semanticLabel: 'Yeni üyelik grafiği: toplam ${memberships.length}',
      axisWidth: 32,
      labelWidth: _axisLabelWidth(isDaily: isDaily),
      wholeNumbers: true,
    );
  }
}

/// Girişler: günlük çizgi grafik; giriş olmayan gün sıfırdır.
class VisitsChart extends StatelessWidget {
  const VisitsChart({super.key, required this.visits, required this.range});

  final List<GymVisit> visits;
  final ReportRange range;

  @override
  Widget build(BuildContext context) {
    if (visits.isEmpty) return const _NoRecords();
    return SimpleLineChart(
      entries: [
        for (final item in ReportCalculations.visitsByDay(visits, range))
          (
            label: AppDateUtils.shortDate(item.date),
            value: item.count.toDouble(),
          ),
      ],
      formatValue: (value) => value.round().toString(),
      semanticLabel: 'Giriş grafiği: toplam ${visits.length}',
      axisWidth: 32,
      wholeNumbers: true,
    );
  }
}

/// Ödeme yöntemine göre gelir: üç satırlı tablo.
class RevenueByMethodTable extends StatelessWidget {
  const RevenueByMethodTable(this.payments, {super.key});

  final List<Payment> payments;

  @override
  Widget build(BuildContext context) {
    if (ReportCalculations.completed(payments).isEmpty) {
      return const _NoRecords();
    }
    final totals = ReportCalculations.revenueByMethod(payments);
    return ReportTable(
      headers: const ['Yöntem', 'Tutar'],
      rows: [
        for (final entry in totals.entries)
          [entry.key.label, Formatters.money(entry.value)],
      ],
    );
  }
}

/// Pakete göre satış: paket adı, adet, tutar.
class PackageSalesTable extends StatelessWidget {
  const PackageSalesTable(this.memberships, {super.key});

  final List<Membership> memberships;

  @override
  Widget build(BuildContext context) {
    if (memberships.isEmpty) return const _NoRecords();
    return ReportTable(
      headers: const ['Paket', 'Adet', 'Tutar'],
      rows: [
        for (final sale in ReportCalculations.salesByPackage(memberships))
          [sale.packageName, '${sale.count}', Formatters.money(sale.amount)],
      ],
    );
  }
}

/// Antrenör başına randevu: tamamlanan, gelmedi, iptal.
class TrainerAppointmentsTable extends StatelessWidget {
  const TrainerAppointmentsTable(this.appointments, {super.key});

  final List<Appointment> appointments;

  @override
  Widget build(BuildContext context) {
    final rows = ReportCalculations.appointmentsByTrainer(appointments);
    if (rows.isEmpty) return const _NoRecords();
    return ReportTable(
      headers: const ['Antrenör', 'Tamamlanan', 'Gelmedi', 'İptal'],
      rows: [
        for (final row in rows)
          [
            row.trainerName,
            '${row.completed}',
            '${row.noShow}',
            '${row.cancelled}',
          ],
      ],
    );
  }
}

/// Rapor tablosu: ilk sütun ad (sola dayalı), diğerleri sayı (sağa dayalı).
/// Dar ekranda sığmazsa yatay kaydırılır.
class ReportTable extends StatelessWidget {
  const ReportTable({super.key, required this.headers, required this.rows});

  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final headerStyle = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget cell(String text, int column, {TextStyle? style}) => Padding(
      padding: EdgeInsets.only(
        left: column == 0 ? 0 : Spacing.lg,
        top: Spacing.sm,
        bottom: Spacing.sm,
      ),
      child: Text(
        text,
        style: style,
        textAlign: column == 0 ? TextAlign.start : TextAlign.end,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: Table(
            // Boş kalan genişlik ad sütununa verilir.
            columnWidths: const {0: IntrinsicColumnWidth(flex: 1)},
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder(
              horizontalInside: BorderSide(
                color: theme.colorScheme.outlineVariant,
              ),
            ),
            children: [
              TableRow(
                children: [
                  for (var column = 0; column < headers.length; column++)
                    cell(headers[column], column, style: headerStyle),
                ],
              ),
              for (final row in rows)
                TableRow(
                  children: [
                    for (var column = 0; column < row.length; column++)
                      cell(row[column], column),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
