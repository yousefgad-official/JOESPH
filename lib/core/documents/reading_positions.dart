import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Where the reader left off in each PDF, and the pages the user bookmarked.
///
/// One small JSON file in the app's own support folder: no server, no database
/// migration, and it survives the app being killed mid-read.
class ReadingPositions {
  ReadingPositions(this.file);

  final File file;

  static Future<ReadingPositions> open() async {
    final directory = await getApplicationSupportDirectory();
    return ReadingPositions(
      File('${directory.path}/reading_positions.json'),
    );
  }

  Future<Map<String, dynamic>> _all() async {
    try {
      if (!await file.exists()) return <String, dynamic>{};
      final text = await file.readAsString();
      if (text.trim().isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
      return <String, dynamic>{};
    } catch (_) {
      // A corrupt file is not worth a crash: the reader starts from page 1.
      return <String, dynamic>{};
    }
  }

  Future<void> _write(Map<String, dynamic> all) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(all), flush: true);
  }

  Future<int> pageOf(String path) async {
    final entry = (await _all())[path];
    if (entry is Map && entry['page'] is int) {
      final page = entry['page'] as int;
      return page < 1 ? 1 : page;
    }
    return 1;
  }

  Future<void> setPage(String path, int page) async {
    final all = await _all();
    final entry = all[path] is Map<String, dynamic>
        ? Map<String, dynamic>.from(all[path] as Map)
        : <String, dynamic>{};
    entry['page'] = page < 1 ? 1 : page;
    all[path] = entry;
    await _write(all);
  }

  Future<List<int>> bookmarksOf(String path) async {
    final entry = (await _all())[path];
    if (entry is Map && entry['bookmarks'] is List) {
      return [
        for (final value in entry['bookmarks'] as List)
          if (value is int) value,
      ]..sort();
    }
    return <int>[];
  }

  /// Adds the page to the bookmarks, or takes it off. Returns whether the page
  /// is bookmarked afterwards.
  Future<bool> toggleBookmark(String path, int page) async {
    final all = await _all();
    final entry = all[path] is Map<String, dynamic>
        ? Map<String, dynamic>.from(all[path] as Map)
        : <String, dynamic>{};
    final bookmarks = <int>{
      for (final value in (entry['bookmarks'] as List? ?? const []))
        if (value is int) value,
    };
    final added = bookmarks.add(page);
    if (!added) bookmarks.remove(page);
    entry['bookmarks'] = bookmarks.toList()..sort();
    all[path] = entry;
    await _write(all);
    return added;
  }
}
