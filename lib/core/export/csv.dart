/// Formats one RFC 4180 CSV cell and prevents spreadsheet formula execution.
///
/// User-controlled text that begins with a formula marker (even after leading
/// whitespace) is prefixed with an apostrophe before CSV quoting.
String csvCell(String value) {
  final formulaLike = RegExp(r'^[\s\uFEFF]*[=+\-@]').hasMatch(value);
  final safe = formulaLike ? "'$value" : value;
  final needsQuotes =
      safe.contains(',') ||
      safe.contains('"') ||
      safe.contains('\r') ||
      safe.contains('\n') ||
      safe.startsWith(' ') ||
      safe.endsWith(' ');
  if (!needsQuotes) return safe;
  return '"${safe.replaceAll('"', '""')}"';
}
