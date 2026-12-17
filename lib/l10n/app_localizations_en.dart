// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Amar Hisab';

  @override
  String get navHome => 'Home';

  @override
  String get navHistory => 'History';

  @override
  String get navReports => 'Reports';

  @override
  String get navMore => 'More';

  @override
  String get navAddTooltip => 'Add transaction';

  @override
  String get bookPersonal => 'Personal';

  @override
  String get bookBusiness => 'Business';

  @override
  String get switchBookTitle => 'Switch Book';

  @override
  String get switchBookSubtitle =>
      'Each book keeps its own wallets, categories, budgets, reports, and Baki completely separate.';

  @override
  String get bookActiveBadge => 'Active';

  @override
  String get liquidBalance => 'Liquid Balance';

  @override
  String get trueNetWorth => 'True Net Worth';

  @override
  String get walletsCountZero => '0 wallets set up';

  @override
  String get hideBalancesTooltip => 'Hide balances';

  @override
  String get showBalancesTooltip => 'Show balances';

  @override
  String get monthlyIncome => 'Income';

  @override
  String get monthlyExpense => 'Expense';

  @override
  String get thisMonth => 'This Month';

  @override
  String get walletsTitle => 'Wallets';

  @override
  String get recentActivityTitle => 'Recent Activity';

  @override
  String get emptyWalletsTitle => 'No wallets in this book yet';

  @override
  String get emptyWalletsBody =>
      'Your wallets (Cash, Bank, bKash, Nagad, Savings) will connect to local offline SQLite in Milestone 2 & 3.';

  @override
  String get emptyTransactionsTitle => 'No transactions yet';

  @override
  String get emptyTransactionsBody =>
      'Tap the + button below to try the fast entry keypad. Full offline saving activates in Milestone 4.';

  @override
  String get historyTitle => 'History';

  @override
  String get historySearchHint => 'Search notes, categories, or person...';

  @override
  String get historyEmptyTitle => 'Your ledger is clean';

  @override
  String get historyEmptyBody =>
      'Every income, expense, transfer, and Baki entry in this book will appear here grouped by date.';

  @override
  String get reportsTitle => 'Reports & Budgets';

  @override
  String get tabReports => 'Reports';

  @override
  String get tabBudgets => 'Budgets';

  @override
  String get reportsEmptyTitle => 'No chart data yet';

  @override
  String get reportsEmptyBody =>
      'Monthly cashflow bars and category spending charts will populate automatically once you record transactions.';

  @override
  String get budgetsEmptyTitle => 'No monthly budgets set';

  @override
  String get budgetsEmptyBody =>
      'Set monthly caps per expense category to track spending with 80% alerts and over-budget warnings.';

  @override
  String get moreTitle => 'More';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get activeBookLabel => 'Active Workspace';

  @override
  String get privacyPromiseTitle => '100% Offline & Private';

  @override
  String get privacyPromiseBody =>
      'Zero accounts, zero cloud tracking, and zero internet permission. Your financial records stay strictly on your device.';

  @override
  String get quickAddTitle => 'Quick Entry';

  @override
  String get modeExpense => 'Expense';

  @override
  String get modeIncome => 'Income';

  @override
  String get modeTransfer => 'Transfer';

  @override
  String get keypadHint => 'Fast Entry · Built-in Calculator';

  @override
  String get transferFeeHint =>
      'Transfers are excluded from Income & Expense. Optional transfer fees log under Transfer Fees.';

  @override
  String get clearKey => 'C';

  @override
  String get donePreviewButton => 'Done';

  @override
  String get keypadPreviewToast =>
      'Calculator keypad verified — full SQLite saving arrives in Milestone 4.';
}
