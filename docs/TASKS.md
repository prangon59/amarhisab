# Milestone Plan & Task Roadmap — Amar Hisab

**Document Version:** 1.0  
**Target:** v1.0.0 Release (Signed Android APK on GitHub Releases; cross-platform Flutter codebase)  
**Workflow Rule:** Each milestone ends in a **runnable app** verified with `flutter analyze`, `flutter test`, and live app run, followed by updating `README.md`, `docs/PROGRESS.md`, `docs/DECISIONS.md`, `CHANGELOG.md`, a manual test checklist, and a suggested commit message for approval.

---

## Prerequisite: Milestone 0 — Dev Environment & Repository Foundation
**Goal:** Working Flutter + Android SDK toolchain on Windows (ready for emulator & Samsung Galaxy S9+ USB debugging), Git repository initialized with strict `.gitignore`, and day-one documentation (`README.md`, `docs/PROGRESS.md`, `docs/DECISIONS.md`, `CHANGELOG.md`, `LICENSE`).

- Verify/install Flutter SDK (stable) & Android SDK (`platform-tools` / `adb`, build-tools, Android API 35, Android 8.0 API 26 minSdk target).
- Confirm `flutter doctor` passes cleanly for Android development.
- Initialize Git repo, strict `.gitignore` (blocks keystores `*.jks`, `*.keystore`, `key.properties`, `*.ahbackup`, local `.env`/secrets), MIT `LICENSE`, and initial `README.md`.
- Guide user through GitHub repo creation & first push (only after explicit approval).

---

## Milestone 1 — App Shell, Design System & Localization Skeleton
**Goal:** Runnable Flutter app implementing the approved **Electric Indigo & Violet** + **Pure Spring Green / Bold Red** modern design system (Light / Dark / System), bundled offline `Plus Jakarta Sans` font, localization (`l10n/app_en.arb`), and 4-tab **Floating Blurred Bottom Dock** shell (`Dashboard`, `History`, `Reports & Budgets`, `More`) with glowing `+` CTA.

- Scaffold Flutter app (`com.amarhisab.app`, minSdk 26) with approved packages.
- Build theme tokens (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_theme.dart`) and reusable modern widgets (`MeshHeroCard`, `FloatingNavDock`, `PrimaryGradientButton`, `ModernProgressBar`, `EmptyStateView`).
- Configure `l10n.yaml` + `app_en.arb` (zero hardcoded strings).
- Wire `GoRouter` 4-tab shell + working theme toggle in Settings preview.
- **Verification:** `flutter analyze`, widget tests for theme & navigation, run app on emulator / Galaxy S9+.

---

## Milestone 2 — Core Domain Engine & Offline SQLite Database (Drift)
**Goal:** Rock-solid financial foundation with zero floating-point money math, versioned Drift SQLite schema (`PRAGMA user_version = 1`, WAL mode, foreign keys ON), seeded default `Personal` & `Business` books + curated categories, and reactive Riverpod DAOs.

- Pure Dart domain engines:
  - `MoneyFormatter` (64-bit integer minor units, South Asian `1,00,000.00` & International `100,000.00`, strict input parser + calculator expression evaluator).
  - `PeriodCalculator` (custom `first_day_of_month` 1–28 & `first_day_of_week` default Saturday).
- Drift SQLite schema (all 8 tables from PRD §7 + all partial indexes) & schema snapshot (`schema_v1.json`) for future migration verification.
- Seed service creating `Personal` & `Business` books with tailored default expense & income categories.
- **Verification:** `flutter analyze`, comprehensive pure Dart + real in-memory SQLite unit tests (`flutter test`), app launches cleanly backed by live SQLite.

---

## Milestone 3 — Onboarding, Separate Books, Accounts (Wallets) & Categories
**Goal:** Complete first-run experience and workspace management.

- **Onboarding (3 steps):** Currency picker (default BDT `৳`), format preview (`1,00,000.00`, `DD/MM/YYYY`), initial wallet balances + offline-storage warning. Never reappears after completion.
- **Books Management & 1-Tap Switcher:** Switch between `Personal`, `Business`, and custom books from Dashboard header; create, rename, delete (blocked on last book). Strict per-book isolation.
- **Accounts (Wallets):** Cash, Bank, Mobile Wallet (bKash/Nagad/Rocket), Savings with opening balance; add, edit, archive (blocks deleting last active wallet or hard-deleting wallet with history).
- **Categories:** Expense & Income tabs, curated defaults + unlimited custom categories (name, icon, color), archive or reassign-before-delete dialog (zero orphans).
- **Verification:** `flutter analyze`, SQLite isolation & category-reassign tests, widget tests, live run on device.

---

## Milestone 4 — Fast Transactions (`<10s`), Transfers (+ Fee), Undo & History
**Goal:** Daily core loop—log any expense, income, or transfer in under 10 seconds and inspect/search full history.

- **Add / Edit Transaction Sheet (`<10s`):** Pill mode selector (`Expense | Income | Transfer`), custom tactile calculator keypad, frequent-first category grid, smart default account + Today date, optional note.
- **Transfers with Optional Fee:** Same-book, different-account enforcement; optional transfer fee deducted from source account & counted under *Transfer Fees* while principal stays excluded from Income/Expense.
- **Delete with 5-Second Undo Snackbar:** Soft-delete during Undo window, atomic restore on Undo, permanent purge on dismiss/app start.
- **Dashboard v1 (Live Data):** Mesh Hero Card showing live Liquid Balance + Privacy Eye toggle, current period Income & Expense cards, Wallets horizontal strip, Recent Transactions.
- **Transaction History:** Date-grouped list, case-insensitive search (note, category, person), multi-filters (type, category, account, date range), sort (newest, oldest, highest, lowest).
- **Verification:** `flutter analyze`, ledger math + transfer fee + Undo + search/filter SQLite tests, `<10s` widget flow test, live run on device.

---

## Milestone 5 — Baki & Investments (`obligations`) + Dashboard True Net Worth
**Goal:** Complete support for Baki loans, informal profit-sharing investments (Friend), pooled capital (Aunt), and live True Net Worth.

- **Baki & Investments Screen + Deal Detail:** Summary cards (`Out: Invested + Lent`, `In: Capital Held + Borrowed`, `Net Position`), `All / Baki / Investments` & `Open / Settled` filters, Deal Hero Card with live active principal, % returned bar, and lifetime profit stats.
- **Full Financial Flows (All Atomic):**
  - Create new deal (updates wallet) OR **Pre-existing ("Opening") deal** (`is_opening = 1`, doesn't touch today's wallet).
  - **Record Variable Profit** (`profit_in` / `profit_out`) with optional **"Reinvest into Principal"** toggle (atomic `batch_id` pair).
  - **Top-Up Capital** (reopens settled deal cleanly).
  - **Partial or Full Return Principal (+ Optional Profit in 1 Step):** e.g., `৳2L` partial return or `৳4.25L` (`৳4L` principal + `৳25k` profit) atomic `batch_id` insert; blocks over-principal with helpful hint; auto-settles at `৳0` and reopens if deleted/undone.
  - **Record Loss / Write-Off** (`principal_loss` / `principal_forgiven`, non-cash settlement).
- **Dashboard True Net Worth Strip:** Auto-displays `True Net Worth = Liquid + External Assets − Liabilities` inside the frosted-glass Hero pill whenever active obligations exist.
- **Verification:** `flutter analyze`, automated end-to-end SQLite test running the **exact Aunt (`৳5L`) + Friend (`৳4L`) + partial `৳2L` returns + variable profit + 1-step `৳4.25L` + reinvest + opening + loss** scenarios from PRD `M-12`, live run on device.

---

## Milestone 6 — Reports, Charts, Monthly Budgets & Recurring Transactions
**Goal:** Spending insights, proactive budget guardrails, and effortless automated fixed bills.

- **Reports:** Period navigator (`◀ Dec 2026 ▶`), 1-tap `Include Investment Profit / Shares` filter toggle, 6-month Spring Green vs. Bold Red pill-capped Cashflow Bar Chart (`fl_chart`), Category Spending Donut + gradient breakdown list (including Transfer Fees).
- **Monthly Category Budgets:** Set monthly cap per expense category, warning threshold (default 80%), thick gradient progress bars (`On Track`, `Alert`, `Over`), 1-tap `Copy from last month`, and Dashboard Budget Alert highlights when `≥ warning%`.
- **Recurring Transactions:** Daily / Weekly / Monthly / Yearly schedules (income, expense, transfer), `anchor_day` month-end clamping (`31` → Feb 28/29 → Mar 31), automatic duplicate-proof catch-up on app open/day rollover with summary toast, pause/resume/edit future only, and account-archive guard warning.
- **Verification:** `flutter analyze`, period/budget/recurring clamping & duplicate-protection tests, widget tests, live run on device.

---

## Milestone 7 — Offline Backup, AES-256 Encryption, Safe Restore, CSV Export & Reminders
**Goal:** Bulletproof user data ownership and portability.

- **`.ahbackup` Export:** Versioned envelope (`format_version: 1`, `schema_version: 1`), SHA-256 checksum, optional **AES-256-GCM + PBKDF2-HMAC-SHA256** encryption (run in isolate), exported outside app private storage via Android SAF / Share sheet.
- **Safe Restore Pipeline:** File picker → parse & decrypt in memory → checksum & FK validation → forward backup migration hook (`v1 → future`) → **Restore Preview Dialog** (counts & verified balances per book) → explicit overwrite confirmation → atomic SQLite transaction with 100% rollback on failure.
- **Backup Reminder Banner:** Non-intrusive Dashboard reminder after 14 days / 25 transactions (or first 5 entries with zero backups), with 1-tap Backup & Snooze.
- **CSV Export:** RFC-4180 UTF-8 (with BOM) `.csv` export for active book (all or filtered period) saved/shared outside private storage.
- **Verification:** `flutter analyze`, automated tests (plain + encrypted round-trip, wrong password, corrupted/truncated file leaves existing data untouched, simulated `v1 → v2` migration, CSV escaping), plus **mandatory manual Export → Uninstall → Reinstall → Import test** on Samsung Galaxy S9+.

---

## Milestone 8 — App Lock (PIN & Biometric), Settings Polish & Edge-Case Hardening
**Goal:** Complete privacy controls and full Preferences experience.

- **App Lock:** Optional 4-digit PIN (salted PBKDF2 hash stored strictly in Android Keystore / iOS Keychain—never in SQLite or backups), 30s lockout cooldown after 5 failed attempts, optional Biometric unlock (Galaxy S9+ fingerprint) with PIN fallback, background lock timeout, and `FLAG_SECURE` recent-apps privacy masking when locked.
- **Full Settings Screen:** Theme (Light / Dark / System), Currency (with non-conversion warning dialog), Number Format (`1,00,000.00` ↔ `100,000.00`), Date Format, First Day of Week, First Day of Month, App Lock controls, About & MIT License.
- **Empty, Loading & Error States Audit:** Verify every screen and list handles empty data, invalid inputs, and `1.3×` font scaling cleanly on `360 dp` viewport.
- **Verification:** `flutter analyze`, PIN hash/cooldown & settings tests, live Galaxy S9+ fingerprint & scaling verification.

---

## Phase 4 — Final Verification, Branding & Signed Release (`v1.0.0`)
- Confirm final app display name & Package ID (opportunity to rebrand before first public release).
- Generate adaptive App Icon & Native Launch Splash Screen.
- Full end-to-end QA pass against every acceptance criterion `M-01` through `M-18` in `docs/PRD.md`, including cold start `< 1.5s`, `5,000+` transaction scroll smoothness, and **Export → Uninstall → Reinstall → Import**.
- Generate Android release keystore (kept strictly outside Git), build signed release APK (`flutter build apk --release`), verify install on Samsung Galaxy S9+, and publish GitHub Release `v1.0.0` (after explicit approval).
