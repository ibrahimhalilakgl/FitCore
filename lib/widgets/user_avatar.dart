// P-1.5 – Ad baş harflerinden avatar
import 'package:material_ui/material_ui.dart';

/// Ad baş harflerinden oluşan yuvarlak avatar. Görsel yükleme kapsam dışı
/// olduğu için profil fotoğrafı yerine bu kullanılır (docs/03, K-07).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  /// "ibrahim halil akgül" → "İA". Türkçedeki i/İ ve ı/I ayrımını korur.
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((word) => word.isEmpty);
    if (words.isEmpty) return '?';
    final first = _upper(words.first.characters.first);
    if (words.length == 1) return first;
    return first + _upper(words.last.characters.first);
  }

  static String _upper(String letter) {
    if (letter == 'i') return 'İ';
    if (letter == 'ı') return 'I';
    return letter.toUpperCase();
  }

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
