// P-4.1 – İşlem sonucunu bildiren kısa mesajlar (docs/05, Bölüm 9)
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/errors/app_failure.dart';

/// İşlem başarılı olduğunda ekranın altında kısa bilgi mesajı gösterir.
void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// İşlem başarısız olduğunda hatanın Türkçe mesajını gösterir. Hata her zaman
/// bir [AppFailure]'dır; ekranlar Firebase hata kodlarını bilmez.
void showAppFailure(BuildContext context, Object error) {
  showAppMessage(
    context,
    error is AppFailure ? error.message : AppStrings.errorUnknown,
  );
}
