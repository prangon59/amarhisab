import 'package:amar_hisab/app/app.dart';
import 'package:amar_hisab/app/theme/app_colors.dart';
import 'package:amar_hisab/core/widgets/modern_progress_bar.dart';
import 'package:amar_hisab/data/database/app_database.dart';
import 'package:amar_hisab/data/database/database_providers.dart';
import 'package:amar_hisab/data/database/seed/database_seeder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<AppDatabase> createSeededDb() async {
    final db = AppDatabase.inMemory();
    await DatabaseSeeder.seedIfNeeded(db);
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
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> disposeDb(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  }

  testWidgets('Dashboard boots SQLite, switches books & persists privacy mask', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await createSeededDb();
    await tester.pumpWidget(buildTestApp(db));
    await pumpUi(tester);

    // Seeded default book is Personal and balance is visible
    expect(find.text('Personal'), findsOneWidget);
    expect(find.text('৳ 0.00'), findsWidgets);

    // Toggle balance privacy mask (persisted to SQLite app_settings)
    await tester.tap(find.byKey(const Key('privacy_toggle_button')));
    await pumpUi(tester);
    expect(find.text('৳ ••••••'), findsWidgets);
    expect((await db.settingsDao.getPreferences()).hideBalances, isTrue);

    // Switch Personal -> Business via Book Switcher sheet
    await tester.tap(find.byKey(const Key('book_switcher_pill')));
    await pumpUi(tester);
    await tester.tap(find.byKey(const Key('book_option_business')));
    await pumpUi(tester);
    expect(find.text('Business'), findsOneWidget);

    await disposeDb(tester, db);
  });

  testWidgets('4-tab dock navigation and SQLite-persisted Dark theme switching work cleanly', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await createSeededDb();
    await tester.pumpWidget(buildTestApp(db));
    await pumpUi(tester);

    // Tab 1: History
    await tester.tap(find.byKey(const Key('dock_tab_1')));
    await pumpUi(tester);
    expect(find.text('Your ledger is clean'), findsOneWidget);

    // Tab 2: Reports & Budgets toggle
    await tester.tap(find.byKey(const Key('dock_tab_2')));
    await pumpUi(tester);
    expect(find.text('No chart data yet'), findsOneWidget);
    await tester.tap(find.byKey(const Key('segment_budgets')));
    await pumpUi(tester);
    expect(find.text('No monthly budgets set'), findsOneWidget);

    // Tab 3: More + Live Dark Theme switch persisted to SQLite
    await tester.tap(find.byKey(const Key('dock_tab_3')));
    await pumpUi(tester);
    await tester.tap(find.byKey(const Key('theme_dark_btn')));
    await pumpUi(tester);

    final scaffoldContext = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
    expect(
      Theme.of(scaffoldContext).extension<AppColorTokens>()?.primary,
      AppColorTokens.dark.primary,
    );
    expect((await db.settingsDao.getPreferences()).themeMode, ThemeMode.dark);

    await disposeDb(tester, db);
  });

  testWidgets('Quick entry calculator keypad evaluates integer expression 120 + 45 = 165', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = await createSeededDb();
    await tester.pumpWidget(buildTestApp(db));
    await pumpUi(tester);

    await tester.tap(find.byKey(const Key('dock_add_button')));
    await pumpUi(tester);

    for (final key in ['1', '2', '0', '+', '4', '5', '=']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }

    expect(find.text('৳ 165'), findsOneWidget);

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
