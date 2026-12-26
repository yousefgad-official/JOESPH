import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/adhkar.dart';

/// The adhkar the app ships, as the book states them.
///
/// The text, the repeat count and the reference of every item come from
/// «حصن المسلم» by سعيد بن علي بن وهف القحطاني, taken from the book's own Word
/// file and bundled as an asset: nothing here is retyped by hand, so a
/// correction happens once, in the JSON, and reaches every screen. The
/// reference of each dhikr is the footnote the book itself prints under it.
class AdhkarLibrary {
  const AdhkarLibrary._();

  /// Shown on the screen, because a reader has to know where the words came
  /// from and who compiled them.
  static const String attribution = 'حصن المسلم — سعيد بن علي بن وهف القحطاني';

  static const String assetPath = 'assets/adhkar/hisn_almuslim.json';

  /// A second, separate section: adhkar from outside the book, each with its
  /// report number, its grade and who graded it. The book's chapters are not
  /// mixed with them.
  static const String extraAssetPath = 'assets/adhkar/extra_adhkar.json';

  /// The chapters read every day, in the order a day meets them. They stay at
  /// the top of the list; the rest follow in the book's own order.
  static const List<int> dailyChapterIds = <int>[
    morningEveningChapterId,
    25,
    1,
    28,
  ];

  /// The book's chapter «أذكار الصباح والمساء»: one chapter of texts read twice
  /// a day, shown as two sessions so each reading has its own counters.
  static const int morningEveningChapterId = 27;

  static Future<List<AdhkarChapter>> load(AssetBundle bundle) async {
    final book = parse(await bundle.loadString(assetPath));
    final extra = parseExtra(await bundle.loadString(extraAssetPath));
    return [...book, ...extra];
  }

  /// The extra section, read the same way and kept after the book.
  static List<AdhkarChapter> parseExtra(String raw) {
    final data = json.decode(raw) as Map<String, dynamic>;
    return [
      for (final chapter in data['chapters'] as List<dynamic>)
        AdhkarChapter.fromJson(chapter as Map<String, dynamic>),
    ];
  }

  /// The same content from the JSON text, so a test can read the file the app
  /// ships and drive the screens without waiting on an asset load.
  static List<AdhkarChapter> parse(String raw) {
    final data = json.decode(raw) as Map<String, dynamic>;
    final chapters = <AdhkarChapter>[
      for (final chapter in data['chapters'] as List<dynamic>)
        AdhkarChapter.fromJson(chapter as Map<String, dynamic>),
    ];
    return order(chapters);
  }

  /// The daily chapters first, then everything else in the book's order.
  static List<AdhkarChapter> order(List<AdhkarChapter> chapters) {
    final daily = <AdhkarChapter>[
      for (final id in dailyChapterIds)
        ...chapters.where((chapter) => chapter.id == id),
    ];
    final rest = chapters
        .where((chapter) => !dailyChapterIds.contains(chapter.id))
        .toList();
    return [...daily, ...rest];
  }
}

class AdhkarChapter {
  const AdhkarChapter({
    required this.id,
    required this.title,
    required this.items,
  });

  factory AdhkarChapter.fromJson(Map<String, dynamic> json) => AdhkarChapter(
    id: json['id'] as int,
    title: (json['title'] as String).trim(),
    items: [
      for (final item in json['items'] as List<dynamic>)
        Dhikr(
          id: (item as Map<String, dynamic>)['id'] as String,
          text: item['text'] as String,
          repeat: (item['repeat'] as num).toInt(),
          // The book prints the takhrij in a footnote at the end of the
          // dhikr; the file carries it per item, already resolved.
          source: (item['footnote'] as String? ?? '').trim(),
          grade: (item['grade'] as String? ?? '').trim(),
          grader: (item['grader'] as String? ?? '').trim() == '—'
              ? ''
              : (item['grader'] as String? ?? '').trim(),
        ),
    ],
  );

  final int id;
  final String title;
  final List<Dhikr> items;

  bool get isDaily => AdhkarLibrary.dailyChapterIds.contains(id);
}

final adhkarLibraryProvider = FutureProvider<List<AdhkarChapter>>(
  (ref) => AdhkarLibrary.load(rootBundle),
);
