// P-7.4 – Kamerayla QR okuma görünümü
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/spacing.dart';

/// Kamera görünümünü üreten işlev. Ekran bunu bir provider'dan alır; böylece
/// testte gerçek kamera yerine sahte bir bileşen verilebilir.
typedef QrScannerBuilder = Widget Function({
  required ValueChanged<String> onCode,
  required VoidCallback onManualEntry,
});

final qrScannerBuilderProvider = Provider<QrScannerBuilder>(
  (ref) =>
      ({required onCode, required onManualEntry}) =>
          QrScannerView(onCode: onCode, onManualEntry: onManualEntry),
);

/// Kamera görüntüsünü gösterir ve okunan kodun metnini [onCode] ile bildirir.
/// Bu bileşen yalnızca "QR Okut" sekmesi görünürken ağaçtadır; sekmeden
/// çıkılınca kamera kapanır.
class QrScannerView extends StatelessWidget {
  const QrScannerView({
    super.key,
    required this.onCode,
    required this.onManualEntry,
  });

  static const String permissionMessage =
      'QR okutmak için kamera izni gerekiyor. İzin veremiyorsanız elle giriş '
      'yapabilirsiniz.';
  static const String unavailableMessage =
      'Kamera kullanılamıyor. Elle giriş yapabilirsiniz.';
  static const String manualEntryLabel = 'Elle giriş yap';

  final ValueChanged<String> onCode;

  /// "Elle giriş yap" bağlantısına basılınca çağrılır.
  final VoidCallback onManualEntry;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(Spacing.radius),
      child: MobileScanner(
        onDetect: (capture) {
          for (final barcode in capture.barcodes) {
            final value = barcode.rawValue;
            if (value != null && value.isNotEmpty) {
              onCode(value);
              return;
            }
          }
        },
        errorBuilder: (context, error) => CameraUnavailable(
          message: error.errorCode == MobileScannerErrorCode.permissionDenied
              ? permissionMessage
              : unavailableMessage,
          onManualEntry: onManualEntry,
        ),
      ),
    );
  }
}

/// Kamera açılamadığında gösterilen açıklama ve "Elle giriş yap" bağlantısı.
class CameraUnavailable extends StatelessWidget {
  const CameraUnavailable({
    super.key,
    required this.message,
    required this.onManualEntry,
  });

  final String message;
  final VoidCallback onManualEntry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.no_photography_outlined,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: Spacing.md),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: Spacing.sm),
              TextButton(
                onPressed: onManualEntry,
                child: const Text(QrScannerView.manualEntryLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
