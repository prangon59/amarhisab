# Project Progress — Amar Hisab

**Current Phase:** Phase 3 — Milestone 2 Complete (Awaiting Approval to Start Milestone 3)  
**Last Updated:** 2026-12-18

## Phase Status
- [x] **Phase 0: Discovery** — Approved (2026-12-16)
- [x] **Phase 1: PRD (`docs/PRD.md` v1.2)** — Approved (2026-12-16)
- [x] **Phase 2: Architecture (`docs/ARCHITECTURE.md`) & Design (`docs/DESIGN.md` v2.0 + Interactive Mockups)** — Approved (2026-12-17)
- [ ] **Phase 3: Plan & Build** — In Progress (Milestone 0 verified)
- [ ] **Phase 4: Release (`v1.0.0`)** — Pending

## Milestone Tracker
- [x] **Milestone 0:** Windows Flutter `3.50.3` + Android SDK `36.0.0` (`adb 37.0.3`) installed on `D:\dev\`, `flutter doctor` Android toolchain green, Git repo initialized with strict `.gitignore`, `README.md`, `CHANGELOG.md`, `LICENSE`
- [x] **Milestone 1:** Flutter app scaffolded (`com.amarhisab.app`, `minSdk 26`), bundled offline `Plus Jakarta Sans`, `AppLocalizations` (`app_en.arb`), Electric Indigo & Violet + Pure Spring Green/Bold Red design system (Light & Dark), 4-tab Floating Blurred Bottom Dock (`GoRouter`), live Book Switcher, privacy balance mask, interactive calculator keypad preview sheet, 0 analyzer issues, 5/5 widget tests passing, debug APK built
- [x] **Milestone 2:** Pure 64-bit integer `MoneyFormatter` (South Asian `1,00,000.00` & Intl), `MoneyExpression`, timezone-safe `LocalDate` & `PeriodCalculator` (custom month start, Saturday week, `anchor_day=31`), Drift SQLite `v1` schema (all 8 tables, explicit FKs/CHECKs, 7 partial indexes, `drift_schema_v1.json`, WAL + `PRAGMA foreign_keys = ON`), idempotent `DatabaseSeeder` (`Personal` & `Business` books + 33 curated categories), reactive DAOs (`SettingsDao`, `BooksDao`, `LedgerDao`), live SQLite wiring for Book/Theme/Privacy persistence, 0 analyzer issues, 21/21 automated tests passing (including PRD `M-12` Aunt + Friend scenario)
- [ ] **Milestone 3:** Onboarding, Separate Books, Accounts (Wallets) & Categories
- [ ] **Milestone 4:** Fast Transactions (`<10s`), Transfers (+ Fee), 5s Undo, Dashboard v1 & History
- [ ] **Milestone 5:** Baki & Investments (`obligations`) + Dashboard True Net Worth
- [ ] **Milestone 6:** Reports, Charts, Monthly Budgets & Recurring Transactions
- [ ] **Milestone 7:** Offline Backup, AES-256 Encryption, Safe Restore, CSV Export & Backup Reminders
- [ ] **Milestone 8:** App Lock (PIN & Biometric), Settings Polish & Edge-Case Hardening
- [ ] **Phase 4:** Final Branding, Icon/Splash, Full QA Pass & Signed GitHub Release `v1.0.0`
