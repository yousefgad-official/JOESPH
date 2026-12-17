/// Every user-visible string key in the app. Using constants instead of raw
/// strings keeps a typo from silently rendering the key on screen.
class L {
  const L._();

  // Navigation and sections.
  static const home = 'home';
  static const finance = 'finance';
  static const notesTasks = 'notesTasks';
  static const calendar = 'calendar';
  static const adhkar = 'adhkar';
  static const media = 'media';
  static const documents = 'documents';
  static const qr = 'qr';
  static const assistant = 'assistant';
  static const settings = 'settings';
  static const more = 'more';
  static const navHome = 'navHome';
  static const navFinance = 'navFinance';
  static const navTasks = 'navTasks';
  static const navCalendar = 'navCalendar';

  // Common actions and labels.
  static const save = 'save';
  static const cancel = 'cancel';
  static const delete = 'delete';
  static const edit = 'edit';
  static const add = 'add';
  static const close = 'close';
  static const back = 'back';
  static const done = 'done';
  static const all = 'all';
  static const today = 'today';
  static const thisMonth = 'thisMonth';
  static const currency = 'currency';
  static const amount = 'amount';
  static const date = 'date';
  static const note = 'note';
  static const name = 'name';
  static const type = 'type';
  static const category = 'category';
  static const account = 'account';
  static const optional = 'optional';
  static const ofWord = 'ofWord';
  static const total = 'total';
  static const viewAll = 'viewAll';
  static const filters = 'filters';
  static const error = 'error';
  static const retry = 'retry';
  static const deleteConfirmTitle = 'deleteConfirmTitle';
  static const deleteConfirmBody = 'deleteConfirmBody';
  static const comingInPhase = 'comingInPhase';
  static const deletedItem = 'deletedItem';
  static const required = 'required';

  // Home dashboard.
  static const greetingMorning = 'greetingMorning';
  static const greetingAfternoon = 'greetingAfternoon';
  static const greetingEvening = 'greetingEvening';
  static const homeSubtitle = 'homeSubtitle';
  static const quickActions = 'quickActions';
  static const addExpense = 'addExpense';
  static const addIncome = 'addIncome';
  static const transfer = 'transfer';
  static const recentTransactions = 'recentTransactions';
  static const monthIncome = 'monthIncome';
  static const monthExpense = 'monthExpense';
  static const totalBalance = 'totalBalance';
  static const budgetRemaining = 'budgetRemaining';
  static const budgetOver = 'budgetOver';
  static const expensesByCategory = 'expensesByCategory';
  static const trend = 'trend';
  static const lastSixMonths = 'lastSixMonths';
  static const noTransactionsYet = 'noTransactionsYet';
  static const noTransactionsHint = 'noTransactionsHint';
  static const noDataYet = 'noDataYet';

  // Finance.
  static const accounts = 'accounts';
  static const transactions = 'transactions';
  static const budgets = 'budgets';
  static const reports = 'reports';
  static const addAccount = 'addAccount';
  static const editAccount = 'editAccount';
  static const accountName = 'accountName';
  static const accountType = 'accountType';
  static const openingBalance = 'openingBalance';
  static const cash = 'cash';
  static const bank = 'bank';
  static const wallet = 'wallet';
  static const savings = 'savings';
  static const credit = 'credit';
  static const archive = 'archive';
  static const archived = 'archived';
  static const noAccounts = 'noAccounts';
  static const noAccountsHint = 'noAccountsHint';
  static const accountBalance = 'accountBalance';
  static const addBudget = 'addBudget';
  static const editBudget = 'editBudget';
  static const budgetLimit = 'budgetLimit';
  static const budgetOverall = 'budgetOverall';
  static const budgetPerCategory = 'budgetPerCategory';
  static const spent = 'spent';
  static const remaining = 'remaining';
  static const overBudget = 'overBudget';
  static const alertAt = 'alertAt';
  static const noBudgets = 'noBudgets';
  static const noBudgetsHint = 'noBudgetsHint';
  static const transfersNotCounted = 'transfersNotCounted';
  static const incomeVsExpense = 'incomeVsExpense';
  static const categoryBreakdown = 'categoryBreakdown';
  static const monthlyBudget = 'monthlyBudget';
  static const alertLevel50 = 'alertLevel50';
  static const alertLevel75 = 'alertLevel75';
  static const alertLevel90 = 'alertLevel90';
  static const alertLevel100 = 'alertLevel100';
  static const allAccounts = 'allAccounts';
  static const accountSaved = 'accountSaved';
  static const budgetSaved = 'budgetSaved';
  static const addTransaction = 'addTransaction';
  static const editTransaction = 'editTransaction';
  static const pickDate = 'pickDate';
  static const showArchived = 'showArchived';

  // Transaction form.
  static const income = 'income';
  static const expense = 'expense';
  static const payee = 'payee';
  static const payeeHint = 'payeeHint';
  static const noteHint = 'noteHint';
  static const amountHint = 'amountHint';
  static const selectAccount = 'selectAccount';
  static const selectCategory = 'selectCategory';
  static const selectTargetAccount = 'selectTargetAccount';
  static const invalidAmount = 'invalidAmount';
  static const invalidBalance = 'invalidBalance';
  static const sameAccountError = 'sameAccountError';
  static const categoryRequired = 'categoryRequired';
  static const accountRequired = 'accountRequired';
  static const transactionSaved = 'transactionSaved';

  // Settings and About.
  static const appearance = 'appearance';
  static const language = 'language';
  static const arabic = 'arabic';
  static const english = 'english';
  static const theme = 'theme';
  static const themeSystem = 'themeSystem';
  static const themeLight = 'themeLight';
  static const themeDark = 'themeDark';
  static const dataSection = 'dataSection';
  static const exportCsv = 'exportCsv';
  static const exportCsvDone = 'exportCsvDone';
  static const exportCsvEmpty = 'exportCsvEmpty';
  static const privacyNote = 'privacyNote';
  static const aboutSection = 'aboutSection';
  static const version = 'version';
  static const developerCreditLabel = 'developerCreditLabel';
  static const deleteAllData = 'deleteAllData';
  static const deleteAllDataConfirm = 'deleteAllDataConfirm';
  static const aboutBody = 'aboutBody';
  static const rights = 'rights';

  // Upcoming sections.
  static const upcomingBody = 'upcomingBody';
  static const roadmap = 'roadmap';

  // Notes.
  static const newNote = 'newNote';
  static const noteTitle = 'noteTitle';
  static const noteBody = 'noteBody';
  static const folders = 'folders';
  static const newFolder = 'newFolder';
  static const folderName = 'folderName';
  static const tags = 'tags';
  static const addTag = 'addTag';
  static const pinned = 'pinned';
  static const favorites = 'favorites';
  static const pin = 'pin';
  static const unpin = 'unpin';
  static const restore = 'restore';
  static const trash = 'trash';
  static const deleteForever = 'deleteForever';
  static const searchNotes = 'searchNotes';
  static const emptyNotes = 'emptyNotes';
  static const emptyNotesHint = 'emptyNotesHint';
  static const noteSaved = 'noteSaved';
  static const allNotes = 'allNotes';
  static const noFolder = 'noFolder';

  // Tasks.
  static const newTask = 'newTask';
  static const taskTitle = 'taskTitle';
  static const dueDate = 'dueDate';
  static const noDue = 'noDue';
  static const priority = 'priority';
  static const priorityLow = 'priorityLow';
  static const priorityNormal = 'priorityNormal';
  static const priorityHigh = 'priorityHigh';
  static const project = 'project';
  static const noProject = 'noProject';
  static const completed = 'completed';
  static const overdue = 'overdue';
  static const upcoming = 'upcoming';
  static const allOpen = 'allOpen';
  static const allShort = 'allShort';
  static const markDone = 'markDone';
  static const reopen = 'reopen';
  static const taskSaved = 'taskSaved';
  static const emptyTasks = 'emptyTasks';
  static const emptyTasksHint = 'emptyTasksHint';
  static const subtasks = 'subtasks';
  static const newProject = 'newProject';
  static const projectName = 'projectName';

  // Calendar.
  static const newEvent = 'newEvent';
  static const eventTitle = 'eventTitle';
  static const starts = 'starts';
  static const ends = 'ends';
  static const location = 'location';
  static const reminder = 'reminder';
  static const noReminder = 'noReminder';
  static const eventSaved = 'eventSaved';
  static const emptyDay = 'emptyDay';
  static const agenda = 'agenda';
  static const reminder15 = 'reminder15';
  static const reminder60 = 'reminder60';
  static const reminder1440 = 'reminder1440';

  static const groupMorning = 'groupMorning';
  static const groupEvening = 'groupEvening';
  static const groupAfterPrayer = 'groupAfterPrayer';
  static const groupSleep = 'groupSleep';
  static const groupWaking = 'groupWaking';
  static const adhkarTab = 'adhkarTab';
  static const tasbeehTab = 'tasbeehTab';
  static const searchAdhkar = 'searchAdhkar';
  static const allGroups = 'allGroups';
  static const favouritesOnly = 'favouritesOnly';
  static const repetition = 'repetition';
  static const remainingCount = 'remainingCount';
  static const completedToday = 'completedToday';
  static const resetToday = 'resetToday';
  static const adhkarReviewNotice = 'adhkarReviewNotice';
  static const tasbeehTarget = 'tasbeehTarget';
  static const customTarget = 'customTarget';
  static const lifetimeTotal = 'lifetimeTotal';
  static const sessionsTitle = 'sessionsTitle';
  static const noSessions = 'noSessions';
  static const tapToCount = 'tapToCount';
  static const tasbeehReset = 'tasbeehReset';
  static const sessionTarget = 'sessionTarget';
  static const completedOf = 'completedOf';
  static const fontSmaller = 'fontSmaller';
  static const fontBigger = 'fontBigger';
  static const dayProgress = 'dayProgress';
  static const ofTotal = 'ofTotal';

  static const mediaLibrary = 'mediaLibrary';
  static const addFiles = 'addFiles';
  static const emptyMedia = 'emptyMedia';
  static const emptyMediaHint = 'emptyMediaHint';
  static const mediaLocalNote = 'mediaLocalNote';
  static const play = 'play';
  static const pause = 'pause';
  static const playbackSpeed = 'playbackSpeed';
  static const sleepTimer = 'sleepTimer';
  static const sleepOff = 'sleepOff';
  static const nowPlaying = 'nowPlaying';
  static const removeItem = 'removeItem';
  static const minutesShort = 'minutesShort';
  static const videoNote = 'videoNote';
  static const resumeAt = 'resumeAt';

  static const addDocuments = 'addDocuments';
  static const emptyDocuments = 'emptyDocuments';
  static const emptyDocumentsHint = 'emptyDocumentsHint';
  static const openDocument = 'openDocument';
  static const exportPdf = 'exportPdf';
  static const exportPdfDone = 'exportPdfDone';
  static const documentsLocalNote = 'documentsLocalNote';
  static const searchDocuments = 'searchDocuments';
  static const pdfViewerNote = 'pdfViewerNote';

  static const monthlySummary = 'monthlySummary';
  static const netBalance = 'netBalance';
}
