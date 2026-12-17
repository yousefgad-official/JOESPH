import 'package:material_ui/material_ui.dart';

import '../core/l10n/keys.dart';

/// The eight sections of JOESPH plus the home dashboard and settings.
enum AppSection {
  home,
  finance,
  notes,
  calendar,
  adhkar,
  media,
  documents,
  qr,
  assistant,
  health,
  settings,
}

extension AppSectionX on AppSection {
  String get labelKey => switch (this) {
    AppSection.home => L.home,
    AppSection.finance => L.finance,
    AppSection.notes => L.notesTasks,
    AppSection.calendar => L.calendar,
    AppSection.adhkar => L.adhkar,
    AppSection.media => L.media,
    AppSection.documents => L.documents,
    AppSection.qr => L.qr,
    AppSection.assistant => L.assistant,
    AppSection.health => L.health,
    AppSection.settings => L.settings,
  };

  IconData get icon => switch (this) {
    AppSection.home => Icons.dashboard_outlined,
    AppSection.finance => Icons.account_balance_wallet_outlined,
    AppSection.notes => Icons.edit_note_outlined,
    AppSection.calendar => Icons.calendar_month_outlined,
    AppSection.adhkar => Icons.mosque_outlined,
    AppSection.media => Icons.play_circle_outline,
    AppSection.documents => Icons.description_outlined,
    AppSection.qr => Icons.qr_code_scanner_outlined,
    AppSection.assistant => Icons.smart_toy_outlined,
    AppSection.health => Icons.medication_outlined,
    AppSection.settings => Icons.settings_outlined,
  };

  IconData get selectedIcon => switch (this) {
    AppSection.home => Icons.dashboard,
    AppSection.finance => Icons.account_balance_wallet,
    AppSection.notes => Icons.edit_note,
    AppSection.calendar => Icons.calendar_month,
    AppSection.adhkar => Icons.mosque,
    AppSection.media => Icons.play_circle,
    AppSection.documents => Icons.description,
    AppSection.qr => Icons.qr_code_scanner,
    AppSection.assistant => Icons.smart_toy,
    AppSection.health => Icons.medication,
    AppSection.settings => Icons.settings,
  };

  /// Which delivery phase finishes this section. Used by the honest
  /// "coming in phase" screen instead of a fake, empty feature.
  int get phase => switch (this) {
    AppSection.home || AppSection.finance || AppSection.settings => 1,
    AppSection.notes => 2,
    AppSection.calendar => 2,
    AppSection.adhkar || AppSection.media => 3,
    AppSection.documents || AppSection.qr => 4,
    AppSection.assistant => 5,
    AppSection.health => 6,
  };
}
