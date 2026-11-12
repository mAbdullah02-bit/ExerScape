import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';

/// Labelled decimal input with a unit suffix (kg, cm, lb, ft...).
class NumberField extends StatelessWidget {
  final String label;
  final String unit;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final bool decimal;
  final String? hint;
  final bool autofocus;

  const NumberField({
    super.key,
    required this.label,
    required this.unit,
    required this.controller,
    this.onChanged,
    this.validator,
    this.decimal = true,
    this.hint,
    this.autofocus = false,
  });

  /// Parses user input ("72,5" or "72.5"); null if empty / invalid.
  static double? parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  /// Formats a number for an input field without trailing ".0".
  static String format(double v, {int decimals = 1}) {
    final s = v.toStringAsFixed(decimals);
    return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.fieldLabel),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          inputFormatters: [
            FilteringTextInputFormatter.allow(decimal
                ? RegExp(r'^\d{0,4}([.,]\d{0,2})?')
                : RegExp(r'^\d{0,4}')),
          ],
          onChanged: onChanged,
          validator: validator,
          style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            suffixText: unit,
            suffixStyle: const TextStyle(color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}
