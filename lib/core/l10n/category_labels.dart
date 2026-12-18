import 'app_strings.dart';
import 'screens_strings.dart' as keys;

/// The categories the app seeds itself carry a fixed id, so their name can
/// follow the interface language. A category the user created has an id this
/// map does not know, and keeps exactly the name they typed.
const Map<String, String> _seededCategoryKeys = {
  'cat-food': keys.S.catFood,
  'cat-transport': keys.S.catTransport,
  'cat-bills': keys.S.catBills,
  'cat-shopping': keys.S.catShopping,
  'cat-health': keys.S.catHealth,
  'cat-education': keys.S.catEducation,
  'cat-home': keys.S.catHome,
  'cat-other-expense': keys.S.catOtherExpense,
  'cat-salary': keys.S.catSalary,
  'cat-freelance': keys.S.catFreelance,
  'cat-gift': keys.S.catGift,
  'cat-other-income': keys.S.catOtherIncome,
};

/// A category name in the current language: translated for a seeded category,
/// the stored name for one the user made.
String categoryLabel({
  required String id,
  required String storedName,
  required AppStrings strings,
}) {
  final key = _seededCategoryKeys[id];
  if (key == null) return storedName;
  return strings.t(key);
}
