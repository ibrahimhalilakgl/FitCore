// P-7.2 – Giriş-çıkış kaydının satırı
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/visit_utils.dart';
import '../../models/gym_visit.dart';
import '../../widgets/status_chip.dart';

/// Bir giriş-çıkış kaydı: tarih (ya da üyenin adı), giriş ve çıkış saati,
/// kalış süresi. Çıkışı olmayan kayıtta "İçeride" etiketi görünür.
class VisitTile extends StatelessWidget {
  const VisitTile({
    super.key,
    required this.visit,
    this.showMemberName = false,
    this.trailing,
  });

  static const String insideLabel = 'İçeride';

  final GymVisit visit;

  /// true ise başlıkta tarih yerine üyenin adı yazar (salonun listeleri).
  final bool showMemberName;

  /// Verilirse "İçeride" etiketinin yerine gösterilir (ör. "Çıkış yap").
  final Widget? trailing;

  /// "09:15 – 10:40 • 1 sa 25 dk" ya da içerideki üye için "09:15 –".
  static String timeText(GymVisit visit) {
    final checkIn = AppDateUtils.time(visit.checkInAt);
    final checkOut = visit.checkOutAt;
    if (checkOut == null) return '$checkIn –';
    return '$checkIn – ${AppDateUtils.time(checkOut)} • '
        '${VisitUtils.stayText(checkOut.difference(visit.checkInAt))}';
  }

  @override
  Widget build(BuildContext context) {
    final date = AppDateUtils.date(visit.checkInAt);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        showMemberName ? visit.memberName : date,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(timeText(visit)),
      trailing:
          trailing ??
          (visit.isOpen
              ? const StatusChip(label: insideLabel, tone: StatusTone.positive)
              : null),
    );
  }
}
