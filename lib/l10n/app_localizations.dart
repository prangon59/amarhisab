import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Amar Hisab'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @navAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get navAddTooltip;

  /// No description provided for @bookPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get bookPersonal;

  /// No description provided for @bookBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get bookBusiness;

  /// No description provided for @switchBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch Book'**
  String get switchBookTitle;

  /// No description provided for @switchBookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Each book keeps its own wallets, categories, budgets, reports, and Baki completely separate.'**
  String get switchBookSubtitle;

  /// No description provided for @bookActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get bookActiveBadge;

  /// No description provided for @liquidBalance.
  ///
  /// In en, this message translates to:
  /// **'Liquid Balance'**
  String get liquidBalance;

  /// No description provided for @trueNetWorth.
  ///
  /// In en, this message translates to:
  /// **'True Net Worth'**
  String get trueNetWorth;

  /// No description provided for @walletsCountZero.
  ///
  /// In en, this message translates to:
  /// **'0 wallets set up'**
  String get walletsCountZero;

  /// No description provided for @hideBalancesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide balances'**
  String get hideBalancesTooltip;

  /// No description provided for @showBalancesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show balances'**
  String get showBalancesTooltip;

  /// No description provided for @monthlyIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get monthlyIncome;

  /// No description provided for @monthlyExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get monthlyExpense;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// No description provided for @walletsTitle.
  ///
  /// In en, this message translates to:
  /// **'Wallets'**
  String get walletsTitle;

  /// No description provided for @recentActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Activity'**
  String get recentActivityTitle;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// No description provided for @emptyWalletsTitle.
  ///
  /// In en, this message translates to:
  /// **'No wallets in this book yet'**
  String get emptyWalletsTitle;

  /// No description provided for @emptyWalletsBody.
  ///
  /// In en, this message translates to:
  /// **'Add your Cash, Bank, bKash, Nagad, or Savings wallet to start tracking accurate balances.'**
  String get emptyWalletsBody;

  /// No description provided for @addWalletCta.
  ///
  /// In en, this message translates to:
  /// **'Add Wallet'**
  String get addWalletCta;

  /// No description provided for @emptyTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get emptyTransactionsTitle;

  /// No description provided for @emptyTransactionsBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button below to log an expense, income, or transfer in under 10 seconds.'**
  String get emptyTransactionsBody;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes, categories, wallets, or person...'**
  String get historySearchHint;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching transactions'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add your first transaction or adjust your search and filter chips.'**
  String get historyEmptyBody;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports & Budgets'**
  String get reportsTitle;

  /// No description provided for @tabReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get tabReports;

  /// No description provided for @tabBudgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get tabBudgets;

  /// No description provided for @reportsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports unlock in Sprint B'**
  String get reportsEmptyTitle;

  /// No description provided for @reportsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Your real transactions are already saved in SQLite—monthly bar charts and category donuts connect in Milestone 6.'**
  String get reportsEmptyBody;

  /// No description provided for @budgetsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly budgets unlock in Sprint B'**
  String get budgetsEmptyTitle;

  /// No description provided for @budgetsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Category spending caps with 80% alerts and over-budget warnings connect in Milestone 6.'**
  String get budgetsEmptyBody;

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTitle;

  /// No description provided for @toolsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get toolsSectionTitle;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @activeBookLabel.
  ///
  /// In en, this message translates to:
  /// **'Active Workspace'**
  String get activeBookLabel;

  /// No description provided for @privacyPromiseTitle.
  ///
  /// In en, this message translates to:
  /// **'100% Offline & Private'**
  String get privacyPromiseTitle;

  /// No description provided for @privacyPromiseBody.
  ///
  /// In en, this message translates to:
  /// **'Zero accounts, zero cloud tracking, and zero internet permission. Your financial records stay strictly on your device.'**
  String get privacyPromiseBody;

  /// No description provided for @quickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get quickAddTitle;

  /// No description provided for @editTxTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction'**
  String get editTxTitle;

  /// No description provided for @modeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get modeExpense;

  /// No description provided for @modeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get modeIncome;

  /// No description provided for @modeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get modeTransfer;

  /// No description provided for @keypadHint.
  ///
  /// In en, this message translates to:
  /// **'Fast Entry · Built-in Calculator'**
  String get keypadHint;

  /// No description provided for @transferFeeHint.
  ///
  /// In en, this message translates to:
  /// **'Transfers are excluded from Income & Expense. Optional transfer fees log under Transfer Fees.'**
  String get transferFeeHint;

  /// No description provided for @clearKey.
  ///
  /// In en, this message translates to:
  /// **'C'**
  String get clearKey;

  /// No description provided for @donePreviewButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get donePreviewButton;

  /// No description provided for @keypadPreviewToast.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get keypadPreviewToast;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'UNDO'**
  String get undo;

  /// No description provided for @txDeletedUndo.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get txDeletedUndo;

  /// No description provided for @batchDeletedUndo.
  ///
  /// In en, this message translates to:
  /// **'Linked return + profit deleted'**
  String get batchDeletedUndo;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Amar Hisab'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Track daily cash, bank, bKash/Nagad, Business books, and Baki & Investments in under 10 seconds—100% offline on your phone.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingOfflineWarning.
  ///
  /// In en, this message translates to:
  /// **'Offline-first reminder: No cloud copy is kept. Uninstalling the app deletes local data unless you export a backup first.'**
  String get onboardingOfflineWarning;

  /// No description provided for @onboardingCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Currency & Format'**
  String get onboardingCurrencyTitle;

  /// No description provided for @onboardingCurrencySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your primary currency and number formatting. You can update these anytime in Settings.'**
  String get onboardingCurrencySubtitle;

  /// No description provided for @onboardingWalletsTitle.
  ///
  /// In en, this message translates to:
  /// **'Set Up Your First Wallets'**
  String get onboardingWalletsTitle;

  /// No description provided for @onboardingWalletsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter starting balances for your Personal book (leave 0 if unsure—you can edit anytime).'**
  String get onboardingWalletsSubtitle;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingNext;

  /// No description provided for @onboardingBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBack;

  /// No description provided for @onboardingFinish.
  ///
  /// In en, this message translates to:
  /// **'Start Tracking'**
  String get onboardingFinish;

  /// No description provided for @booksTitle.
  ///
  /// In en, this message translates to:
  /// **'Books (Workspaces)'**
  String get booksTitle;

  /// No description provided for @addBook.
  ///
  /// In en, this message translates to:
  /// **'New Book'**
  String get addBook;

  /// No description provided for @renameBook.
  ///
  /// In en, this message translates to:
  /// **'Rename Book'**
  String get renameBook;

  /// No description provided for @deleteBook.
  ///
  /// In en, this message translates to:
  /// **'Delete Book'**
  String get deleteBook;

  /// No description provided for @accountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts & Wallets'**
  String get accountsTitle;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add Wallet'**
  String get addAccount;

  /// No description provided for @editAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit Wallet'**
  String get editAccount;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add Category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit Category'**
  String get editCategory;

  /// No description provided for @bakiInvestmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Baki & Investments'**
  String get bakiInvestmentsTitle;

  /// No description provided for @addDeal.
  ///
  /// In en, this message translates to:
  /// **'New Deal'**
  String get addDeal;

  /// No description provided for @kindBakiLent.
  ///
  /// In en, this message translates to:
  /// **'Baki Lent'**
  String get kindBakiLent;

  /// No description provided for @kindBakiBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Baki Borrowed'**
  String get kindBakiBorrowed;

  /// No description provided for @kindInvestmentGiven.
  ///
  /// In en, this message translates to:
  /// **'Investment Given'**
  String get kindInvestmentGiven;

  /// No description provided for @kindCapitalTaken.
  ///
  /// In en, this message translates to:
  /// **'Capital Taken'**
  String get kindCapitalTaken;

  /// No description provided for @recordProfit.
  ///
  /// In en, this message translates to:
  /// **'Record Profit'**
  String get recordProfit;

  /// No description provided for @payProfitShare.
  ///
  /// In en, this message translates to:
  /// **'Pay Profit Share'**
  String get payProfitShare;

  /// No description provided for @topUpCapital.
  ///
  /// In en, this message translates to:
  /// **'Top-Up'**
  String get topUpCapital;

  /// No description provided for @returnPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Return Principal'**
  String get returnPrincipal;

  /// No description provided for @recordLossWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Record Loss / Write-Off'**
  String get recordLossWriteOff;

  /// No description provided for @statusOpen.
  ///
  /// In en, this message translates to:
  /// **'OPEN'**
  String get statusOpen;

  /// No description provided for @statusSettled.
  ///
  /// In en, this message translates to:
  /// **'SETTLED'**
  String get statusSettled;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
