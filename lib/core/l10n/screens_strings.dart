/// Keys and strings for the screens rebuilt on the v2 design system.
///
/// Kept beside [AppStrings] rather than inside it so the redesign adds words
/// without rewriting the map the rest of the app already uses. [AppStrings.t]
/// reads both, and the parity test still sees one merged key set per language.
class S {
  const S._();

  // Shell and create sheet.
  static const addSheetTitle = 'addSheetTitle';
  static const addSheetSubtitle = 'addSheetSubtitle';
  static const addTask = 'addTask';
  static const addExpense = 'addExpense';
  static const addIncome = 'addIncome';
  static const addEvent = 'addEvent';
  static const addNote = 'addNote';
  static const addTransfer = 'addTransfer';
  static const moreTitle = 'moreTitle';

  // Greeting.
  static const greetingMorning = 'greetingMorning';
  static const greetingAfternoon = 'greetingAfternoon';
  static const greetingEvening = 'greetingEvening';

  // Dashboard.
  static const dashProgress = 'dashProgress';
  static const dashTasksDone = 'dashTasksDone';
  static const dashEvents = 'dashEvents';
  static const dashHabits = 'dashHabits';
  // Names of the categories the app seeds itself. A category the user creates
  // keeps the name they typed; these follow the interface language.
  static const setApiKey = 'setApiKey';
  static const apiKeyNone = 'apiKeyNone';
  static const apiKeyNoneBody = 'apiKeyNoneBody';
  static const apiKeyStoredBody = 'apiKeyStoredBody';
  static const apiKeySet = 'apiKeySet';
  static const apiKeyChange = 'apiKeyChange';
  static const apiKeyClear = 'apiKeyClear';
  static const apiKeyClearTitle = 'apiKeyClearTitle';
  static const apiKeyClearBody = 'apiKeyClearBody';
  static const apiKeyBuiltIn = 'apiKeyBuiltIn';
  static const apiKeyBuiltInBody = 'apiKeyBuiltInBody';
  static const apiKeyOwnWins = 'apiKeyOwnWins';
  static const apiKeyClearToBuiltIn = 'apiKeyClearToBuiltIn';
  static const apiKeyField = 'apiKeyField';
  static const apiKeyPrivacy = 'apiKeyPrivacy';
  static const categoriesTitle = 'categoriesTitle';
  static const categoryNew = 'categoryNew';
  static const categoryEdit = 'categoryEdit';
  static const categoryName = 'categoryName';
  static const categoryExpenses = 'categoryExpenses';
  static const categoryIncomes = 'categoryIncomes';
  static const categoryNone = 'categoryNone';
  static const categoryDeleteTitle = 'categoryDeleteTitle';
  static const categoryDeleteBody = 'categoryDeleteBody';
  static const categoryMoveTitle = 'categoryMoveTitle';
  static const categoryMoveBody = 'categoryMoveBody';
  static const categoryUncategorised = 'categoryUncategorised';
  static const categoriesOpen = 'categoriesOpen';
  static const categoryManageBody = 'categoryManageBody';
  static const catFood = 'catFood';
  static const dashBalanceOpening = 'dashBalanceOpening';
  static const navChat = 'navChat';
  static const navTools = 'navTools';
  static const setSubtitle = 'setSubtitle';
  static const setAccount = 'setAccount';
  static const setAgentPerms = 'setAgentPerms';
  static const setNotifications = 'setNotifications';
  static const notificationPermissionTitle = 'notificationPermissionTitle';
  static const notificationPermissionBody = 'notificationPermissionBody';
  static const notificationPermissionEnabled = 'notificationPermissionEnabled';
  static const notificationPermissionDisabled =
      'notificationPermissionDisabled';
  static const notificationPermissionEnable = 'notificationPermissionEnable';
  static const notificationPermissionLater = 'notificationPermissionLater';
  static const notificationPermissionSettings =
      'notificationPermissionSettings';
  static const setLanguage = 'setLanguage';
  static const setAppearance = 'setAppearance';
  static const setSecurity = 'setSecurity';
  static const setStorage = 'setStorage';
  static const setAbout = 'setAbout';
  static const searchTitle = 'searchTitle';
  static const searchSubtitle = 'searchSubtitle';
  static const searchHint = 'searchHint';
  static const searchFieldLabel = 'searchFieldLabel';
  static const searchStart = 'searchStart';
  static const searchStartBody = 'searchStartBody';
  static const searchResults = 'searchResults';
  static const searchOpen = 'searchOpen';
  static const searchNothing = 'searchNothing';
  static const searchNothingBody = 'searchNothingBody';
  static const searchUnavailable = 'searchUnavailable';
  static const searchUntitled = 'searchUntitled';
  static const searchNotes = 'searchNotes';
  static const searchMoney = 'searchMoney';
  static const searchChats = 'searchChats';
  static const searchDocuments = 'searchDocuments';
  static const searchMedications = 'searchMedications';
  static const searchMedication = 'searchMedication';
  static const agentTitle = 'agentTitle';
  static const agentSubtitle = 'agentSubtitle';
  static const agentRunning = 'agentRunning';
  static const mediaPlayFailed = 'mediaPlayFailed';
  static const actionFailed = 'actionFailed';
  static const agentDoneToday = 'agentDoneToday';
  static const agentPermissions = 'agentPermissions';
  static const agentPermissionsNote = 'agentPermissionsNote';
  static const agentActivity = 'agentActivity';
  static const agentActivityEmpty = 'agentActivityEmpty';
  static const agentActivityEmptyBody = 'agentActivityEmptyBody';
  static const agentNothingRunning = 'agentNothingRunning';
  static const agentNothingRunningBody = 'agentNothingRunningBody';
  static const agentNoDue = 'agentNoDue';
  static const agentOpenTasks = 'agentOpenTasks';
  static const agentOn = 'agentOn';
  static const agentOff = 'agentOff';
  static const agentPermFinance = 'agentPermFinance';
  static const agentPermFinanceNote = 'agentPermFinanceNote';
  static const agentPermTasks = 'agentPermTasks';
  static const agentPermTasksNote = 'agentPermTasksNote';
  static const agentPermMemory = 'agentPermMemory';
  static const agentPermMemoryNote = 'agentPermMemoryNote';
  static const agentPermNotify = 'agentPermNotify';
  static const agentPermNotifyNote = 'agentPermNotifyNote';
  static const catTransport = 'catTransport';
  static const catBills = 'catBills';
  static const catShopping = 'catShopping';
  static const catHealth = 'catHealth';
  static const catEducation = 'catEducation';
  static const catHome = 'catHome';
  static const catOtherExpense = 'catOtherExpense';
  static const catSalary = 'catSalary';
  static const catFreelance = 'catFreelance';
  static const catGift = 'catGift';
  static const catOtherIncome = 'catOtherIncome';
  static const dashOpenTasks = 'dashOpenTasks';
  static const dashTodayTasks = 'dashTodayTasks';
  static const dashTodayEvents = 'dashTodayEvents';
  static const dashBalance = 'dashBalance';
  static const dashSpent = 'dashSpent';
  static const dashIncome = 'dashIncome';
  static const dashBudget = 'dashBudget';
  static const dashBudgetLeft = 'dashBudgetLeft';
  static const dashRecent = 'dashRecent';
  static const dashSeeAll = 'dashSeeAll';
  static const dashNoTasks = 'dashNoTasks';
  static const dashNoEvents = 'dashNoEvents';
  static const dashNoTasksBody = 'dashNoTasksBody';
  static const dashNoEventsBody = 'dashNoEventsBody';
  static const dashAssistant = 'dashAssistant';
  static const dashAssistantBody = 'dashAssistantBody';
  static const dashAssistantAction = 'dashAssistantAction';
  static const dashOf = 'dashOf';
  static const dashStreak = 'dashStreak';
  static const dashStreakDays = 'dashStreakDays';

  // Tasks.
  static const tasksTitle = 'tasksTitle';
  static const tasksFilterAll = 'tasksFilterAll';
  static const tasksFilterToday = 'tasksFilterToday';
  static const tasksFilterOverdue = 'tasksFilterOverdue';
  static const tasksFilterDone = 'tasksFilterDone';
  static const tasksNew = 'tasksNew';
  static const tasksEmptyTitle = 'tasksEmptyTitle';
  static const tasksEmptyBody = 'tasksEmptyBody';
  static const tasksEmptyDoneTitle = 'tasksEmptyDoneTitle';
  static const tasksEmptyDoneBody = 'tasksEmptyDoneBody';
  static const tasksSearch = 'tasksSearch';
  static const tasksSearchHint = 'tasksSearchHint';
  static const tasksNoResults = 'tasksNoResults';
  static const tasksNoResultsBody = 'tasksNoResultsBody';
  static const tasksPriorityHigh = 'tasksPriorityHigh';
  static const tasksPriorityNormal = 'tasksPriorityNormal';
  static const tasksPriorityLow = 'tasksPriorityLow';
  static const tasksOverdue = 'tasksOverdue';
  static const tasksDueToday = 'tasksDueToday';
  static const tasksDueTomorrow = 'tasksDueTomorrow';
  static const tasksCompleted = 'tasksCompleted';
  static const tasksOpen = 'tasksOpen';
  static const tasksUndo = 'tasksUndo';
  static const tasksMarkedDone = 'tasksMarkedDone';

  // Calendar.
  static const calTitle = 'calTitle';
  static const calToday = 'calToday';
  static const calMonth = 'calMonth';
  static const calWeek = 'calWeek';
  static const calDay = 'calDay';
  static const calNoEvents = 'calNoEvents';
  static const calNoEventsBody = 'calNoEventsBody';
  static const calNewEvent = 'calNewEvent';
  static const calEventsOn = 'calEventsOn';
  static const calAllDay = 'calAllDay';
  static const calNow = 'calNow';
  static const calWeekdays = 'calWeekdays';
  static const calThisWeek = 'calThisWeek';
  static const calMoreEvents = 'calMoreEvents';

  // Finance.
  static const finTitle = 'finTitle';
  static const finTotalBalance = 'finTotalBalance';
  static const finIncome = 'finIncome';
  static const finExpense = 'finExpense';
  static const finByCategory = 'finByCategory';
  static const finBudgets = 'finBudgets';
  static const finRecent = 'finRecent';
  static const finNewTxn = 'finNewTxn';
  static const finNoTxn = 'finNoTxn';
  static const finNoTxnBody = 'finNoTxnBody';
  static const finTrend = 'finTrend';
  static const finLeft = 'finLeft';
  static const finOver = 'finOver';
  static const finNoBudget = 'finNoBudget';
  static const finNoBudgetBody = 'finNoBudgetBody';
  static const finAccounts = 'finAccounts';
  static const finHide = 'finHide';
  static const finShow = 'finShow';
  static const finMonthSpent = 'finMonthSpent';
  static const finNet = 'finNet';
  static const finBudgetTitle = 'finBudgetTitle';
  static const finOther = 'finOther';

  // Assistant.
  static const aiTitle = 'aiTitle';
  static const aiEmptyTitle = 'aiEmptyTitle';
  static const aiEmptyBody = 'aiEmptyBody';
  static const aiSetup = 'aiSetup';
  static const aiHint = 'aiHint';
  static const aiSend = 'aiSend';
  static const aiThinking = 'aiThinking';
  static const aiSuggest1 = 'aiSuggest1';
  static const aiSuggest2 = 'aiSuggest2';
  static const aiSuggest3 = 'aiSuggest3';
  static const aiNotConfigured = 'aiNotConfigured';
  static const aiConfigured = 'aiConfigured';
  static const aiClear = 'aiClear';
  static const aiYou = 'aiYou';
  static const aiLocal = 'aiLocal';
  static const aiLocalBody = 'aiLocalBody';
}

const Map<String, String> screensAr = {
  S.addSheetTitle: 'إضافة',
  S.addSheetSubtitle: 'اختار اللي عايز تضيفه',
  S.addTask: 'مهمة',
  S.addExpense: 'مصروف',
  S.addIncome: 'دخل',
  S.addEvent: 'موعد',
  S.addNote: 'ملاحظة',
  S.addTransfer: 'تحويل',
  S.moreTitle: 'كل الأقسام',

  S.greetingMorning: 'صباح الخير',
  S.greetingAfternoon: 'نهارك سعيد',
  S.greetingEvening: 'مساء الخير',

  S.dashProgress: 'تقدّمك النهاردة',
  S.dashTasksDone: 'مهام',
  S.dashEvents: 'مواعيد',
  S.dashHabits: 'عادات',
  S.dashOpenTasks: 'افتح المهام',
  S.dashTodayTasks: 'مهام النهاردة',
  S.dashTodayEvents: 'مواعيد النهاردة',
  S.dashBalance: 'الرصيد',
  S.dashSpent: 'مصروف الشهر',
  S.dashIncome: 'دخل الشهر',
  S.dashBudget: 'الميزانية',
  S.dashBudgetLeft: 'فاضل',
  S.dashRecent: 'آخر الحركات',
  S.dashSeeAll: 'شوف الكل',
  S.setApiKey: 'مفتاح API',
  S.apiKeyNone: 'مفيش مفتاح محفوظ',
  S.apiKeyNoneBody: 'التطبيق شغال من غير مفتاح، والمساعد الذكي مقفول لحد ما تحط مفتاحك. المفتاح بيتحفظ في خزنة الجهاز، مش في قاعدة البيانات ولا في نسخة الاحتياطي.',
  S.apiKeyStoredBody: 'محفوظ في خزنة الجهاز. بيتقرأ من مكان واحد وقت كل طلب، ومش بيظهر كامل تاني.',
  S.apiKeyBuiltIn: 'المفتاح الافتراضي شغال',
  S.apiKeyBuiltInBody: 'التطبيق جاي بمفتاح مبني، والمساعد شغال بيه من غير أي إعداد منك. تقدر تحط مفتاحك بدله في أي وقت، ومفتاحك بياخد الأولوية عليه.',
  S.apiKeyOwnWins: 'مفتاحك هو اللي شغال دلوقتي، وهو أولوية على المفتاح المبني.',
  S.apiKeyClearToBuiltIn: 'لو مسحت مفتاحك، المساعد هيرجع للمفتاح المبني.',
  S.apiKeySet: 'حط المفتاح',
  S.apiKeyChange: 'غيّر',
  S.apiKeyClear: 'امسح',
  S.apiKeyClearTitle: 'تمسح المفتاح؟',
  S.apiKeyClearBody: 'هيتشال من خزنة الجهاز والمساعد الذكي هيرجع مقفول. باقي الإعدادات مش هتتغير.',
  S.apiKeyField: 'المفتاح',
  S.apiKeyPrivacy: 'المفتاح بيمشي في هيدر الطلب للمزوّد اللي انت كتبته بس، ومش بيتسجل في أي لوج.',
  S.categoriesTitle: 'التصنيفات',
  S.categoryNew: 'تصنيف جديد',
  S.categoryEdit: 'تعديل التصنيف',
  S.categoryName: 'الاسم',
  S.categoryExpenses: 'مصروف',
  S.categoryIncomes: 'دخل',
  S.categoryNone: 'مفيش تصنيفات هنا لسه',
  S.categoryDeleteTitle: 'تحذف التصنيف؟',
  S.categoryDeleteBody: 'التصنيف هيتشال من القائمة. مفيش معاملات عليه.',
  S.categoryMoveTitle: 'فين تروح المعاملات؟',
  S.categoryMoveBody: 'عليه {count} معاملة. اختار تصنيف تاني تتنقل ليه، أو سيبها من غير تصنيف. مفيش معاملة هتتحذف.',
  S.categoryUncategorised: 'من غير تصنيف',
  S.categoriesOpen: 'التصنيفات',
  S.categoryManageBody: 'اكتب تصنيفاتك انت، لكل مصروف ودخل، واختار لها أيقونة ولون.',
  S.catFood: 'طعام ومشروبات',
  S.dashBalanceOpening: 'مع الأرصدة الافتتاحية',
  S.navChat: 'محادثة',
  S.navTools: 'الأدوات',
  S.setSubtitle: 'إعدادات التطبيق',
  S.setAccount: 'الحساب الشخصي',
  S.setAgentPerms: 'صلاحيات الوكيل',
  S.setNotifications: 'الإشعارات',
  S.notificationPermissionTitle: 'إشعارات التذكيرات',
  S.notificationPermissionBody: 'اسمح لـ JOESPH بإرسال التذكيرات التي تضبطها، مثل الدواء والصلاة والمواعيد. تقدر تغيّر الإذن في أي وقت.',
  S.notificationPermissionEnabled: 'إذن إشعارات التطبيق مفعّل.',
  S.notificationPermissionDisabled:
      'إذن الإشعارات مقفول، فالتذكيرات مش هتوصلك.',
  S.notificationPermissionEnable: 'فعّل الإشعارات',
  S.notificationPermissionLater: 'لاحقًا',
  S.notificationPermissionSettings: 'إعدادات الإشعارات',
  S.setLanguage: 'اللغة',
  S.setAppearance: 'المظهر',
  S.setSecurity: 'الأمان والخصوصية',
  S.setStorage: 'التخزين والنسخ الاحتياطي',
  S.setAbout: 'حول التطبيق',
  S.searchTitle: 'بحث',
  S.searchSubtitle: 'في كل حاجة في التطبيق',
  S.searchHint: 'اكتب كلمة',
  S.searchFieldLabel: 'الكلمة',
  S.searchStart: 'ابدأ بالكتابة',
  S.searchStartBody:
      'بيدوّر في المهام والملاحظات والحركات المالية والمحادثات والمستندات.',
  S.searchResults: '{} نتيجة',
  S.searchOpen: 'افتح',
  S.searchNothing: 'مفيش نتائج',
  S.searchNothingBody: 'جرّب كلمة أقصر أو جزء من الكلمة.',
  S.searchUnavailable:
      'مش متاح للبحث دلوقتي: الأذكار، العادات — مفيش فهرس بحث ليهم لسه.',
  S.searchUntitled: 'من غير عنوان',
  S.searchNotes: 'الملاحظات',
  S.searchMoney: 'الحركات المالية',
  S.searchChats: 'المحادثات',
  S.searchDocuments: 'المستندات',
  S.searchMedications: 'الأدوية',
  S.searchMedication: 'دوا',
  S.agentTitle: 'الوكيل',
  S.agentSubtitle: 'سطح التحكم',
  S.agentRunning: 'شغّال دلوقتي',
  S.actionFailed: 'مش قادر يعمل ده دلوقتي — جرّب تاني.',
  S.mediaPlayFailed:
      'مش قادر يشغّل الملف ده — ممكن يكون تالف أو صيغته مش مدعومة.',
  S.agentDoneToday: 'خلص النهاردة',
  S.agentPermissions: 'الصلاحيات',
  S.agentPermissionsNote:
      'الصلاحيات محفوظة في نفس قاعدة البيانات وبتظهر هنا وفي الإعدادات.',
  S.agentActivity: 'سجل النشاط',
  S.agentActivityEmpty: 'مفيش نشاط لسه',
  S.agentActivityEmptyBody: 'أول ما الوكيل يعمل حاجة، هتلاقيها هنا.',
  S.agentNothingRunning: 'مفيش حاجة شغالة',
  S.agentNothingRunningBody: 'مفيش مهام مفتوحة دلوقتي.',
  S.agentNoDue: 'من غير موعد',
  S.agentOpenTasks: 'المهام',
  S.agentOn: 'اتفعّلت',
  S.agentOff: 'اتقفلت',
  S.agentPermFinance: 'قراءة المالية',
  S.agentPermFinanceNote: 'يشوف الأرصدة والمصروف والميزانية',
  S.agentPermTasks: 'إدارة المهام',
  S.agentPermTasksNote: 'ينشئ مهمة ويقفلها',
  S.agentPermMemory: 'الذاكرة',
  S.agentPermMemoryNote: 'يفتكر اللي قلته له قبل كده',
  S.agentPermNotify: 'الإشعارات',
  S.agentPermNotifyNote: 'يبعتلك تنبيه لوحده',
  S.catTransport: 'مواصلات',
  S.catBills: 'فواتير',
  S.catShopping: 'مشتريات',
  S.catHealth: 'صحة',
  S.catEducation: 'تعليم',
  S.catHome: 'منزل',
  S.catOtherExpense: 'أخرى',
  S.catSalary: 'راتب',
  S.catFreelance: 'عمل حر',
  S.catGift: 'هدية',
  S.catOtherIncome: 'دخل آخر',
  S.dashNoTasks: 'مفيش مهام النهاردة',
  S.dashNoTasksBody: 'يومك فاضي، استغل الفرصة أو ضيف مهمة.',
  S.dashNoEvents: 'مفيش مواعيد النهاردة',
  S.dashNoEventsBody: 'مفيش حاجة على التقويم النهاردة.',
  S.dashAssistant: 'المساعد الذكي',
  S.dashAssistantBody: 'اسأله عن مصاريفك أو مهامك، وهو بيرد من بياناتك انت.',
  S.dashAssistantAction: 'افتح المساعد',
  S.dashOf: 'من',
  S.dashStreak: 'أطول سلسلة',
  S.dashStreakDays: 'يوم',

  S.tasksTitle: 'المهام',
  S.tasksFilterAll: 'الكل',
  S.tasksFilterToday: 'النهاردة',
  S.tasksFilterOverdue: 'متأخرة',
  S.tasksFilterDone: 'خلصت',
  S.tasksNew: 'مهمة جديدة',
  S.tasksEmptyTitle: 'مفيش مهام هنا',
  S.tasksEmptyBody: 'ضيف أول مهمة وابدأ تنفّذ.',
  S.tasksEmptyDoneTitle: 'لسه مفيش حاجة خلصت',
  S.tasksEmptyDoneBody: 'أول ما تعلّم على مهمة هتلاقيها هنا.',
  S.tasksSearch: 'بحث',
  S.tasksSearchHint: 'دوّر على مهمة',
  S.tasksNoResults: 'مفيش نتايج',
  S.tasksNoResultsBody: 'جرّب كلمة تانية.',
  S.tasksPriorityHigh: 'مهمة',
  S.tasksPriorityNormal: 'عادية',
  S.tasksPriorityLow: 'بسيطة',
  S.tasksOverdue: 'متأخرة',
  S.tasksDueToday: 'النهاردة',
  S.tasksDueTomorrow: 'بكرة',
  S.tasksCompleted: 'مكتملة',
  S.tasksOpen: 'مفتوحة',
  S.tasksUndo: 'رجّع',
  S.tasksMarkedDone: 'المهمة اتعلّمت خلصت',

  S.calTitle: 'التقويم',
  S.calToday: 'النهاردة',
  S.calMonth: 'شهر',
  S.calWeek: 'أسبوع',
  S.calDay: 'يوم',
  S.calNoEvents: 'مفيش مواعيد اليوم ده',
  S.calNoEventsBody: 'اختار يوم تاني أو ضيف موعد جديد.',
  S.calNewEvent: 'موعد جديد',
  S.calEventsOn: 'مواعيد',
  S.calAllDay: 'طول اليوم',
  S.calNow: 'دلوقتي',
  S.calWeekdays: 'س ح ن ث ر خ ج',
  S.calThisWeek: 'الأسبوع ده',
  S.calMoreEvents: 'مواعيد تانية',

  S.finTitle: 'المالية',
  S.finTotalBalance: 'إجمالي الرصيد',
  S.finIncome: 'الدخل',
  S.finExpense: 'المصروف',
  S.finByCategory: 'المصروف حسب الفئة',
  S.finBudgets: 'الميزانيات',
  S.finRecent: 'آخر الحركات',
  S.finNewTxn: 'حركة جديدة',
  S.finNoTxn: 'مفيش حركات الشهر ده',
  S.finNoTxnBody: 'أول ما تسجل مصروف أو دخل هتلاقيه هنا.',
  S.finTrend: 'آخر 6 شهور',
  S.finLeft: 'فاضل',
  S.finOver: 'تجاوزت',
  S.finNoBudget: 'مفيش ميزانية متظبطة',
  S.finNoBudgetBody: 'ظبّط ميزانية شهرية عشان تعرف فاضل لك كام.',
  S.finAccounts: 'الحسابات',
  S.finHide: 'إخفاء الأرقام',
  S.finShow: 'إظهار الأرقام',
  S.finMonthSpent: 'صرفت الشهر ده',
  S.finNet: 'الصافي',
  S.finBudgetTitle: 'ميزانية الشهر',
  S.finOther: 'أخرى',

  S.aiTitle: 'المساعد الذكي',
  S.aiEmptyTitle: 'المساعد مش مفعّل',
  S.aiEmptyBody:
      'ضيف مفتاح المزوّد من الإعدادات، والمساعد هيشتغل بيه على جهازك.',
  S.aiSetup: 'افتح الإعدادات',
  S.aiHint: 'اكتب رسالتك',
  S.aiSend: 'إرسال',
  S.aiThinking: 'بيفكر…',
  S.aiSuggest1: 'إيه أكتر حاجة صرفت فيها الشهر ده؟',
  S.aiSuggest2: 'رتّب مهام النهاردة بالأولوية',
  S.aiSuggest3: 'فاضل كام في ميزانية الأكل؟',
  S.aiNotConfigured: 'مش مفعّل',
  S.aiConfigured: 'متظبط',
  S.aiClear: 'مسح المحادثة',
  S.aiYou: 'انت',
  S.aiLocal: 'بياناتك على جهازك',
  S.aiLocalBody: 'المحادثة بتتحفظ محليًا، والمفتاح في خزنة الجهاز.',
};

const Map<String, String> screensEn = {
  S.addSheetTitle: 'Add',
  S.addSheetSubtitle: 'Pick what you want to add',
  S.addTask: 'Task',
  S.addExpense: 'Expense',
  S.addIncome: 'Income',
  S.addEvent: 'Event',
  S.addNote: 'Note',
  S.addTransfer: 'Transfer',
  S.moreTitle: 'All sections',

  S.greetingMorning: 'Good morning',
  S.greetingAfternoon: 'Good afternoon',
  S.greetingEvening: 'Good evening',

  S.dashProgress: "Today's progress",
  S.dashTasksDone: 'Tasks',
  S.dashEvents: 'Events',
  S.dashHabits: 'Habits',
  S.dashOpenTasks: 'Open tasks',
  S.dashTodayTasks: "Today's tasks",
  S.dashTodayEvents: "Today's events",
  S.dashBalance: 'Balance',
  S.dashSpent: 'Spent',
  S.dashIncome: 'Income this month',
  S.dashBudget: 'Budget',
  S.dashBudgetLeft: 'left',
  S.dashRecent: 'Recent activity',
  S.dashSeeAll: 'See all',
  S.setApiKey: 'API key',
  S.apiKeyNone: 'No key saved',
  S.apiKeyNoneBody: 'The app runs without a key, and the assistant stays off until you add your own. The key is kept in the device keystore, not in the database and not in a backup.',
  S.apiKeyStoredBody: 'Kept in the device keystore. Read from one place on every request, and never shown in full again.',
  S.apiKeyBuiltIn: 'The built-in key is active',
  S.apiKeyBuiltInBody: 'This build carries a key, so the assistant works with nothing to set up. You can put your own key in at any time, and yours always wins.',
  S.apiKeyOwnWins: 'Your key is the one in use; it takes priority over the built-in key.',
  S.apiKeyClearToBuiltIn: 'Clearing your key puts the assistant back on the built-in one.',
  S.apiKeySet: 'Add a key',
  S.apiKeyChange: 'Change',
  S.apiKeyClear: 'Clear',
  S.apiKeyClearTitle: 'Clear the key?',
  S.apiKeyClearBody: 'It is removed from the keystore and the assistant goes back to off. Your other settings stay as they are.',
  S.apiKeyField: 'Key',
  S.apiKeyPrivacy: 'The key travels in the request header to the provider you named, and is never written to a log.',
  S.categoriesTitle: 'Categories',
  S.categoryNew: 'New category',
  S.categoryEdit: 'Edit category',
  S.categoryName: 'Name',
  S.categoryExpenses: 'Expense',
  S.categoryIncomes: 'Income',
  S.categoryNone: 'No categories here yet',
  S.categoryDeleteTitle: 'Delete this category?',
  S.categoryDeleteBody: 'It is removed from the list. Nothing is filed under it.',
  S.categoryMoveTitle: 'Where do the transactions go?',
  S.categoryMoveBody: '{count} transactions use it. Pick another category for them, or leave them uncategorised. No transaction is deleted.',
  S.categoryUncategorised: 'Uncategorised',
  S.categoriesOpen: 'Categories',
  S.categoryManageBody: 'Write your own expense and income categories, each with its own icon and colour.',
  S.catFood: 'Food',
  S.dashBalanceOpening: 'with opening balances',
  S.navChat: 'Chat',
  S.navTools: 'Tools',
  S.setSubtitle: 'App settings',
  S.setAccount: 'Personal account',
  S.setAgentPerms: 'Agent permissions',
  S.setNotifications: 'Notifications',
  S.notificationPermissionTitle: 'Reminder notifications',
  S.notificationPermissionBody: 'Allow JOESPH to send the reminders you set, such as medication, prayer and calendar alerts. You can change this permission at any time.',
  S.notificationPermissionEnabled: 'App notifications are allowed.',
  S.notificationPermissionDisabled:
      'App notifications are off, so reminders will not reach you.',
  S.notificationPermissionEnable: 'Enable notifications',
  S.notificationPermissionLater: 'Later',
  S.notificationPermissionSettings: 'Notification settings',
  S.setLanguage: 'Language',
  S.setAppearance: 'Appearance',
  S.setSecurity: 'Security & privacy',
  S.setStorage: 'Storage & backup',
  S.setAbout: 'About',
  S.searchTitle: 'Search',
  S.searchSubtitle: 'Everything in the app',
  S.searchHint: 'Type a word',
  S.searchFieldLabel: 'Word',
  S.searchStart: 'Start typing',
  S.searchStartBody:
      'Searches tasks, notes, transactions, conversations and documents.',
  S.searchResults: '{} results',
  S.searchOpen: 'Open',
  S.searchNothing: 'No results',
  S.searchNothingBody: 'Try a shorter word or part of one.',
  S.searchUnavailable:
      'Not searchable yet: adhkar, habits - there is no index for them.',
  S.searchUntitled: 'Untitled',
  S.searchNotes: 'Notes',
  S.searchMoney: 'Transactions',
  S.searchChats: 'Conversations',
  S.searchDocuments: 'Documents',
  S.searchMedications: 'Medications',
  S.searchMedication: 'Medicine',
  S.agentTitle: 'Agent',
  S.agentSubtitle: 'Control surface',
  S.agentRunning: 'Running now',
  S.actionFailed: "Couldn't do that just now - try again.",
  S.mediaPlayFailed: "Can't play this file - it may be damaged or in a format this device doesn't support.",
  S.agentDoneToday: 'Finished today',
  S.agentPermissions: 'Permissions',
  S.agentPermissionsNote:
      'Permissions are stored in the same database and show up here and in '
      'settings.',
  S.agentActivity: 'Activity',
  S.agentActivityEmpty: 'Nothing yet',
  S.agentActivityEmptyBody: 'The first thing the agent does lands here.',
  S.agentNothingRunning: 'Nothing running',
  S.agentNothingRunningBody: 'No open tasks right now.',
  S.agentNoDue: 'No date',
  S.agentOpenTasks: 'Tasks',
  S.agentOn: 'on',
  S.agentOff: 'off',
  S.agentPermFinance: 'Read money',
  S.agentPermFinanceNote: 'Balances, spending and budgets',
  S.agentPermTasks: 'Manage tasks',
  S.agentPermTasksNote: 'Create a task and close it',
  S.agentPermMemory: 'Memory',
  S.agentPermMemoryNote: 'Remember what you told it',
  S.agentPermNotify: 'Notifications',
  S.agentPermNotifyNote: 'Send you a reminder on its own',
  S.catTransport: 'Transport',
  S.catBills: 'Bills',
  S.catShopping: 'Shopping',
  S.catHealth: 'Health',
  S.catEducation: 'Education',
  S.catHome: 'Home',
  S.catOtherExpense: 'Other',
  S.catSalary: 'Salary',
  S.catFreelance: 'Freelance',
  S.catGift: 'Gift',
  S.catOtherIncome: 'Other income',
  S.dashNoTasks: 'No tasks today',
  S.dashNoTasksBody: 'The day is clear. Add a task or enjoy it.',
  S.dashNoEvents: 'No events today',
  S.dashNoEventsBody: 'Nothing on the calendar for today.',
  S.dashAssistant: 'AI assistant',
  S.dashAssistantBody:
      'Ask about your money or your tasks. It answers from your own data.',
  S.dashAssistantAction: 'Open assistant',
  S.dashOf: 'of',
  S.dashStreak: 'Longest streak',
  S.dashStreakDays: 'days',

  S.tasksTitle: 'Tasks',
  S.tasksFilterAll: 'All',
  S.tasksFilterToday: 'Today',
  S.tasksFilterOverdue: 'Overdue',
  S.tasksFilterDone: 'Done',
  S.tasksNew: 'New task',
  S.tasksEmptyTitle: 'Nothing here yet',
  S.tasksEmptyBody: 'Add the first task and get going.',
  S.tasksEmptyDoneTitle: 'Nothing finished yet',
  S.tasksEmptyDoneBody: 'Tick a task and it lands here.',
  S.tasksSearch: 'Search',
  S.tasksSearchHint: 'Find a task',
  S.tasksNoResults: 'No matches',
  S.tasksNoResultsBody: 'Try another word.',
  S.tasksPriorityHigh: 'High',
  S.tasksPriorityNormal: 'Normal',
  S.tasksPriorityLow: 'Low',
  S.tasksOverdue: 'Overdue',
  S.tasksDueToday: 'Today',
  S.tasksDueTomorrow: 'Tomorrow',
  S.tasksCompleted: 'Done',
  S.tasksOpen: 'Open',
  S.tasksUndo: 'Undo',
  S.tasksMarkedDone: 'Task marked done',

  S.calTitle: 'Calendar',
  S.calToday: 'Today',
  S.calMonth: 'Month',
  S.calWeek: 'Week',
  S.calDay: 'Day',
  S.calNoEvents: 'No events on this day',
  S.calNoEventsBody: 'Pick another day or add an event.',
  S.calNewEvent: 'New event',
  S.calEventsOn: 'Events',
  S.calAllDay: 'All day',
  S.calNow: 'Now',
  S.calWeekdays: 'S M T W T F S',
  S.calThisWeek: 'This week',
  S.calMoreEvents: 'more events',

  S.finTitle: 'Finance',
  S.finTotalBalance: 'Total balance',
  S.finIncome: 'Income',
  S.finExpense: 'Expenses',
  S.finByCategory: 'Spending by category',
  S.finBudgets: 'Budgets',
  S.finRecent: 'Recent transactions',
  S.finNewTxn: 'New transaction',
  S.finNoTxn: 'No transactions this month',
  S.finNoTxnBody: 'Record an expense or income and it shows up here.',
  S.finTrend: 'Last 6 months',
  S.finLeft: 'left',
  S.finOver: 'over',
  S.finNoBudget: 'No budget set',
  S.finNoBudgetBody: 'Set a monthly budget to see what is left.',
  S.finAccounts: 'Accounts',
  S.finHide: 'Hide amounts',
  S.finShow: 'Show amounts',
  S.finMonthSpent: 'Spent this month',
  S.finNet: 'Net',
  S.finBudgetTitle: 'Monthly budget',
  S.finOther: 'Other',

  S.aiTitle: 'AI assistant',
  S.aiEmptyTitle: 'The assistant is not active',
  S.aiEmptyBody: 'Add a provider key in settings and it runs on your device.',
  S.aiSetup: 'Open settings',
  S.aiHint: 'Type a message',
  S.aiSend: 'Send',
  S.aiThinking: 'Thinking…',
  S.aiSuggest1: 'What did I spend the most on this month?',
  S.aiSuggest2: 'Order today’s tasks by priority',
  S.aiSuggest3: 'How much is left in the food budget?',
  S.aiNotConfigured: 'Not active',
  S.aiConfigured: 'Ready',
  S.aiClear: 'Clear chat',
  S.aiYou: 'You',
  S.aiLocal: 'Your data stays here',
  S.aiLocalBody: 'The conversation is stored locally and the key lives in the device keystore.',
};
