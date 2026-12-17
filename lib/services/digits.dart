import 'package:flutter/services.dart';

/// Turns Arabic-Indic and Persian digits into 0-9.
String toWesternDigits(String text) => text.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
  final code = match[0]!.codeUnitAt(0);
  return '${code >= 0x06F0 ? code - 0x06F0 : code - 0x0660}';
});

/// Converts the digits while the user is typing.
class WesternDigitsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: toWesternDigits(newValue.text));
}
