# Project Progress — Amar Hisab

**Current Phase:** Phase 3 — Sprint A (Milestones 3, 4 & 5) Complete (Awaiting Approval for Sprint B: M6–M8)  
**Last Updated:** 2026-12-18

## Phase Status
- [x] **Phase 0: Discovery** — Approved (2026-12-16)
- [x] **Phase 1: PRD (`docs/PRD.md` v1.2)** — Approved (2026-12-16)
- [x] **Phase 2: Architecture (`docs/ARCHITECTURE.md`) & Design (`docs/DESIGN.md` v2.0 + Interactive Mockups)** — Approved (2026-12-17)
- [ ] **Phase 3: Plan & Build** — In Progress (Sprint A / M0–M5 complete & verified)
- [ ] **Phase 4: Release (`v1.0.0`)** — Pending

## Milestone Tracker
- [x] **Milestone 0:** Windows Flutter `3.50.3` + Android SDK `36.0.0` (`adb 37.0.3`) installed on `D:\dev\`, `flutter doctor` Android toolchain green, Git repo initialized with strict `.gitignore`, `README.md`, `CHANGELOG.md`, `LICENSE`
- [x] **Milestone 1:** Flutter app scaffolded (`com.amarhisab.app`, `minSdk 26`), bundled offline `Plus Jakarta Sans`, `AppLocalizations`, Electric Indigo & Violet + Pure Spring Green/Bold Red design system (Light & Dark), 4-tab Floating Blurred Bottom Dock (`GoRouter`)
- [x] **Milestone 2:** Pure 64-bit integer `MoneyFormatter` & `MoneyExpression`, `LocalDate` & `PeriodCalculator`, Drift SQLite `v1` schema (8 tables, explicit FKs/CHECKs, 7 indexes, `drift_schema_v1.json`, WAL mode), `DatabaseSeeder`, reactive DAOs
- [x] **Milestone 3 (Sprint A):** 3-step Onboarding wizard (currency, format preview, starter wallets + offline notice), Books Management & 1-tap Switcher, Accounts/Wallets Management (add/edit/archive/delete guards), Categories Management (custom icon/color + atomic Reassign & Delete)
- [x] **Milestone 4 (Sprint A):** Full `<10s` Add/Edit Transaction sheet with calculator keypad & frequent-first categories, Transfers with optional fee (excluded from Income/Expense), 5-second Undo snackbar (atomic for `batch_id` pairs), Live Dashboard (wallets strip + recent activity), Search/Filter/Sort History
- [x] **Milestone 5 (Sprint A):** Full Baki & Investments (`obligations`) screens + Deal Detail (4 types, pre-existing opening deals, variable profit received/paid, reinvested profit, top-up, partial & full 1-step Return Principal + Profit, non-cash Loss/Write-Off) + live Dashboard **True Net Worth** strip
- [ ] **Milestone 6 (Sprint B):** Reports, Charts, Monthly Budgets & Recurring Transactions
- [ ] **Milestone 7 (Sprint B):** Offline Backup, AES-256 Encryption, Safe Restore, CSV Export & Backup Reminders
- [ ] **Milestone 8 (Sprint B):** App Lock (PIN & Biometric), Settings Polish & Edge-Case Hardening (+ Android APK build)
- [ ] **Phase 4:** Final Branding, Icon/Splash, Full QA Pass & Signed GitHub Release `v1.0.0`
