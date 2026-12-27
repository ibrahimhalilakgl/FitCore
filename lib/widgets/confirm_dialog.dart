// P-1.5 – Onay penceresi
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/spacing.dart';
import 'app_text_field.dart';

/// Geri alınamayan işlemlerden önce gösterilen onay penceresi: başlık,
/// açıklama, "Vazgeç" ve işlem düğmesi. İşlem düğmesinde ne olacağı yazar
/// ("Üyeliği iptal et"); "Evet" ya da "Tamam" yazmaz (docs/05, Bölüm 9).
class ConfirmDialog extends StatefulWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.isDestructive = false,
    this.reasonLabel,
    this.reasonValidator,
  });

  final String title;
  final String message;
  final String confirmLabel;

  /// true ise işlem düğmesi hata rengiyle gösterilir (iptal, askıya alma).
  final bool isDestructive;

  /// Verilirse pencerede neden alanı gösterilir (ret, iptal).
  final String? reasonLabel;
  final String? Function(String?)? reasonValidator;

  /// Onay ister. Kullanıcı işlem düğmesine basarsa true döner.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        isDestructive: isDestructive,
      ),
    );
    return result == true;
  }

  /// Neden yazdırarak onay ister. Onaylanırsa yazılan nedeni, vazgeçilirse
  /// null döndürür.
  static Future<String?> showWithReason(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required String reasonLabel,
    required String? Function(String?) reasonValidator,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        isDestructive: isDestructive,
        reasonLabel: reasonLabel,
        reasonValidator: reasonValidator,
      ),
    );
    return result is String ? result : null;
  }

  @override
  State<ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<ConfirmDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _reason = TextEditingController();

  bool get _asksReason => widget.reasonLabel != null;

  void _confirm() {
    if (!_asksReason) {
      Navigator.of(context).pop(true);
      return;
    }
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_reason.text.trim());
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.message),
              if (_asksReason) ...[
                const SizedBox(height: Spacing.lg),
                AppTextField(
                  label: widget.reasonLabel!,
                  controller: _reason,
                  validator: widget.reasonValidator,
                  maxLines: 3,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _confirm,
          style: widget.isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
