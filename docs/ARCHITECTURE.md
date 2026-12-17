# Architecture Document — Amar Hisab

**Document Version:** 1.0  
**Status:** Draft — Pending Approval  
**Framework:** Flutter (Dart, stable channel — 3.24+ / Dart 3.5+)  
**Cross-Platform Support:** Android 8.0+ (API 26+, shipped in v1.0) · iOS 13.0+ (same codebase, buildable on macOS/Xcode with zero rewrite)  
**Working App Name:** Amar Hisab *(centralized for effortless rebranding before release)*  
**Working Package ID:** `com.amarhisab.app` *(changeable freely before first Play Store / public APK release)*

---

## 1. Architectural Principles

1. **Offline-First & Zero Telemetry:** Every screen reads from and writes to a local SQLite database on the device. Zero network permissions are required in `AndroidManifest.xml` (no `INTERNET` permission in release builds).
2. **Ledger-First Single Source of Truth:** Account balances, active principals, True Net Worth, monthly income/expense totals, and budget progress are **always derived from `transactions` + `accounts.opening_balance_minor`**—never duplicated into mutable cached balance columns that can drift after edits, partial returns, or Undo.
3. **Exact 64-Bit Integer Money Math:** Every money value in Dart (`int`) and SQLite (`INTEGER`) is stored in minor units (e.g., paisa: `৳150.25` → `15025`). Floating-point `double` is strictly forbidden in domain calculations and database columns (only converted to display ratios for chart slice angles/percentages).
4. **Centralized Transactional Domain Layer:** Every financial write executes inside an atomic SQLite transaction (`BEGIN IMMEDIATE ... COMMIT`) via dedicated domain services. UI widgets never run raw SQL or compute financial invariants directly.
5. **Strict Feature Isolation & Future-Proofing:** Feature-first clean layering (`presentation` → `application` → `domain` → `data`) ensures v1.1 (Bangla UI) and v2.0 (receipt photos, subcategories, multi-currency, reminders, iOS build) attach additively without breaking v1 flows.
6. **Universal Mobile Compatibility:** Responsive layouts tested from compact phones (360 dp wide, e.g., Samsung Galaxy S9+) up to large phones/tablets, with graceful text scaling up to `1.3×` and zero platform-locked plugins (every plugin supports both Android and iOS).

---

## 2. High-Level Architecture

```mermaid
flowchart TB
    subgraph Presentation["Presentation Layer (Flutter UI)"]
        Screens["Feature Screens & Bottom Sheets"]
        Widgets["Shared Design System Widgets"]
        L10n["Localization (app_en.arb -> Bangla-ready)"]
    end

    subgraph Application["Application Layer (Riverpod Providers & Controllers)"]
        BookState["Active Book & Settings State"]
        Watchers["Reactive Stream Providers (Balances, Net Worth, History, Reports, Budgets)"]
        Controllers["Action Controllers (Add/Edit/Undo, Obligations, Backup, AppLock)"]
    end

    subgraph Domain["Domain Layer (Pure Dart — 100% Unit Testable)"]
        Money["MoneyFormatter & Integer Math Engine"]
        Period["Budget / Report Period Calculator"]
        LedgerRules["Financial Invariants (Balances, Net Worth, Principal >= 0)"]
        RecurringEngine["Recurring Schedule & Catch-Up Engine"]
        BackupCodec["Backup Envelope, SHA-256, AES-256-GCM & Version Migrator"]
        CsvExporter["RFC-4180 UTF-8 BOM CSV Generator"]
    end

    subgraph Data["Data Layer (Drift SQLite + Platform Services)"]
        DriftDB["AppDatabase (Drift + SQLite WAL + PRAGMA user_version)"]
        DAOs["Typed DAOs (Books, Accounts, Categories, Transactions, Obligations, Budgets, Recurring, Settings)"]
        SecureStore["Platform Secure Storage (PIN Salted Hash in Android Keystore / iOS Keychain)"]
        Biometrics["Biometric Auth Adapter (local_auth)"]
        FileIO["External File Picker / SAF Save & Share Adapter"]
    end

    Screens --> Watchers
    Screens --> Controllers
    Screens --> Widgets
    Screens --> L10n

    Watchers --> DAOs
    Watchers --> LedgerRules
    Controllers --> LedgerRules
    Controllers --> RecurringEngine
    Controllers --> BackupCodec
    Controllers --> CsvExporter
    Controllers --> DAOs
    Controllers --> SecureStore
    Controllers --> Biometrics
    Controllers --> FileIO

    DAOs --> DriftDB
```

---

## 3. Folder Structure

Feature-first organization keeps related UI, state, and business logic together while sharing core financial math, database schema, and design tokens cleanly:

```text
amar_hisab/
├── android/                        # Android Gradle config, Keystore signing setup, icon, splash
├── ios/                            # Standard Flutter iOS runner (kept clean for future macOS builds)
├── docs/                           # PRD.md, ARCHITECTURE.md, DESIGN.md, TASKS.md, PROGRESS.md, DECISIONS.md
├── l10n.yaml                       # Flutter gen-l10n config
├── pubspec.yaml
├── lib/
│   ├── main.dart                   # Entry point, database bootstrap, ProviderScope
│   ├── app/
│   │   ├── app.dart                # MaterialApp.router, theme binding, lifecycle lock listener
│   │   ├── router.dart             # GoRouter configuration & launch gate (Lock -> Onboard -> Home)
│   │   └── theme/
│   │       ├── app_colors.dart     # Light & Dark semantic color tokens
│   │       ├── app_typography.dart # Type scale & tabular-figure styles
│   │       ├── app_spacing.dart    # Spacing, radii, elevation tokens
│   │       └── app_theme.dart      # Material 3 ThemeData (light & dark)
│   ├── l10n/
│   │   └── app_en.arb              # Single source of all English UI strings (add app_bn.arb in v1.1)
│   ├── core/
│   │   ├── constants/              # App metadata, limits, default icon/color palettes
│   │   ├── money/                  # MoneyFormatter (South Asian & Intl), keypad expression parser
│   │   ├── date/                   # LocalDate (YYYY-MM-DD), custom month-start period math
│   │   ├── errors/                 # Typed domain exceptions & user-friendly error mapping
│   │   └── widgets/                # Shared fintech UI kit (AmountText, BalanceCard, EmptyState, Keypad, etc.)
│   ├── data/
│   │   ├── database/
│   │   │   ├── app_database.dart   # Drift @DriftDatabase, WAL pragma, schemaVersion & migrations
│   │   │   ├── tables/             # 8 typed Drift table definitions (matching PRD §7)
│   │   │   ├── daos/               # Focused DAOs + transactional ledger queries
│   │   │   ├── seed/               # Default Personal & Business books + curated default categories
│   │   │   └── migrations/         # Versioned schema migration scripts & exported schema snapshots
│   │   ├── repositories/           # Clean repository interfaces over DAOs
│   │   └── services/
│   │       ├── secure_pin_service.dart     # Salted PBKDF2 PIN hash in Keystore/Keychain
│   │       ├── biometric_service.dart      # Fingerprint/Face auth wrapper
│   │       └── file_transfer_service.dart  # External file save/pick/share (Android SAF / iOS Files)
│   └── features/
│       ├── app_lock/               # Lock screen, PIN setup/change, lockout cooldown timer
│       ├── onboarding/             # 3-step first-launch wizard
│       ├── books/                  # Book switcher sheet & Books management screen
│       ├── accounts/               # Wallets list, live balances, add/edit/archive sheets
│       ├── categories/             # Expense/Income category management, icon/color picker, reassign dialog
│       ├── transactions/           # Fast <10s Add/Edit sheet, History search/filter/sort, 5s Undo manager
│       ├── dashboard/              # Liquid Balance + True Net Worth card, monthly summary, alerts, recent
│       ├── reports/                # Monthly Income vs Expense chart, Category breakdown + pure-living toggle
│       ├── budgets/                # Monthly category budgets, warning/exceeded progress, copy last month
│       ├── obligations/            # Baki & Investments (4 types, top-up, variable profit, reinvest, 1-step return, loss)
│       ├── recurring/              # Recurring rules CRUD & automatic app-open catch-up engine
│       ├── backup/                 # .ahbackup export/import, AES-256-GCM crypto, validator, preview, CSV export, reminder banner
│       └── settings/               # Preferences (theme, currency, formats, calendar, security, about)
└── test/
    ├── domain/                     # Pure unit tests: money math, South Asian formatting, periods, recurring, backup crypto
    ├── database/                   # Real in-memory SQLite tests: ledger invariants, obligations, migrations, restore rollback
    └── widgets/                    # Widget & golden/flow tests: <10s entry, Undo, Baki/Investments, App Lock
```

---

## 4. State Management: Riverpod (`flutter_riverpod`)

- **Why Riverpod:**
  - **Reactive SQLite Streams:** Drift exposes live `Stream<T>` queries (`watchAccountsWithBalances(bookId)`). Riverpod's `StreamProvider` connects those directly to the UI—the moment a partial return or transfer commits in SQLite, Dashboard Liquid Balance, True Net Worth, Wallet Strip, Baki cards, and Reports update automatically with zero manual state syncing.
  - **Active Book Scoping:** A single `activeBookIdProvider` drives every downstream provider. Switching from `Personal` to `Business` automatically switches every query across all tabs with zero cross-book leaks.
  - **Testability:** Every provider can be overridden cleanly in unit/widget tests with an in-memory SQLite database.
  - **No Code-Gen Bloat for State:** We use standard, explicit Riverpod providers (no `riverpod_generator`), keeping build times fast and stack traces readable. *(Code generation is used strictly for Drift SQLite tables & Flutter l10n.)*

---

## 5. Navigation: GoRouter (`go_router`)

- **Shell Structure:** `StatefulShellRoute.indexedStack` preserves scroll position and filter state across the 4 primary tabs:
  1. `/dashboard` — Dashboard (Home)
  2. `/history` — Transaction History
  3. `/reports` — Reports & Budgets (segmented switcher at top)
  4. `/more` — Tools Hub (Accounts, Baki & Investments, Recurring, Categories, Books, Backup & CSV, Settings)
- **Fast Entry:** Center/floating `+` action opens the **Add Transaction** modal sheet/route above the shell from any tab so adding an expense takes 3 taps + digits.
- **Startup & Security Gate:**
  - Cold launch checks:
    1. If App Lock enabled & locked → overlays `/lock` (prevents back-button bypass and hides screen content in Android Recent Apps when enabled).
    2. If `onboarding_completed == false` → routes to `/onboarding`.
    3. Otherwise → purges expired soft-deleted Undo rows, runs `RecurringCatchUpEngine` inside a transaction, and lands on `/dashboard`.
  - Returning from background checks `lock_timeout_seconds` and triggers `/lock` if elapsed, plus runs recurring catch-up if the local calendar date rolled over.

---

## 6. Database Architecture (`drift` + `sqlite3`)

- **Engine:** `drift` with `sqlite3_flutter_libs` (ships a consistent, modern SQLite 3.45+ binary across every Android 8.0–15 and iOS device—never relying on old OEM SQLite on Galaxy S9+ Android 10!).
- **PRAGMAs applied on every connection open:**
  ```sql
  PRAGMA foreign_keys = ON;
  PRAGMA journal_mode = WAL;
  PRAGMA synchronous = NORMAL;
  ```
- **Schema Versioning & Migrations:**
  - `schemaVersion => 1` (managed via `PRAGMA user_version`).
  - Drift's `drift_dev schema dump` exports `v1` JSON schema snapshots so every future migration (`v1 → v2`, `v2 → v3`) is verified by automated migration tests using `drift_dev`'s `SchemaVerifier`.
- **Single-Source Ledger Queries:**
  - Account balances, active principals, True Net Worth, monthly Income/Expense, and category spending are computed in SQLite using integer `SUM(CASE ...)` queries over indexed columns (`deleted_at IS NULL`).
  - With the PRD's partial indexes (`idx_tx_book_date`, `idx_tx_account`, `idx_tx_obligation`, etc.), computing balances over `10,000+` transactions takes `< 5 ms` on a Galaxy S9+.
- **Atomic Writes & Safe Undo:**
  - Multi-row operations (e.g., 1-step Return Principal + Profit, Reinvested Profit, Restore from Backup) wrap inside `db.transaction(() async { ... })`.
  - Deleting a transaction (or a `batch_id` pair) stamps `deleted_at = nowUtc` and starts a 5-second Undo snackbar. Tapping Undo clears `deleted_at = NULL` and recomputes obligation status (`open`/`settled`) atomically. Dismissing or restarting the app permanently purges `deleted_at IS NOT NULL` rows.

---

## 7. Backup, Encryption & Restore Architecture

### `.ahbackup` File Envelope (Version 1)
Every backup is a single self-contained UTF-8 JSON file (`.ahbackup`) containing **all books and tables** (excluding PIN secrets and soft-deleted Undo rows):

```json
{
  "app": "amar_hisab",
  "format_version": 1,
  "schema_version": 1,
  "app_version": "1.0.0",
  "exported_at": "2026-12-17T15:30:00Z",
  "encrypted": true,
  "kdf": { "algorithm": "PBKDF2-HMAC-SHA256", "iterations": 120000, "salt_b64": "..." },
  "cipher": { "algorithm": "AES-256-GCM", "nonce_b64": "...", "mac_b64": "..." },
  "checksum_sha256": "<sha256 of canonical plaintext payload JSON>",
  "payload": "<object when encrypted=false, or base64 ciphertext when encrypted=true>"
}
```

### Safe Restore Pipeline (Zero Risk to Existing Data)
1. **Pick File:** User selects `.ahbackup` from external storage (Downloads / Drive / SD card) via Android SAF / iOS Files.
2. **Parse & Decrypt (in memory, before touching SQLite):**
   - Validate JSON envelope and required fields.
   - Check `format_version`: if `> current`, abort with *"Update the app to restore this backup"*; if `< current`, pass through forward `BackupMigrator` chain (`v1 → v2 → ...`).
   - If `encrypted: true`, prompt for password → derive 256-bit key with PBKDF2-HMAC-SHA256 (run inside a Dart `Isolate` so UI stays 60 FPS on Galaxy S9+) → decrypt & authenticate AES-256-GCM MAC. Wrong password fails immediately.
   - Compute SHA-256 of canonical payload and verify exact match against `checksum_sha256`.
   - Validate referential integrity of all rows (books, accounts, categories, obligations, transactions, budgets, recurring rules) and integer money constraints (`amount_minor > 0`).
3. **Preview Dialog (Before Overwrite):**
   - Displays exact summary computed from the validated backup: export timestamp, book count & names, account count, transaction count, open Baki/Investments count, and total Liquid Balance per book.
   - Explicitly warns: *"Restoring will replace all current data on this device."* Requires explicit **Replace & Restore** confirmation.
4. **Atomic Commit + Full Rollback:**
   - Inside a single `db.transaction(...)`: delete existing tables in reverse FK order, insert all backup rows in parent-first order, run `PRAGMA foreign_key_check`, and verify non-empty check. Any exception rolls back 100% automatically—existing data stays completely untouched.
   - Resets `last_backup_at` / `tx_since_backup` and invalidates all Riverpod providers so the restored books load cleanly.

---

## 8. Planned Packages (Dependencies — Pending Your Approval Before Adding)

Per our rules, **no package will be added until approved**. Every package below is actively maintained, supports both Android & iOS, works 100% offline, and has a clear job:

| Package | Category | Why We Need It |
|---|---|---|
| `flutter_riverpod` | State | Reactive streams from Drift SQLite + scoped `activeBookId` + clean test overrides |
| `go_router` | Navigation | Declarative 4-tab shell (`StatefulShellRoute`), deep links, and App Lock/Onboarding launch guard |
| `drift` + `sqlite3_flutter_libs` | Database | Compile-time checked SQLite, reactive queries, WAL mode, versioned migrations, consistent SQLite across Android 8–15 & iOS |
| `path_provider` + `path` | Storage | Locate app database directory and temporary export staging path cross-platform |
| `flutter_localizations` (SDK) + `intl` | i18n & Formats | Official `.arb` localization (English v1, Bangla v1.1) and localized date formatting |
| `fl_chart` | Charts | Smooth, touch-interactive Monthly Bar Chart & Category Donut Chart in Light and Dark themes |
| `cryptography` | Security / Backup | Pure-Dart AES-256-GCM, PBKDF2-HMAC-SHA256, and SHA-256 checksums (zero native C++ build friction on Windows; runs fast in isolates) |
| `flutter_secure_storage` | Security | Stores salted PIN hash in Android Keystore / iOS Keychain (never in SQLite or backups) |
| `local_auth` | Security | Optional fingerprint / biometric unlock on Galaxy S9+ and all biometric Android/iOS phones |
| `file_picker` | Backup Import | Cross-platform Android SAF / iOS Files picker to select `.ahbackup` files outside app private storage |
| `share_plus` | Backup & CSV Export | Save/share `.ahbackup` and `.csv` files directly to Google Drive, WhatsApp, email, or device storage outside private app storage |
| `uuid` | IDs | Deterministic UUID v4 primary keys & `batch_id` generation for clean backup/restore portability |
| `lucide_icons_flutter` *(or Material Symbols)* | Icons | Crisp, consistent fintech icon set for categories, wallets, and navigation *(we can use built-in Material Rounded icons + a compact icon pack—confirming exact choice before Phase 3)* |
| **Dev Dependencies** | | |
| `drift_dev` + `build_runner` | Codegen | Generates type-safe Drift SQLite code and schema migration snapshots |
| `flutter_lints` | Quality | Strict static analysis rules (`flutter analyze`) |
| `flutter_launcher_icons` + `flutter_native_splash` | Release Polish | Generates adaptive Android/iOS app icons and native launch splash screens cleanly |

*(Zero ads, zero analytics, zero Firebase, zero HTTP client packages.)*

---

## 9. Testing & Verification Strategy

Every milestone must pass three verification layers before approval:
1. **Static Analysis:** `flutter analyze` — zero errors, zero warnings.
2. **Automated Tests (`flutter test`):**
   - **Domain Unit Tests:** Integer money parser/formatter (South Asian `1,00,000.00` & International `100,000.00`), calculator keypad expressions, custom month-start periods, recurring month-end clamping (`anchor_day = 31`), RFC-4180 CSV escaping, AES-256-GCM encrypt/decrypt/wrong-password/corrupt-checksum, and older-backup forward migration (`v1 → v2` test fixture).
   - **Real SQLite Integration Tests (in-memory `NativeDatabase.memory()`):** Exact balance formula, transfer + fee math, full **Aunt + Friend scenario** (`৳2L` own, `৳5L` capital taken, `৳4L` invested, variable profits, partial `৳2L` returns, 1-step `৳4.25L` return, reinvested profit, loss/write-off, opening pre-existing records), Undo rollback, book isolation, backup export → wipe → restore round-trip, corrupt restore rollback, and SQLite schema migration test.
   - **Widget Tests:** Onboarding flow, `< 10s` Add Transaction flow, History search/filter/sort, Budgets warning/exceeded rendering, App Lock PIN verification & cooldown.
3. **Manual Verification Checklist on Samsung Galaxy S9+ (and Emulator):**
   - Real hardware verification of fingerprint biometric lock, Android SAF backup export/import, **Export → Uninstall → Reinstall → Import** exact balance verification, Light/Dark contrast, 1.3× font scaling, and 60 FPS scrolling.
