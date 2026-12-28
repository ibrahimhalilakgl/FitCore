// P-1.5 – Ad baş harflerinden avatar
import 'package:material_ui/material_ui.dart';

import '../core/utils/formatters.dart';

/// Ad baş harflerinden oluşan yuvarlak avatar. Görsel yükleme kapsam dışı
/// olduğu için profil fotoğrafı yerine bu kullanılır (docs/03, K-07).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  /// Ad ve soyadın baş harfleri; hesap `Formatters.initials` içindedir.
  static String initialsOf(String name) => Formatters.initials(name);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      child: Text(
        initialsOf(name),
        style: TextStyle(fontSize: radius * 0.8, fontWeight: FontWeight.w600),
      ),
    );
  }
}
