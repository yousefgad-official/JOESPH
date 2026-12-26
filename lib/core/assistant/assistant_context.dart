import '../../features/agent/agent_page.dart' show AgentPermission;

/// What the assistant is allowed to know, built from the switches on the
/// permissions tab.
///
/// The switches used to be decoration: they were stored, drawn, and read by
/// nothing, so turning one off changed nothing. Every line here exists only
/// when its permission is on, which is what makes the switch a real one.
String assistantSystemPrompt({
  required Set<AgentPermission> permissions,
  required bool isArabic,
  String currency = 'EGP',
  int? totalBalanceMinor,
  int? monthIncomeMinor,
  int? monthSpentMinor,
  List<String> todayTasks = const [],
  String? ownerName,
}) {
  final lines = <String>[];

  lines.add(
    isArabic
        ? 'أنت مساعد داخل تطبيق JOESPH لإدارة الحياة الشخصية. أجب بإيجاز وبالعربية، '
              'وبالأرقام اللي عندك فقط. متخترعش رقم أو معلومة مش موجودة.'
        : 'You are the assistant inside JOESPH, a personal life management app. '
              'Answer briefly, use only the figures given here, and never invent one.',
  );

  if (ownerName != null && ownerName.trim().isNotEmpty) {
    lines.add(
      isArabic
          ? 'صاحب التطبيق: ${ownerName.trim()}.'
          : 'Owner: ${ownerName.trim()}.',
    );
  }

  if (permissions.contains(AgentPermission.finance)) {
    final money = <String>[];
    if (totalBalanceMinor != null) {
      money.add(_amount(totalBalanceMinor, currency));
    }
    if (monthIncomeMinor != null) {
      money.add(
        '${isArabic ? 'دخل الشهر' : 'income this month'}: ${_amount(monthIncomeMinor, currency)}',
      );
    }
    if (monthSpentMinor != null) {
      money.add(
        '${isArabic ? 'مصروف الشهر' : 'spent this month'}: ${_amount(monthSpentMinor, currency)}',
      );
    }
    if (money.isNotEmpty) {
      lines.add(
        isArabic
            ? 'بيانات مالية مسموح لك بها: ${money.join('، ')}.'
            : 'Finance you may use: ${money.join(', ')}.',
      );
    }
  }

  if (permissions.contains(AgentPermission.tasks)) {
    if (todayTasks.isEmpty) {
      lines.add(isArabic ? 'مفيش مهام مفتوحة النهاردة.' : 'No open tasks today.');
    } else {
      final shown = todayTasks.take(8).join('، ');
      lines.add(isArabic ? 'مهام النهاردة: $shown.' : "Today's tasks: $shown.");
    }
  }

  if (permissions.contains(AgentPermission.memory)) {
    lines.add(
      isArabic
          ? 'مسموح لك تفتكر سياق المحادثة دي بس. مفيش ذاكرة دائمة عن المستخدم '
                'محفوظة، ومتقولش إنك فاكر حاجة من برّه المحادثة.'
          : 'You may remember this conversation only. There is no stored memory of '
                'the user; do not claim to remember anything outside it.',
    );
  }

  if (!permissions.contains(AgentPermission.notify)) {
    lines.add(
      isArabic
          ? 'مش مسموح لك تعمل تذكير أو تنبيه؛ لو محتاج، قول للمستخدم يعمله من التطبيق.'
          : 'You may not create reminders or notifications; tell the user to add '
                'them in the app instead.',
    );
  } else {
    lines.add(
      isArabic
          ? 'التذكيرات بتتعمل من التطبيق نفسه؛ اقترح الوقت والمحتوى والمستخدم يضيفه.'
          : 'Reminders are created in the app itself: suggest the time and the '
                'wording, and the user adds it.',
    );
  }

  return lines.join('\n');
}

String _amount(int minor, String currency) {
  final major = minor / 100;
  final text = major == major.roundToDouble()
      ? major.toStringAsFixed(0)
      : major.toStringAsFixed(2);
  return '$text $currency';
}
