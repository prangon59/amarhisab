# Project Progress — Amar Hisab

**Current Phase:** Phase 3 Complete (All Milestones M0–M8 Built & Verified) — Ready for User Phone Testing & Phase 4 Release  
**Last Updated:** 2026-12-18

## Phase Status
- [x] **Phase 0: Discovery** — Approved (2026-12-16)
- [x] **Phase 1: PRD (`docs/PRD.md` v1.2)** — Approved (2026-12-16)
- [x] **Phase 2: Architecture (`docs/ARCHITECTURE.md`) & Design (`docs/DESIGN.md` v2.0 + Interactive Mockups)** — Approved (2026-12-17)
- [x] **Phase 3: Plan & Build** — All 9 Milestones (`M0`–`M8`) complete, `0` analyzer issues, `31/31` automated tests passing, complete Android APK built
- [ ] **Phase 4: Release (`v1.0.0`)** — Pending user phone QA, final brand/package confirmation, app icon/splash, signed release APK & GitHub Release

## Milestone Tracker
- [x] **Milestone 0:** Windows Flutter `3.50.3` + Android SDK `36.0.0` (`adb 37.0.3`) installed on `D:\dev\`, `flutter doctor` Android toolchain green, Git repo initialized with strict `.gitignore`, `README.md`, `CHANGELOG.md`, `LICENSE`
- [x] **Milestone 1:** Flutter app scaffolded (`com.amarhisab.app`, `minSdk 26`), bundled offline `Plus Jakarta Sans`, `AppLocalizations`, Electric Indigo & Violet + Pure Spring Green/Bold Red design system (Light & Dark), 4-tab Floating Blurred Bottom Dock (`GoRouter`)
- [x] **Milestone 2:** Pure 64-bit integer `MoneyFormatter` & `MoneyExpression`, `LocalDate` & `PeriodCalculator`, Drift SQLite `v1` schema (8 tables, explicit FKs/CHECKs, 7 indexes, `drift_schema_v1.json`, WAL mode), `DatabaseSeeder`, reactive DAOs
- [x] **Milestone 3 (Sprint A):** 3-step Onboarding wizard, Books Management & 1-tap Switcher, Accounts/Wallets Management, Categories Management (custom icon/color + atomic Reassign & Delete)
- [x] **Milestone 4 (Sprint A):** Full `<10s` Add/Edit Transaction sheet with calculator keypad & frequent-first categories, Transfers with optional fee, 5-second Undo snackbar, Live Dashboard, Search/Filter/Sort History
- [x] **Milestone 5 (Sprint A):** Full Baki & Investments (`obligations`) screens + Deal Detail (4 types, opening deals, variable profit, reinvested profit, top-up, partial & full 1-step Return Principal + Profit, Loss/Write-Off) + live Dashboard **True Net Worth** strip
- [x] **Milestone 6 (Sprint B):** `fl_chart` 6-month Cashflow Bar Chart & Category Donut (+ 1-tap Living-Only toggle), Monthly Category Budgets (80% warning, 100%+ over, Copy last month, Dashboard alerts), Recurring Transactions (auto catch-up on launch/resume, `anchor_day=31` clamping, duplicate-proof)
- [x] **Milestone 7 (Sprint B):** Offline `.ahbackup` export/import with SHA-256 checksum & optional AES-256-GCM encryption (PBKDF2 in isolate), forward backup migrations (`v0→v1`), Restore Preview Dialog, atomic SQLite rollback, Dashboard Backup Reminder Banner, RFC-4180 UTF-8 BOM CSV export (Transactions + Baki Summary)
- [x] **Milestone 8 (Sprint B):** Optional 4-digit PIN lock (salted PBKDF2 hash in Android Keystore, 5-attempt 30s lockout) + Biometric unlock (`FlutterFragmentActivity` + `USE_BIOMETRIC`), Full Settings screen, complete Android debug APK built & verified
- [ ] **Phase 4:** Final Branding, Adaptive App Icon & Splash, Full Galaxy S9+ QA Pass, Signed Release APK & GitHub Release `v1.0.0`
