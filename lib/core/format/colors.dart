import 'package:material_ui/material_ui.dart';

import '../brand/brand.dart';

/// Categories store their colour as "#RRGGBB". A value that will not parse
/// falls back to the brand, not to the gold the app used before the identity
/// moved to cobalt.
Color colorFromHex(String hex, {Color fallback = Brand.cobalt}) {
  var value = hex.trim();
  if (value.startsWith('#')) value = value.substring(1);
  if (value.length == 6) value = 'FF$value';
  final parsed = int.tryParse(value, radix: 16);
  if (parsed == null) return fallback;
  return Color(parsed);
}
