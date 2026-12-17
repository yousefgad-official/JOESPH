import '../../core/l10n/keys.dart';
import '../../domain/models/adhkar.dart';

/// A starter collection of well-known adhkar.
///
/// Deliberate limits, so nothing is invented here: the texts are the widely
/// reported wordings, the references name the collection they are reported from
/// without quoting a number that could be wrong, and no virtue or grading is
/// claimed. The screen shows this notice to the user, and the collection still
/// needs a qualified editor to review it before release.
class AdhkarLibrary {
  const AdhkarLibrary._();

  static const String reviewNoticeKey = 'adhkarReviewNotice';

  static const List<AdhkarGroup> groups = [
    AdhkarGroup(
      id: 'morning',
      titleKey: L.groupMorning,
      items: [
        Dhikr(
          id: 'm-ayat-kursi',
          text:
              'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
          repeat: 1,
          source: 'القرآن الكريم، سورة البقرة 255',
        ),
        Dhikr(
          id: 'm-asbahna',
          text:
              'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
          repeat: 1,
          source: 'رواه مسلم',
        ),
        Dhikr(
          id: 'm-bika-asbahna',
          text:
              'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ',
          repeat: 1,
          source: 'رواه الترمذي',
        ),
        Dhikr(
          id: 'm-subhan-allah-wa-bihamdih',
          text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
          repeat: 100,
          source: 'رواه مسلم',
        ),
        Dhikr(
          id: 'm-bismillah-alladhi',
          text:
              'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ، وَهُوَ السَّمِيعُ الْعَلِيمُ',
          repeat: 3,
          source: 'رواه أبو داود والترمذي',
        ),
        Dhikr(
          id: 'm-raditu',
          text:
              'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا',
          repeat: 3,
          source: 'رواه أبو داود',
        ),
      ],
    ),
    AdhkarGroup(
      id: 'evening',
      titleKey: L.groupEvening,
      items: [
        Dhikr(
          id: 'e-ayat-kursi',
          text:
              'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
          repeat: 1,
          source: 'القرآن الكريم، سورة البقرة 255',
        ),
        Dhikr(
          id: 'e-amsayna',
          text:
              'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
          repeat: 1,
          source: 'رواه مسلم',
        ),
        Dhikr(
          id: 'e-bika-amsayna',
          text:
              'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ',
          repeat: 1,
          source: 'رواه الترمذي',
        ),
        Dhikr(
          id: 'e-muawwidhat',
          text:
              'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
          repeat: 3,
          source: 'رواه أبو داود والترمذي',
        ),
        Dhikr(
          id: 'e-astaghfirullah',
          text: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
          repeat: 100,
          source: 'متفق عليه',
        ),
      ],
    ),
    AdhkarGroup(
      id: 'prayer',
      titleKey: L.groupAfterPrayer,
      items: [
        Dhikr(
          id: 'p-astaghfirullah',
          text: 'أَسْتَغْفِرُ اللَّهَ',
          repeat: 3,
          source: 'رواه مسلم',
        ),
        Dhikr(
          id: 'p-anta-as-salam',
          text:
              'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
          repeat: 1,
          source: 'رواه مسلم',
        ),
        Dhikr(
          id: 'p-subhan-allah',
          text: 'سُبْحَانَ اللَّهِ',
          repeat: 33,
          source: 'رواه مسلم',
        ),
        Dhikr(
          id: 'p-alhamdulillah',
          text: 'الْحَمْدُ لِلَّهِ',
          repeat: 33,
          source: 'رواه مسلم',
        ),
        Dhikr(
          id: 'p-allahu-akbar',
          text: 'اللَّهُ أَكْبَرُ',
          repeat: 34,
          source: 'رواه مسلم',
        ),
      ],
    ),
    AdhkarGroup(
      id: 'sleep',
      titleKey: L.groupSleep,
      items: [
        Dhikr(
          id: 's-bismika',
          text: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
          repeat: 1,
          source: 'رواه البخاري',
        ),
        Dhikr(
          id: 's-ayat-kursi',
          text:
              'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
          repeat: 1,
          source: 'رواه البخاري',
        ),
        Dhikr(
          id: 's-tasbeeh',
          text: 'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَاللَّهُ أَكْبَرُ',
          repeat: 33,
          source: 'متفق عليه',
        ),
        Dhikr(
          id: 's-qini-adhabak',
          text: 'اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ',
          repeat: 3,
          source: 'رواه أبو داود',
        ),
      ],
    ),
    AdhkarGroup(
      id: 'waking',
      titleKey: L.groupWaking,
      items: [
        Dhikr(
          id: 'w-alhamdulillah',
          text: 'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ',
          repeat: 1,
          source: 'رواه البخاري',
        ),
      ],
    ),
  ];

  static Dhikr? byId(String id) {
    for (final group in groups) {
      for (final item in group.items) {
        if (item.id == id) return item;
      }
    }
    return null;
  }

  static List<Dhikr> get all => [
    for (final group in groups) ...group.items,
  ];
}
