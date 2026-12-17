import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/models/dashboard_layout.dart';

/// Remembers how the user arranged the home screen.
///
/// One small JSON file next to the reading positions, so a broken file costs
/// the arrangement and nothing else.
class DashboardLayoutStore {
  DashboardLayoutStore(this.file);

  final File file;

  static Future<DashboardLayoutStore> open() async {
    final directory = await getApplicationSupportDirectory();
    return DashboardLayoutStore(File('${directory.path}/dashboard.json'));
  }

  Future<DashboardLayout> read() async {
    try {
      if (!await file.exists()) return DashboardLayout.defaults;
      final text = await file.readAsString();
      if (text.trim().isEmpty) return DashboardLayout.defaults;
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return DashboardLayout.fromJson(decoded);
      return DashboardLayout.defaults;
    } catch (_) {
      return DashboardLayout.defaults;
    }
  }

  Future<void> write(DashboardLayout layout) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(layout.toJson()), flush: true);
  }
}
