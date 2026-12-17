# Changelog — Amar Hisab

All notable changes to this project will be documented in this file.  
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Semantic Versioning.

## [Unreleased]

### Added
- Phase 0 Discovery & Product Requirements Document (`docs/PRD.md` v1.2) covering Personal & Business Books, Wallets, Transfers with fees, Monthly Budgets, Recurring Transactions, Baki & Investments with True Net Worth, Offline AES-256 Encrypted Backups, CSV Export, and PIN/Biometric App Lock.
- Phase 2 Architecture (`docs/ARCHITECTURE.md`) for Flutter + Riverpod + GoRouter + Drift SQLite WAL.
- Phase 2 Design System (`docs/DESIGN.md` v2.0) — Electric Indigo & Violet + Pure Spring Green & Bold Red modern fintech UI (Light & Dark, WCAG AA).
- Phase 3 Milestone Roadmap (`docs/TASKS.md`), Decisions Log (`docs/DECISIONS.md`), Progress Tracker (`docs/PROGRESS.md`), strict `.gitignore`, MIT `LICENSE`, and `README.md`.
- Milestone 0 dev environment verified on Windows (`Flutter 3.50.3`, `Dart 3.14.3`, `Android SDK 36.0.0`, `adb 37.0.3` on `D:\dev\`) and local Git repository initialized on `main`.
- **Milestone 1:** Scaffolded Flutter app (`com.amarhisab.app`, Android API 26+, iOS-ready), bundled offline `Plus Jakarta Sans` font, configured `l10n.yaml` + `lib/l10n/app_en.arb`, implemented Electric Indigo & Violet + Pure Spring Green / Bold Red Light & Dark design system (`AppColorTokens`, `MeshHeroCard`, `ModernCard`, `PrimaryGradientButton`, `ModernProgressBar`, `FloatingNavDock`, `EmptyStateView`), 4-tab `GoRouter` shell (`Dashboard`, `History`, `Reports & Budgets`, `More`), live Book Switcher, privacy balance mask, live System/Light/Dark theme switcher, and interactive integer-safe calculator keypad preview sheet. Verified with `flutter analyze` (0 issues), `flutter test` (5/5 passing including `360×740` @ `1.3×` text scale), and `flutter build apk --debug`.
- **Milestone 2:** Built pure 64-bit integer `MoneyFormatter` (South Asian & International grouping, strict input parser), `MoneyExpression` integer calculator, timezone-safe `LocalDate` & `PeriodCalculator` (custom `first_day_of_month`, Saturday week start, `anchor_day` clamping), Drift SQLite `v1` database (all 8 PRD tables, explicit SQLite `FOREIGN KEY` & `CHECK` constraints, 7 partial indexes, WAL mode, `drift_schemas/drift_schema_v1.json`), idempotent `DatabaseSeeder` (`Personal` & `Business` books + 33 curated categories), and reactive DAOs (`SettingsDao`, `BooksDao`, `LedgerDao`). Wired live SQLite persistence into Dashboard & More screens. Verified with `flutter analyze` (0 issues), `flutter test` (21/21 passing including real SQLite FK cascades, transfer fees, and the full Aunt + Friend `M-12` financial suite), and debug APK build.
