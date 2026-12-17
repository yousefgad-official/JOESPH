import 'package:material_ui/material_ui.dart';

/// Categories store their colour as "#RRGGBB".
Color colorFromHex(String hex, {Color fallback = const Color(0xFFD9A441)}) {
  var value = hex.trim();
  if (value.startsWith('#')) value = value.substring(1);
  if (value.length == 6) value = 'FF$value';
  final parsed = int.tryParse(value, radix: 16);
  if (parsed == null) return fallback;
  return Color(parsed);
}
