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
  String get seeAll => 'See all';

  @override
  String get manage => 'Manage';

  @override
  String get emptyWalletsTitle => 'No wallets in this book yet';

  @override
  String get emptyWalletsBody =>
      'Add your Cash, Bank, bKash, Nagad, or Savings wallet to start tracking accurate balances.';

  @override
  String get addWalletCta => 'Add Wallet';

  @override
  String get emptyTransactionsTitle => 'No transactions yet';

  @override
  String get emptyTransactionsBody =>
      'Tap the + button below to log an expense, income, or transfer in under 10 seconds.';

  @override
  String get historyTitle => 'History';

  @override
  String get historySearchHint =>
      'Search notes, categories, wallets, or person...';

  @override
  String get historyEmptyTitle => 'No matching transactions';

  @override
  String get historyEmptyBody =>
      'Add your first transaction or adjust your search and filter chips.';

  @override
  String get reportsTitle => 'Reports & Budgets';

  @override
  String get tabReports => 'Reports';

  @override
  String get tabBudgets => 'Budgets';

  @override
  String get reportsEmptyTitle => 'Reports unlock in Sprint B';

  @override
  String get reportsEmptyBody =>
      'Your real transactions are already saved in SQLite—monthly bar charts and category donuts connect in Milestone 6.';

  @override
  String get budgetsEmptyTitle => 'Monthly budgets unlock in Sprint B';

  @override
  String get budgetsEmptyBody =>
      'Category spending caps with 80% alerts and over-budget warnings connect in Milestone 6.';

  @override
  String get moreTitle => 'More';

  @override
  String get toolsSectionTitle => 'Manage';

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
  String get quickAddTitle => 'Add Transaction';

  @override
  String get editTxTitle => 'Edit Transaction';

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
  String get donePreviewButton => 'Save';

  @override
  String get keypadPreviewToast => 'Saved';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'UNDO';

  @override
  String get txDeletedUndo => 'Transaction deleted';

  @override
  String get batchDeletedUndo => 'Linked return + profit deleted';

  @override
  String get onboardingWelcomeTitle => 'Welcome to Amar Hisab';

  @override
  String get onboardingWelcomeBody =>
      'Track daily cash, bank, bKash/Nagad, Business books, and Baki & Investments in under 10 seconds—100% offline on your phone.';

  @override
  String get onboardingOfflineWarning =>
      'Offline-first reminder: No cloud copy is kept. Uninstalling the app deletes local data unless you export a backup first.';

  @override
  String get onboardingCurrencyTitle => 'Currency & Format';

  @override
  String get onboardingCurrencySubtitle =>
      'Choose your primary currency and number formatting. You can update these anytime in Settings.';

  @override
  String get onboardingWalletsTitle => 'Set Up Your First Wallets';

  @override
  String get onboardingWalletsSubtitle =>
      'Enter starting balances for your Personal book (leave 0 if unsure—you can edit anytime).';

  @override
  String get onboardingNext => 'Continue';

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingFinish => 'Start Tracking';

  @override
  String get booksTitle => 'Books (Workspaces)';

  @override
  String get addBook => 'New Book';

  @override
  String get renameBook => 'Rename Book';

  @override
  String get deleteBook => 'Delete Book';

  @override
  String get accountsTitle => 'Accounts & Wallets';

  @override
  String get addAccount => 'Add Wallet';

  @override
  String get editAccount => 'Edit Wallet';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get addCategory => 'Add Category';

  @override
  String get editCategory => 'Edit Category';

  @override
  String get bakiInvestmentsTitle => 'Baki & Investments';

  @override
  String get addDeal => 'New Deal';

  @override
  String get kindBakiLent => 'Baki Lent';

  @override
  String get kindBakiBorrowed => 'Baki Borrowed';

  @override
  String get kindInvestmentGiven => 'Investment Given';

  @override
  String get kindCapitalTaken => 'Capital Taken';

  @override
  String get recordProfit => 'Record Profit';

  @override
  String get payProfitShare => 'Pay Profit Share';

  @override
  String get topUpCapital => 'Top-Up';

  @override
  String get returnPrincipal => 'Return Principal';

  @override
  String get recordLossWriteOff => 'Record Loss / Write-Off';

  @override
  String get statusOpen => 'OPEN';

  @override
  String get statusSettled => 'SETTLED';
}
