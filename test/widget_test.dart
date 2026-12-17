import 'package:amar_hisab/app/app.dart';
import 'package:amar_hisab/app/theme/app_colors.dart';
import 'package:amar_hisab/core/widgets/modern_progress_bar.dart';
import 'package:amar_hisab/data/database/app_database.dart';
import 'package:amar_hisab/data/database/daos/settings_dao.dart';
import 'package:amar_hisab/data/database/database_providers.dart';
import 'package:amar_hisab/data/database/seed/database_seeder.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  Future<AppDatabase> createSeededDb({
    bool onboarded = true,
    bool withStarterWallets = true,
  }) async {
    final db = AppDatabase.inMemory();
    await DatabaseSeeder.seedIfNeeded(db);
    if (onboarded) {
      await db.settingsDao.setValue(SettingKeys.onboardingCompleted, 'true');
    }
    if (withStarterWallets) {
      final books = await db.booksDao.getActiveBooks();
      await db.accountsDao.createAccount(
        bookId: books.first.id,
        name: 'Cash',
        type: 'cash',
        openingBalanceMinor: 100000, // ৳1,000.00
        icon: 'payments',
        color: 0xFF16A34A,
      );
    }
    return db;
  }

  Widget buildTestApp(AppDatabase db, {double textScale = 1.0}) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        appBootstrapProvider.overrideWith((ref) async {}),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 740), // Samsung Galaxy S9+ logical viewport
          textScaler: TextScaler.linear(textScale),
        ),
        child: const AmarHisabApp(),
      ),
    );
  }

  Future<void> pumpUi(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> disposeDb(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  }

  testWidgets('Fresh install runs 3-step Onboarding and creates starter wallets', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await createSeededDb(onboarded: false, withStarterWallets: false);
    await tester.pumpWidget(buildTestApp(db));
    await pumpUi(tester);

    expect(find.text('Welcome to Amar Hisab'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_next_0')));
    await pumpUi(tester);

    expect(find.text('Currency & Format'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_next_1')));
    await pumpUi(tester);

    expect(find.text('Set Up Your First Wallets'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_next_2')));
    await pumpUi(tester);

    // Lands on Dashboard with onboarding completed & wallets persisted
    expect(find.text('Personal'), findsOneWidget);
    expect((await db.settingsDao.getPreferences()).onboardingCompleted, isTrue);
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final wallets = await db.accountsDao.getActiveByBook(personalId);
    expect(wallets.length, 3); // Cash, bKash, Bank

    await disposeDb(tester, db);
  });

  testWidgets('Dashboard boots SQLite, switches books & persists privacy mask', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await createSeededDb();
    await tester.pumpWidget(buildTestApp(db));
    await pumpUi(tester);

    expect(find.text('Personal'), findsOneWidget);
    expect(find.text('৳ 1,000.00'), findsWidgets);

    // Toggle balance privacy mask
    await tester.tap(find.byKey(const Key('privacy_toggle_button')));
    await pumpUi(tester);
    expect(find.text('৳ ••••••'), findsWidgets);
    expect((await db.settingsDao.getPreferences()).hideBalances, isTrue);

    // Switch Personal -> Business via Book Switcher sheet
    await tester.tap(find.byKey(const Key('book_switcher_pill')));
    await pumpUi(tester);
    await tester.tap(find.byKey(const Key('book_option_business_Business')));
    await pumpUi(tester);
    expect(find.text('Business'), findsOneWidget);

    await disposeDb(tester, db);
  });

  testWidgets('Fast <10s Add Expense via calculator updates live Dashboard balance in SQLite', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await createSeededDb();
    await tester.pumpWidget(buildTestApp(db));
    await pumpUi(tester);

    // Tap '+' FAB -> type 120 + 45 = -> tap Save
    await tester.tap(find.byKey(const Key('dock_add_button')));
    await pumpUi(tester);

    for (final key in ['1', '2', '0', '+', '4', '5', '=']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    expect(find.text('৳ 165'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tx_save_button')));
    await pumpUi(tester);

    // ৳1,000.00 - ৳165.00 = ৳835.00 live from SQLite!
    expect(find.text('৳ 835.00'), findsWidgets);

    await disposeDb(tester, db);
  });

  testWidgets('4-tab dock navigation and SQLite-persisted Dark theme work cleanly', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await createSeededDb();
    await tester.pumpWidget(buildTestApp(db));
    await pumpUi(tester);

    // Tab 1: History
    await tester.tap(find.byKey(const Key('dock_tab_1')));
    await pumpUi(tester);
    expect(find.text('No matching transactions'), findsOneWidget);

    // Tab 2: Reports & Budgets toggle
    await tester.tap(find.byKey(const Key('dock_tab_2')));
    await pumpUi(tester);
    await tester.tap(find.byKey(const Key('segment_budgets')));
    await pumpUi(tester);
    expect(find.text('Monthly budgets unlock in Sprint B'), findsOneWidget);

    // Tab 3: More + Live Dark Theme switch persisted to SQLite
    await tester.tap(find.byKey(const Key('dock_tab_3')));
    await pumpUi(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('theme_dark_btn')),
      200,
    );
    await tester.tap(find.byKey(const Key('theme_dark_btn')));
    await pumpUi(tester);

    final scaffoldContext = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
    expect((await db.settingsDao.getPreferences()).themeMode, ThemeMode.dark);

    await disposeDb(tester, db);
  });

  testWidgets('Zero layout overflow at 1.3x text scaling on 360x740 Galaxy S9+ viewport', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await createSeededDb();
    await tester.pumpWidget(buildTestApp(db, textScale: 1.3));
    await pumpUi(tester);
    expect(tester.takeException(), isNull);

    await disposeDb(tester, db);
  });

  testWidgets('ModernProgressBar renders cleanly for all 3 statuses', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light().copyWith(extensions: const [AppColorTokens.light]),
        home: const Scaffold(
          body: Column(
            children: [
              ModernProgressBar(fraction: 0.45, status: ProgressStatus.onTrack),
              ModernProgressBar(fraction: 0.84, status: ProgressStatus.warning),
              ModernProgressBar(fraction: 1.20, status: ProgressStatus.exceeded),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ModernProgressBar), findsNWidgets(3));
  });
}
