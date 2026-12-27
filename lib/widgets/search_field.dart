// P-1.5 – Gecikmeli arama alanı
import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Arama alanı. Her tuşta sorgu göndermemek için [onChanged], yazma
/// durduktan [delay] kadar sonra çağrılır.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.delay = const Duration(milliseconds: 400),
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final Duration delay;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final TextEditingController _controller = TextEditingController();
  Timer? _timer;

  void _onTextChanged(String text) {
    _timer?.cancel();
    _timer = Timer(widget.delay, () => widget.onChanged(text.trim()));
    setState(() {});
  }

  void _clear() {
    _timer?.cancel();
    _controller.clear();
    widget.onChanged('');
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _onTextChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: _clear,
                icon: const Icon(Icons.close),
                tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
              ),
      ),
    );
  }
}
