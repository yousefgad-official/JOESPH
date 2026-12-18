import 'package:material_ui/material_ui.dart';

import '../core/l10n/keys.dart';
import '../core/l10n/screens_strings.dart';

/// The eight sections of JOESPH plus the home dashboard and settings.
enum AppSection {
  home,
  tasks,
  finance,
  notes,
  calendar,
  adhkar,
  media,
  documents,
  qr,
  assistant,
  agent,
  search,
  health,
  settings,
}

extension AppSectionX on AppSection {
  String get labelKey => switch (this) {
    AppSection.home => L.home,
    AppSection.tasks => S.tasksTitle,
    AppSection.finance => L.finance,
    AppSection.notes => L.notesTasks,
    AppSection.calendar => L.calendar,
    AppSection.adhkar => L.adhkar,
    AppSection.media => L.media,
    AppSection.documents => L.documents,
    AppSection.qr => L.qr,
    AppSection.assistant => L.assistant,
    AppSection.agent => S.agentTitle,
    AppSection.search => S.searchTitle,
    AppSection.health => L.health,
    AppSection.settings => L.settings,
  };

  IconData get icon => switch (this) {
    AppSection.home => Icons.home_outlined,
    AppSection.tasks => Icons.check_circle_outline_rounded,
    AppSection.finance => Icons.account_balance_wallet_outlined,
    AppSection.notes => Icons.edit_note_outlined,
    AppSection.calendar => Icons.calendar_month_outlined,
    AppSection.adhkar => Icons.mosque_outlined,
    AppSection.media => Icons.play_circle_outline,
    AppSection.documents => Icons.description_outlined,
    AppSection.qr => Icons.qr_code_scanner_outlined,
    AppSection.assistant => Icons.smart_toy_outlined,
    AppSection.agent => Icons.hub_outlined,
    AppSection.search => Icons.search_rounded,
    AppSection.health => Icons.medication_outlined,
    AppSection.settings => Icons.settings_outlined,
  };

  IconData get selectedIcon => switch (this) {
    AppSection.home => Icons.home,
    AppSection.tasks => Icons.check_circle_rounded,
    AppSection.finance => Icons.account_balance_wallet,
    AppSection.notes => Icons.edit_note,
    AppSection.calendar => Icons.calendar_month,
    AppSection.adhkar => Icons.mosque,
    AppSection.media => Icons.play_circle,
    AppSection.documents => Icons.description,
    AppSection.qr => Icons.qr_code_scanner,
    AppSection.assistant => Icons.smart_toy,
    AppSection.agent => Icons.hub_rounded,
    AppSection.search => Icons.search_rounded,
    AppSection.health => Icons.medication,
    AppSection.settings => Icons.settings,
  };
}
