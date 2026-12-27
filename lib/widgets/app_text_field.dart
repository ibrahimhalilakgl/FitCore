// P-1.5 – Etiketli, doğrulamalı metin alanı
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';

/// Formlardaki metin alanı. Her alanın etiketi vardır; zorunlu olmayan
/// alanın etiketine "(isteğe bağlı)" eklenir. Hata mesajı alanın altında
/// gösterilir (NFR-03).
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.isOptional = false,
    this.obscureText = false,
    this.enabled = true,
    this.maxLines = 1,
    this.maxLength,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;

  /// Genellikle `Validators` sınıfındaki bir metot.
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  /// Alan türüne uygun klavye (e-posta, sayı, telefon).
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final String? hintText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool isOptional;
  final bool obscureText;
  final bool enabled;
  final int maxLines;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      autofillHints: autofillHints,
      obscureText: obscureText,
      enabled: enabled,
      maxLines: obscureText ? 1 : maxLines,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: isOptional ? '$label ${AppStrings.optionalSuffix}' : label,
        hintText: hintText,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
      ),
    );
  }
}
