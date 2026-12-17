# Product Requirements Document (PRD) — Amar Hisab

**Document Version:** 1.2  
**Status:** Draft — Pending Approval  
**App Name:** Amar Hisab ("My accounts" in Bangla)  
**Package ID:** `com.amarhisab.app`  
**Target Platform (v1):** Android 8.0+ (API 26+) on a cross-platform codebase (iOS-ready for future macOS build)  
**License & Distribution (v1):** MIT License · Public GitHub Repository · Signed GitHub Releases APK  

---

## 1. Vision

**Amar Hisab** is a fast, private, offline-first personal and small-business money tracker built for everyday life in Bangladesh—where money moves constantly across physical cash, bank accounts, and mobile wallets (bKash, Nagad, Rocket), and where lending/borrowing ("Baki"), informal profit-sharing investments, pooled family capital, and small side businesses sit right beside personal expenses.

Most finance apps either feel cluttered with ads and mandatory cloud logins, ignore mobile-wallet fees and local formatting, or mix personal cash with business money. **Amar Hisab** solves this with:
- **Sub-10-second transaction entry** designed for one-handed phone use.
- **Strict Personal & Business separation** via switchable **Books** using the same clean, zero-jargon engine.
- **100% offline privacy**—no server, no sign-up, no analytics, no tracking—paired with rock-solid, verifiable, optionally encrypted local backups.
- **Honest financial math**—integer minor-unit storage (zero floating-point drift), transfers and Baki excluded from fake spending/income totals, and transparent monthly budgets and reports.

---

## 2. Target Users

### Persona 1: Everyday Individual (Student / Salaried Worker)
- **Context:** Uses Cash, Bank, and bKash/Nagad daily in BDT (`৳`). Often wonders where their monthly salary or allowance disappeared.
- **Goals:** Log a rickshaw fare, lunch, or bKash cash-out in under 10 seconds; check remaining wallet balances, true net worth, and monthly Food/Transport budget at a glance; track small loans ("Baki") and informal profit-sharing investments with friends or family.
- **Pain Points:** Slow apps with too many required fields; forgetting bKash cash-out fees; fear of losing history when switching or resetting phones.

### Persona 2: Solo / Small Business Owner (Freelancer / Shop / Side Hustle)
- **Context:** Runs a small business or freelance income stream alongside personal life on the same Android phone.
- **Goals:** Keep Business wallets, categories, cash flow, and customer/supplier Baki completely separate from Personal money without learning complex double-entry accounting or ERP software; export monthly CSVs for review.
- **Pain Points:** Mixing business revenue with personal cash; heavy accounting apps cluttered with VAT/invoicing modules they don't need.

---

## 3. User Stories

### Core Entry & Daily Tracking
- **US-01:** As a user, I want to add an expense or income in under 10 seconds (amount → category → save, with smart default account and today's date) so I actually keep up the daily habit.
- **US-02:** As a user, I want to edit any transaction or delete it with an instant **Undo** option so mistakes never cause stress.
- **US-03:** As a user, I want to switch between my **Personal** and **Business** books in 1–2 taps so my balances, categories, budgets, and reports never mix.

### Wallets & Transfers
- **US-04:** As a user, I want to track Cash, Bank, Mobile Wallet (bKash/Nagad/Rocket), and Savings accounts with opening balances so the app matches my real-world money.
- **US-05:** As a user, I want to transfer money between my accounts (e.g., Bank → bKash, or bKash → Cash) with an optional transfer/cash-out fee so my balances stay accurate without inflating my monthly income or spending.

### Organization, Budgets & Insights
- **US-06:** As a user, I want curated default categories tailored to Personal vs. Business plus the ability to create custom categories so my reports reflect my real life.
- **US-07:** As a user, I want a Dashboard showing my total balance, this month's income and expense, budget alerts, and recent transactions so I know where I stand in 3 seconds.
- **US-08:** As a user, I want to search, filter (by type, category, account, date range), and sort my transaction history so I can find any past entry quickly.
- **US-09:** As a user, I want monthly trend and category breakdown charts so I can spot spending leaks easily.
- **US-10:** As a user, I want monthly category budgets with clear warnings (at 80% and 100%+) so I catch overspending before month-end.

### Recurring, Debts ("Baki") & Informal Investments
- **US-11:** As a user, I want to set up recurring transactions (rent, salary, internet bill) that automatically post when due on app open so I don't re-enter fixed bills every month.
- **US-12:** As a user, I want to record money I lent or borrowed ("Baki") and log partial or full repayments against a wallet so my real cash balance stays accurate without distorting my monthly income/expense charts.
- **US-13:** As a user, I want to track money I invested with a partner/friend (receiving variable monthly profits and rolling or returning principal—including principal + profit in a single return) AND track capital entrusted to me by family/investors (paying them variable profit shares without reducing their principal), while seeing both my **Liquid Balance** and my **True Net Worth** clearly on the Dashboard.

### Privacy, Data Ownership & Reliability
- **US-14:** As a user, I want to lock the app with a 4-digit PIN and/or biometric fingerprint so no one borrowing my phone can see my finances.
- **US-15:** As a user, I want to export a single verified backup file (optionally password-encrypted) to storage outside the app, and restore it safely on a fresh install with a preview before overwriting, so I never lose my data.
- **US-16:** As a user, I want gentle reminders to back up periodically because uninstalling deletes local data.
- **US-17:** As a user, I want to export my transactions to CSV so I can open them in Excel or Google Sheets anytime.

---

## 4. Feature Prioritization (Must / Should / Later)

### Must (Required for v1.0 Release)
| ID | Feature | Summary |
|---|---|---|
| **M-01** | **Onboarding & Initial Setup** | Currency selection (default BDT `৳`), number/date format preview, create default `Personal` & `Business` books, set up first wallet(s) with opening balance, offline-data notice. |
| **M-02** | **Separate Books (Workspaces)** | `Personal` and `Business` books out of the box + create, rename, archive/delete custom books; fast book switcher; strict per-book data isolation. |
| **M-03** | **Accounts / Wallets** | Cash, Bank, Mobile Wallet, Savings types; opening balance; add, edit, archive; accurate real-time balance calculation. |
| **M-04** | **Income & Expense Transactions** | Fast sub-10s add, edit, delete with **Undo** snackbar; fields: amount, date, category, account, note. |
| **M-05** | **Account Transfers (with Optional Fee)** | Transfer between two accounts in the same book; excluded from income/expense; optional transfer fee deducted from source account and reported under Transfer Fees. |
| **M-06** | **Default & Custom Categories** | Curated flat defaults separately for Personal & Business; add, edit, archive/reassign custom categories with name, type, icon, and color. |
| **M-07** | **Dashboard** | Active book switcher, **Liquid Balance** card + **True Net Worth** breakdown (Liquid + Invested/Receivable − Capital Held/Payable, shown cleanly when active obligations exist), wallet strip, current period income & expense summary, active budget warning highlights, backup reminder banner (when due), recent transactions, quick `+` FAB. |
| **M-08** | **Transaction History (Search, Filter, Sort)** | Grouped by date; keyword search (note/category/person); filters (type, category, account, date range); sort (newest, oldest, highest, lowest). |
| **M-09** | **Reports & Charts** | Monthly income vs. expense bar/comparison chart, category spending breakdown (donut/bar + ranked list with percentages), period navigator (monthly / custom range). |
| **M-10** | **Monthly Category Budgets** | Set monthly spending limit per expense category; progress bars; warning state at 80% (configurable) and exceeded state at 100%+; copy previous month's budgets in 1 tap. |
| **M-11** | **Recurring Transactions** | Daily, weekly, monthly, yearly schedules (income, expense, or transfer); auto-post on app open with duplicate protection and catch-up summary; pause/resume/edit future only. |
| **M-12** | **Baki & Investments (Loans, Investments & Pooled Capital)** | Track 4 clear record types per person/deal: **Baki Lent**, **Baki Borrowed**, **Investment Given** (e.g., capital invested with a friend), and **Capital Taken** (e.g., family/partner capital pooled with you). Supports **Opening (pre-existing) Records**, **Top-Up Capital**, **Record Variable Profit** (with optional **Reinvest into Principal** toggle), **Partial or Full Return Principal (+ optional Profit in one atomic step)**, and **Loss / Write-Off Settlement**. Shows active principal, lifetime profit earned/paid, Open & Settled tabs. |
| **M-13** | **Offline Backup & Safe Restore** | Single versioned `.ahbackup` file with SHA-256 checksum and optional AES-256-GCM password encryption; export via Android SAF / Share; import validates checksum & schema, migrates older formats, shows preview, confirms overwrite, and rolls back 100% on failure. |
| **M-14** | **Backup Reminders** | Non-intrusive reminder banner after time/transaction threshold reminding user that uninstalling deletes local data, with 1-tap "Back up now" or "Snooze". |
| **M-15** | **CSV Export** | Export active book's transactions (all or filtered period) to UTF-8 BOM `.csv` file saved/shared outside app private storage. |
| **M-16** | **App Lock (PIN & Biometric)** | Optional 4-digit PIN (salted hash in Android Keystore/secure storage) + optional Biometric unlock (fingerprint/face); lock on launch & configurable background timeout. |
| **M-17** | **Settings, Themes & Localization-Ready UI** | Light / Dark / System theme; currency, number format (`1,00,000.00` vs `100,000.00`), date format, first day of week (default Saturday), first day of month (default 1); all UI strings stored in localization resource files (English v1, Bangla-ready). |
| **M-18** | **Empty, Loading & Error States** | Helpful, actionable empty states on every list/chart, clear validation errors, and safe recovery UI—zero dead buttons or blank screens. |

### Should (High-Value Polish for v1.0 if Milestone Schedule Allows, Otherwise v1.1)
| ID | Feature | Summary |
|---|---|---|
| **S-01** | **Quick Amount Keypad with Basic Calculator** | Inline `+`, `-`, `×`, `÷` on the amount keypad (e.g., `120 + 45`) so users don't leave the app to add grocery items. |
| **S-02** | **Recent / Frequent Category Shortcuts** | Show top-used categories first on the Add Transaction sheet to shave extra seconds off daily entry. |
| **S-03** | **Dashboard Balance Privacy Toggle (Eye Icon)** | 1-tap mask/unmask (`৳ ••••••`) on the Dashboard when opening the app in public. |
| **S-04** | **CSV Export of Baki & Investments Summary** | Optional export of open loans, active investments, capital held, and lifetime profit summary alongside transaction CSV. |

### Later (Explicitly Deferred to v2+)
| ID | Feature | Target |
|---|---|---|
| **L-01** | **Bangla (`bn`) Language Pack** | v1.1 (architecture and string keys ready in v1.0) |
| **L-02** | **Daily Expense-Logging Reminder Notifications** | v2.0 |
| **L-03** | **Receipt Photo Attachments (included in `.zip` backups)** | v2.0 |
| **L-04** | **iOS Build & App Store Release** | When macOS/Xcode is available |
| **L-05** | **Multi-Currency Wallets & Exchange Rates** | v2.0+ |
| **L-06** | **Home Screen Quick-Add Widget** | v2.0+ |
| **L-07** | **Google Play Store Listing** | Post-v1.0 APK validation |

---

## 5. Screen List (v1.0)

Every screen below is a complete, functional screen—no stubs or "coming soon" views.

1. **Splash / Launch Gate** — Branded launch screen that routes to App Lock (if enabled), Onboarding (if first launch), or Dashboard (after running recurring catch-up).
2. **App Lock Screen** — 4-digit PIN pad + Biometric trigger button + lockout cooldown after failed attempts.
3. **Onboarding Flow (3 steps)** — Welcome & offline privacy promise → Currency & regional format setup → Create initial wallet(s) in Personal book (with optional quick setup for Business book).
4. **Dashboard (Tab 1 — Home)** — Active Book switcher header, Liquid Balance card with True Net Worth sub-strip (Liquid / Invested / Capital Held & Baki) and optional hide toggle, This Month's Income & Expense cards, Wallets horizontal strip, Budget alerts (only shown when ≥ warning threshold), Backup reminder banner (when due), Recent Transactions list, primary `+` FAB.
5. **Transaction History (Tab 2 — History)** — Search bar, active filter chips, sort button, date-grouped transaction list, swipe/tap actions (edit, delete with Undo), CSV quick export option.
6. **Add / Edit Transaction Sheet / Screen** — Segmented tabs: **Expense | Income | Transfer**. Custom numeric keypad, category icon grid (or To Account + optional Fee for Transfer), account selector, date picker, note field, Save button.
7. **Reports & Budgets (Tab 3 — Reports)** — Top toggle between **Reports** (period selector, Income vs. Expense monthly chart, Category spending donut + ranked breakdown) and **Budgets** (monthly progress bars per category, warning/exceeded indicators, Add/Edit budget, Copy from last month).
8. **More / Tools Hub (Tab 4 — More)** — Clean hub giving 1-tap access to:
   - **Accounts (Wallets)**
   - **Baki & Investments**
   - **Recurring Transactions**
   - **Categories**
   - **Books (Workspaces)**
   - **Backup, Restore & CSV Export**
   - **Settings**
9. **Accounts Management Screen + Add/Edit Account Sheet** — List of active & archived wallets with live balances, opening balance, wallet type icon, archive/edit controls.
10. **Baki & Investments Screen + Deal Detail & Action Sheets** — Top summary cards (`Invested & Receivable`, `Capital Held & Payable`, `Net Position`), segmented filters (**All / Baki / Investments** + **Open / Settled**), Deal detail view showing active principal, lifetime profit received/paid, full chronological history, and 1-tap actions: **Record Profit** (for Investment/Capital), **Top-Up Capital**, and **Return Principal (+ optional Profit)**.
11. **Recurring Transactions Screen + Add/Edit Rule Sheet** — List of active & paused recurring rules with next due date, frequency, amount, pause/resume toggle, edit/delete.
12. **Categories Management Screen + Add/Edit Category Sheet** — Expense & Income tabs, icon & color picker, archive or reassign-before-delete dialog.
13. **Books Management Screen + Add/Edit Book Sheet** — List of books (Personal, Business, custom), switch active book, create/rename/delete (with cascade warning).
14. **Backup, Restore & Export Screen** — Last backup status, Export Backup (plain or AES-256 password-encrypted), Import Backup (with **Restore Preview Dialog** showing counts, balances, and overwrite confirmation), CSV Export options, backup reminder cadence toggle.
15. **Settings Screen** — Theme (Light / Dark / System), Currency, Number Format, Date Format, First Day of Week, First Day of Month, App Lock (PIN setup/change/disable + Biometric toggle + lock timeout), About & Version / Open-Source License.

---

## 6. Navigation Flow

```mermaid
flowchart TD
    Launch["App Launch"] --> LockCheck{"App Lock Enabled?"}
    LockCheck -- Yes --> AppLock["App Lock (PIN / Biometric)"]
    LockCheck -- No --> OnboardCheck{"Onboarding Complete?"}
    AppLock -- Unlocked --> OnboardCheck
    OnboardCheck -- No --> Onboarding["Onboarding (3 Steps)"]
    Onboarding --> MainShell
    OnboardCheck -- Yes --> RecurringCheck["Run Recurring Catch-up"] --> MainShell

    subgraph MainShell["Bottom Navigation Shell (Active Book Context)"]
        Tab1["1. Dashboard"]
        Tab2["2. History"]
        Tab3["3. Reports & Budgets"]
        Tab4["4. More"]
        FAB["Center / Floating '+' Action"]
    end

    FAB --> AddTx["Add Transaction (Expense / Income / Transfer)"]
    Tab1 --> BookSwitch["Book Switcher Sheet"]
    Tab1 --> AddTx
    Tab2 --> TxDetail["Edit / Delete (+ Undo) Transaction"]
    Tab3 --> BudgetEdit["Add / Edit Monthly Budget"]

    Tab4 --> Accounts["Accounts (Wallets)"]
    Tab4 --> Baki["Baki & Investments"]
    Tab4 --> Recurring["Recurring Rules"]
    Tab4 --> Categories["Categories"]
    Tab4 --> Books["Books Management"]
    Tab4 --> Backup["Backup, Restore & CSV"]
    Tab4 --> Settings["Settings & App Lock"]
    Backup --> RestorePreview["Restore Preview & Confirm Dialog"]
```

**Fast-Entry Path (< 10 seconds):**  
From Dashboard → Tap `+` → Amount keypad is already focused (e.g., type `250`) → Tap 1 Category icon (account defaults to last-used or primary wallet, date defaults to Today) → Tap `Save`. Total: **3 taps + digits**.

---

## 7. Data Model (SQLite — Offline Local Database)

- **Database Engine:** Local SQLite with foreign keys enforced (`PRAGMA foreign_keys = ON;`) and WAL journal mode (`PRAGMA journal_mode = WAL;`).
- **Schema Versioning:** Tracked via `PRAGMA user_version` (starting at `1`) with deterministic, tested forward migrations (`v1 → v2 → ...`).
- **Money Rule:** Every monetary column ends in `_minor` and uses SQLite `INTEGER` (64-bit signed integer minor units; e.g., `100` = `1.00`, `5025` = `50.25`). **Floating-point types (`REAL`/`DOUBLE`) are strictly forbidden for money.**
- **Timestamps & Dates:** Timestamps stored as ISO-8601 UTC strings (`YYYY-MM-DDTHH:MM:SSZ`); transaction/calendar dates stored as local `YYYY-MM-DD` strings so timezone changes never shift a transaction to the previous day.

### Core Tables

#### 1. `app_settings` (Single-row key-value store)
| Column | Type | Notes |
|---|---|---|
| `key` | `TEXT PRIMARY KEY` | e.g., `active_book_id`, `currency_code`, `currency_symbol`, `decimal_digits`, `number_format`, `date_format`, `first_day_of_week`, `first_day_of_month`, `theme_mode`, `locale`, `onboarding_completed`, `last_backup_at`, `tx_since_backup`, `backup_reminder_enabled`, `backup_reminder_snoozed_until`, `app_lock_enabled`, `biometric_enabled`, `lock_timeout_seconds`, `hide_balances` |
| `value` | `TEXT NOT NULL` | Serialized setting value |

*(Note: PIN hash & salt are stored strictly in platform secure storage / Android Keystore, never in `app_settings`.)*

#### 2. `books`
| Column | Type | Constraints |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `name` | `TEXT NOT NULL` | e.g., `Personal`, `Business` (unique non-archived) |
| `book_type` | `TEXT NOT NULL` | `'personal' \| 'business' \| 'custom'` |
| `icon` | `TEXT NOT NULL` | Icon key |
| `color` | `INTEGER NOT NULL` | ARGB color int |
| `is_archived` | `INTEGER NOT NULL DEFAULT 0` | `0` or `1` |
| `sort_order` | `INTEGER NOT NULL DEFAULT 0` | Display order |
| `created_at` | `TEXT NOT NULL` | ISO-8601 UTC |
| `updated_at` | `TEXT NOT NULL` | ISO-8601 UTC |

#### 3. `accounts`
| Column | Type | Constraints |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `book_id` | `TEXT NOT NULL` | `REFERENCES books(id) ON DELETE CASCADE` |
| `name` | `TEXT NOT NULL` | e.g., `Cash`, `bKash`, `City Bank` |
| `type` | `TEXT NOT NULL` | `'cash' \| 'bank' \| 'mobile_wallet' \| 'savings'` |
| `opening_balance_minor` | `INTEGER NOT NULL DEFAULT 0` | Can be `0` or positive (negative allowed if overdrafted opening) |
| `icon` | `TEXT NOT NULL` | Icon key |
| `color` | `INTEGER NOT NULL` | ARGB color int |
| `is_archived` | `INTEGER NOT NULL DEFAULT 0` | `0` or `1` |
| `sort_order` | `INTEGER NOT NULL DEFAULT 0` | Display order |
| `created_at` | `TEXT NOT NULL` | ISO-8601 UTC |
| `updated_at` | `TEXT NOT NULL` | ISO-8601 UTC |

#### 4. `categories`
| Column | Type | Constraints |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `book_id` | `TEXT NOT NULL` | `REFERENCES books(id) ON DELETE CASCADE` |
| `name` | `TEXT NOT NULL` | Category display name |
| `type` | `TEXT NOT NULL` | `'income' \| 'expense'` |
| `icon` | `TEXT NOT NULL` | Icon key |
| `color` | `INTEGER NOT NULL` | ARGB color int |
| `is_default` | `INTEGER NOT NULL DEFAULT 0` | Seeded default flag |
| `is_archived` | `INTEGER NOT NULL DEFAULT 0` | `0` or `1` |
| `sort_order` | `INTEGER NOT NULL DEFAULT 0` | Display order |
| `created_at` | `TEXT NOT NULL` | ISO-8601 UTC |
| `updated_at` | `TEXT NOT NULL` | ISO-8601 UTC |

#### 5. `obligations` (Baki Loans, Informal Investments & Pooled Capital)
| Column | Type | Constraints |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `book_id` | `TEXT NOT NULL` | `REFERENCES books(id) ON DELETE CASCADE` |
| `person_name` | `TEXT NOT NULL` | Name of friend, family member, partner, customer, or supplier |
| `phone` | `TEXT` | Optional phone number |
| `kind` | `TEXT NOT NULL` | `'baki_lent' \| 'baki_borrowed' \| 'investment_given' \| 'capital_taken'` |
| `due_date` | `TEXT` | Optional `YYYY-MM-DD` |
| `note` | `TEXT` | Optional deal terms or notes |
| `status` | `TEXT NOT NULL` | `'open' \| 'settled'` |
| `created_at` | `TEXT NOT NULL` | ISO-8601 UTC |
| `updated_at` | `TEXT NOT NULL` | ISO-8601 UTC |

*(Active principal, total deployed/received, total returned, and lifetime profit received/paid are derived directly from `transactions` linked by `obligation_id`, ensuring a single source of truth with zero balance drift across top-ups, partial returns, and Undo actions.)*

#### 6. `recurring_rules`
| Column | Type | Constraints |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `book_id` | `TEXT NOT NULL` | `REFERENCES books(id) ON DELETE CASCADE` |
| `type` | `TEXT NOT NULL` | `'income' \| 'expense' \| 'transfer'` |
| `amount_minor` | `INTEGER NOT NULL CHECK(amount_minor > 0)` | Transaction amount |
| `fee_minor` | `INTEGER NOT NULL DEFAULT 0 CHECK(fee_minor >= 0)` | Optional transfer fee |
| `category_id` | `TEXT` | `REFERENCES categories(id)` (required for income/expense, NULL for transfer) |
| `account_id` | `TEXT NOT NULL` | `REFERENCES accounts(id)` |
| `to_account_id` | `TEXT` | `REFERENCES accounts(id)` (required for transfer, NULL otherwise) |
| `note` | `TEXT` | Optional description |
| `frequency` | `TEXT NOT NULL` | `'daily' \| 'weekly' \| 'monthly' \| 'yearly'` |
| `interval_count` | `INTEGER NOT NULL DEFAULT 1 CHECK(interval_count >= 1)` | e.g., every 1 month, every 2 weeks |
| `anchor_day` | `INTEGER` | Original day-of-month (1–31) for month-end clamping |
| `start_date` | `TEXT NOT NULL` | `YYYY-MM-DD` |
| `end_date` | `TEXT` | Optional `YYYY-MM-DD` |
| `next_run_date` | `TEXT NOT NULL` | Next scheduled `YYYY-MM-DD` |
| `is_active` | `INTEGER NOT NULL DEFAULT 1` | `1` = active, `0` = paused |
| `created_at` | `TEXT NOT NULL` | ISO-8601 UTC |
| `updated_at` | `TEXT NOT NULL` | ISO-8601 UTC |

#### 7. `transactions` (Unified Ledger — Single Source of Truth)
| Column | Type | Constraints |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `book_id` | `TEXT NOT NULL` | `REFERENCES books(id) ON DELETE CASCADE` |
| `type` | `TEXT NOT NULL` | `'income' \| 'expense' \| 'transfer' \| 'principal_out' \| 'principal_in' \| 'profit_in' \| 'profit_out' \| 'principal_loss' \| 'principal_forgiven'` |
| `amount_minor` | `INTEGER NOT NULL CHECK(amount_minor > 0)` | Always positive; direction determined by `type` |
| `fee_minor` | `INTEGER NOT NULL DEFAULT 0 CHECK(fee_minor >= 0)` | Non-zero only on `'transfer'` |
| `account_id` | `TEXT` | `REFERENCES accounts(id)` — required for all cash/wallet movements (`income`, `expense`, `transfer`, normal `principal_*`/`profit_*`); `NULL` **only** for non-cash ledger entries (`principal_loss`, `principal_forgiven`, pre-existing `is_opening = 1` obligation records, or reinvested profit) |
| `to_account_id` | `TEXT` | `REFERENCES accounts(id)` (required when `type = 'transfer'`, NULL otherwise) |
| `category_id` | `TEXT` | `REFERENCES categories(id)` (required for `'income'` & `'expense'`, NULL otherwise) |
| `obligation_id` | `TEXT` | `REFERENCES obligations(id) ON DELETE CASCADE` (required for `principal_*` and `profit_*` types) |
| `batch_id` | `TEXT` | Optional UUID grouping atomic multi-row actions (e.g., 1-step Return Principal + Profit, or Reinvested Profit) for atomic delete/Undo |
| `is_opening` | `INTEGER NOT NULL DEFAULT 0` | `1` when recording a pre-existing Baki/Investment balance on Day 1 without altering today's wallet balance |
| `recurring_rule_id` | `TEXT` | `REFERENCES recurring_rules(id) ON DELETE SET NULL` |
| `recurring_occurrence_date` | `TEXT` | `YYYY-MM-DD` (paired with `recurring_rule_id` in unique index to prevent duplicates) |
| `tx_date` | `TEXT NOT NULL` | Local date `YYYY-MM-DD` |
| `note` | `TEXT` | Optional note (max 300 chars) |
| `deleted_at` | `TEXT` | Nullable; used briefly during 5s Undo window, purged on dismiss/startup |
| `created_at` | `TEXT NOT NULL` | ISO-8601 UTC |
| `updated_at` | `TEXT NOT NULL` | ISO-8601 UTC |

#### 8. `budgets`
| Column | Type | Constraints |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `book_id` | `TEXT NOT NULL` | `REFERENCES books(id) ON DELETE CASCADE` |
| `category_id` | `TEXT NOT NULL` | `REFERENCES categories(id) ON DELETE CASCADE` (expense categories only) |
| `year_month` | `TEXT NOT NULL` | Period key `YYYY-MM` |
| `limit_minor` | `INTEGER NOT NULL CHECK(limit_minor > 0)` | Monthly cap in minor units |
| `warning_percent` | `INTEGER NOT NULL DEFAULT 80 CHECK(warning_percent BETWEEN 1 AND 99)` | Warning threshold |
| `created_at` | `TEXT NOT NULL` | ISO-8601 UTC |
| `updated_at` | `TEXT NOT NULL` | ISO-8601 UTC |
| *Unique Index* | `(book_id, category_id, year_month)` | One budget per category per month |

### Key Database Indexes
- `idx_tx_book_date` on `transactions(book_id, tx_date DESC) WHERE deleted_at IS NULL`
- `idx_tx_account` on `transactions(account_id) WHERE deleted_at IS NULL`
- `idx_tx_to_account` on `transactions(to_account_id) WHERE to_account_id IS NOT NULL AND deleted_at IS NULL`
- `idx_tx_category` on `transactions(category_id) WHERE category_id IS NOT NULL AND deleted_at IS NULL`
- `idx_tx_obligation` on `transactions(obligation_id) WHERE obligation_id IS NOT NULL`
- `idx_tx_batch` on `transactions(batch_id) WHERE batch_id IS NOT NULL`
- `idx_tx_recurring_unique` UNIQUE on `transactions(recurring_rule_id, recurring_occurrence_date) WHERE recurring_rule_id IS NOT NULL`

### Scalability & Future-Proofing Principles (Zero-Breakage Growth)
To ensure v1.1 and v2.0 features plug in cleanly without rewriting core flows or risking data corruption:
- **Ledger-First Single Source of Truth:** Wallet balances, active principals, net worth, budget progress, and report totals are **always computed from `transactions` + `opening_balance_minor`**—never stored as separate mutable balance counters that can drift out of sync after edits, partial returns, or Undo.
- **Centralized Financial Domain Layer:** All money writes run through tested domain use-cases inside a single SQLite transaction (`BEGIN IMMEDIATE ... COMMIT`), enforcing strict invariants (`amount_minor > 0`, `active_principal >= 0`, book isolation, automatic `open`/`settled` status updates). UI screens never execute raw SQL or calculate balances ad hoc.
- **Additive Schema Migrations (`PRAGMA user_version`):** Future features attach via additive tables/nullable columns without altering existing v1 math:
  - *v1.1 Bangla UI:* `locale` setting + centralized l10n string keys already exist in v1.0.
  - *v2.0 Receipt Photos:* Attach as a new `attachments(id, transaction_id, file_path, sha256)` table; backup envelope bumps `format_version` to `2` (`.zip`) while keeping `v1` JSON import supported.
  - *v2.0 Subcategories:* Add nullable `parent_category_id` on `categories` (`NULL` = top-level, 100% backward compatible).
  - *v2.0 Multi-Currency:* Add nullable `currency_code` on `accounts` and `fx_rate_bps` on `transactions` (defaults to global currency when `NULL`).
  - *v2.0 Reminders / Sync:* Add additive `reminder_rules` / sync metadata columns without changing ledger formulas.

---

## 8. Business Rules & Financial Invariants

1. **Account Balance & True Net Worth Formulas (Exact Integer Math):**
   For any account `A` (ignoring rows where `deleted_at IS NOT NULL`):
   $$\text{Balance}(A) = \text{opening\_balance} + \sum\text{inflows}(A) - \sum\text{outflows}(A)$$
   - **Inflows (`+`):** `income` (`account_id = A`), `transfer` (`to_account_id = A`, adds `amount_minor`), `principal_in` (`account_id = A`), `profit_in` (`account_id = A`).
   - **Outflows (`-`):** `expense` (`account_id = A`), `transfer` (`account_id = A`, subtracts `amount_minor + fee_minor`), `principal_out` (`account_id = A`), `profit_out` (`account_id = A`).
   - **Liquid Balance:** $\sum \text{Balance}(A)$ across active accounts in the active book.
   - **External Assets (Invested & Receivable):** $\sum \text{active\_principal}$ for `obligations` with `kind IN ('baki_lent', 'investment_given')`.
   - **Liabilities (Capital Held & Payable):** $\sum \text{active\_principal}$ for `obligations` with `kind IN ('baki_borrowed', 'capital_taken')`.
   - **True Net Worth:** $\text{Liquid Balance} + \text{External Assets} - \text{Liabilities}$.
2. **Monthly Income & Expense Totals:**
   - **Total Income:** `SUM(amount_minor)` where `type IN ('income', 'profit_in')`. In Category Reports, `profit_in` groups cleanly under **"Investment Profit"**.
   - **Total Expense:** `SUM(amount_minor)` where `type IN ('expense', 'profit_out')` **+** `SUM(fee_minor)` where `type = 'transfer' AND fee_minor > 0`. In Category Reports, `profit_out` groups cleanly under **"Profit Share Paid"** and non-zero `fee_minor` under **"Transfer Fees"**.
   - **Reports Focus Toggle:** Reports show total cashflow by default, with a 1-tap toggle to hide/show Investment Profit & Profit Share so users can also inspect pure daily living expenses vs. salary cleanly.
   - **Excluded from Income & Expense:** Transfer principal (`amount_minor` on `'transfer'`) and all `principal_in` / `principal_out` movements (so investing `৳4,00,000`, receiving `৳5,00,000` from an investor, or getting partial/full principal returned never distorts monthly spending or income). Non-cash `principal_loss` / `principal_forgiven` adjustments are tracked separately on the Obligation summary and reflected accurately in True Net Worth.
3. **Transfer Rules:**
   - `account_id` and `to_account_id` MUST belong to the **same `book_id`** and MUST be **different accounts**.
   - `fee_minor` defaults to `0` and is always charged to the source (`account_id`). In Category Reports, non-zero transfer fees appear cleanly under a built-in **"Transfer Fees"** slice.
4. **Book Isolation:**
   - Every query on Dashboard, History, Reports, Budgets, Accounts, Categories, Recurring, and Baki is strictly scoped to the active `book_id`.
   - Users cannot delete the last remaining active book.
5. **Category & Account Deletion Protection:**
   - An account with existing transactions cannot be hard-deleted; it can be **Archived** (hidden from new entry pickers, still included in historical records). If an account being archived has active recurring rules pointing to it, the app warns the user to pause or reassign them first; if it has a non-zero balance, the app notifies the user so they can transfer the balance out or keep it visible under Archived Accounts.
   - A category with existing transactions or budgets can be **Archived** OR **Deleted after reassigning** its transactions to another category of the same type.
6. **Budget Period Alignment:**
   - If `first_day_of_month = 1` (default), a monthly period `YYYY-MM` runs from Day 1 to the last day of that calendar month.
   - If `first_day_of_month = D` (e.g., `25`), period `YYYY-MM` runs from `D` of that month through `D - 1` of the next month (clamped to valid month length). Dashboard, Reports, and Budgets use the **exact same period helper**.
   - Budget alerts: `< warning_percent` = On track; `>= warning_percent` and `< 100%` = Warning; `>= 100%` = Exceeded.
7. **Recurring Rules:**
   - Evaluated automatically on app launch (and when returning to foreground on a new calendar day).
   - Generates every missed occurrence where `next_run_date <= today` (and `<= end_date` if set), advancing `next_run_date` after each step.
   - Monthly rules preserve `anchor_day` (e.g., `31` posts on Feb 28/29, Mar 31, Apr 30).
   - Editing or deleting a recurring rule affects **future occurrences only**.
8. **Baki & Investments (`obligations`) Rules:**
   - **Creating a Deal (New vs. Pre-Existing):**
     - Normal new deal: requires choosing an account (`account_id`) and atomically creates the initial principal transaction (`principal_out` for `baki_lent` / `investment_given`; `principal_in` for `baki_borrowed` / `capital_taken`), updating that wallet immediately.
     - **Pre-existing ("Opening") deal:** If the loan or investment already started before installing Amar Hisab, toggling *"Already existed (don't change wallet balance today)"* creates the initial principal row with `is_opening = 1` and `account_id = NULL` so active principal and True Net Worth are accurate on Day 1 without corrupting today's wallet balance.
   - **Active Principal (Always Derived — Zero Drift, Guaranteed `>= 0`):**
     - For `baki_lent` & `investment_given`: `SUM(principal_out) - SUM(principal_in) - SUM(principal_loss)`.
     - For `baki_borrowed` & `capital_taken`: `SUM(principal_in) - SUM(principal_out) - SUM(principal_forgiven)`.
   - **Partial & Full Principal Returns (Automatic Updates):**
     - Users can return **any partial amount** (`0 < return_amount <= active_principal`) as many times as needed—for example, returning `৳2,00,000` of Aunt's `৳5,00,000` immediately updates her Active Principal to `৳3,00,000`, reduces Bank by `৳2,00,000`, reduces Dashboard Liabilities to `৳3,00,000`, keeps her status `'open'`, and leaves Net Worth & Monthly Expense unchanged. Likewise, Friend returning `৳2,00,000` of `৳4,00,000` immediately updates his Active Principal to `৳2,00,000`, increases Bank by `৳2,00,000`, keeps status `'open'`, and leaves Monthly Income unchanged.
     - **1-Step Return Principal + Profit:** Entering both `principal_return > 0` and `profit_amount > 0` (e.g., Friend returns `৳2,25,000` = `৳2,00,000` partial principal + `৳25,000` profit, or `৳4,25,000` = full `৳4,00,000` principal + `৳25,000` profit) atomically writes both rows inside one SQLite transaction with a shared `batch_id`.
     - If user enters more than `active_principal` in the Principal box, UI blocks it with a hint to put the extra amount in the Profit Included field.
     - When `active_principal == 0`, `status` automatically becomes `'settled'`. Deleting or editing any return that makes `active_principal > 0` automatically flips `'settled'` back to `'open'`.
   - **Top-Up Capital:** Adds another `principal_out` (Asset kinds) or `principal_in` (Liability kinds) linked to the same `obligation_id`, immediately increasing `active_principal` and reopening a `'settled'` record to `'open'`.
   - **Variable Profit Entries (`investment_given` & `capital_taken`):**
     - **Profit Received** (`investment_given`): creates `profit_in` (`+` wallet, `+` Monthly Income under `"Investment Profit"`). Principal is untouched and keeps rolling.
     - **Reinvested / Compounded Profit (Optional Toggle on Profit Received):** If Friend rolls `৳15,000` profit directly into principal without sending cash to Bank, toggling *"Reinvest into Principal"* atomically inserts `profit_in` (`account_id = NULL`) + `principal_out` (`account_id = NULL`) with a shared `batch_id`—Bank stays unchanged, Active Principal increases by `+৳15,000`, Lifetime Profit increases by `+৳15,000`, and Net Worth grows by `+৳15,000`.
     - **Profit Share Paid** (`capital_taken`): creates `profit_out` (`-` wallet, `+` Monthly Expense under `"Profit Share Paid"`). Principal is untouched and keeps rolling.
     - No fixed percentage is forced—user enters any variable amount each time.
   - **Capital Loss / Write-Off Settlement (Non-Cash):**
     - If an investment loses capital (e.g., Friend returns `৳3,50,000` of `৳4,00,000` and `৳50,000` is lost) or a Baki is forgiven, **Record Loss / Write-Off** inserts `principal_loss` (for Asset kinds) or `principal_forgiven` (for Liability kinds) with `account_id = NULL` and `amount <= active_principal`. Wallet cash is untouched, `active_principal` drops cleanly to `0` (`status = 'settled'`), and True Net Worth adjusts accurately.
   - **Edit & Delete Safety:** Any edit to a past obligation transaction is validated so `active_principal` can never drop below `0`. Deleting an entire `obligation` cascades to delete all its linked transactions (with explicit confirmation showing exact wallet balance impact).
9. **Currency Change Rule:**
   - Changing currency in Settings updates the currency symbol and decimal formatting across the app **without** converting historical minor-unit numbers (clearly warned in a confirmation dialog before saving).
10. **Backup & Restore Integrity:**
    - Backup format includes `format_version`, `schema_version`, `app_version`, `exported_at`, `encrypted`, `checksum_sha256`, and `payload` (all books and tables—including `obligations`—excluding PIN secrets and soft-deleted Undo rows).
    - **Plain backup:** UTF-8 JSON `.ahbackup` file with SHA-256 checksum over canonical payload.
    - **Encrypted backup:** `.ahbackup` envelope with `encrypted: true`, salt, IV, PBKDF2-HMAC-SHA256 key derivation, and AES-256-GCM authenticated ciphertext (wrong password fails authentication immediately without corrupting data).
    - **Version compatibility:** Backups with `format_version < current` run through forward backup migrations before import; backups with `format_version > current` are rejected cleanly with an "Update Amar Hisab to restore this backup" message.
    - **Atomicity:** Restore runs inside a single SQLite transaction (`BEGIN IMMEDIATE ... COMMIT`, `ROLLBACK` on any failure).

---

## 9. Edge Cases & Handling

| Scenario | Expected Behavior |
|---|---|
| **Zero or negative amount entered** | Save button disabled / inline error: *"Amount must be greater than zero."* |
| **Partial principal return (e.g., `৳2L` of Aunt's `৳5L`, or `৳2L` of Friend's `৳4L`)** | Wallet balance, Active Principal (`৳3L` / `৳2L`), and Dashboard Net Worth update instantly; deal remains `Open`; Monthly Income/Expense stay untouched. |
| **Returning more than active principal (e.g., `৳4.25L` returned on `৳4L` investment)** | Principal field blocks amounts `> active_principal` and hints: *"Exceeds active principal (`৳4,00,000`). Enter the extra `৳25,000` in the Profit Included field."* |
| **Pre-existing Baki/Investment on Day 1 of using the app** | User checks *"Already existed (don't change wallet balance today)"*; records `is_opening = 1` with `account_id = NULL` so wallet balance stays real while Active Principal and Net Worth are immediately accurate. |
| **Investment makes a capital loss or Baki is partially forgiven** | User runs **Record Loss / Write-Off** (`principal_loss` / `principal_forgiven`, non-cash); Active Principal settles cleanly to `৳0`, wallet cash is untouched, and True Net Worth reflects the exact loss/gain. |
| **Profit reinvested directly into principal (no bank transfer)** | User toggles *"Reinvest into Principal"* on Record Profit; atomically logs `profit_in` + `principal_out` (`account_id = NULL`, shared `batch_id`), raising Active Principal, Lifetime Profit, and Net Worth without altering Bank balance. |
| **Editing a past initial principal or return so active principal would go negative** | Blocked inside domain validation with clear error: *"Cannot reduce principal below already-returned amount (`৳X`)."* |
| **Deleting a combined Principal + Profit return or Reinvested Profit (with Undo)** | Deleting a `batch_id`-linked action prompts clearly and soft-deletes both linked rows together (reopening the deal if needed), with 5-second Undo restoring both atomically. |
| **Archiving an account referenced by an active recurring rule** | Prompts user to reassign or pause the linked recurring rule(s) before archiving so scheduled transactions never fail silently. |
| **Very large amount (e.g., ৳99,99,99,999.99)** | Safely handled with 64-bit integer minor units; input capped at 11 integer digits + 2 decimals so UI and totals never overflow. |
| **Transfer to same account** | Prevented in UI (destination picker excludes source account) AND enforced by domain validation. |
| **Account balance drops below zero** | Allowed (e.g., forgot to log opening cash or bank overdraft), displayed clearly with negative sign (`-৳500.00`) and subtle warning indicator—never crashes or blocks logging. |
| **Undo snackbar while app closes** | Any un-purged soft-deleted rows (`deleted_at IS NOT NULL`) are permanently purged on next launch and excluded from all queries and backups. |
| **Deleting the only active account in a book** | Blocked with clear message; user must keep at least 1 active account per book or add a replacement first. |
| **Recurring rule set for 31st in February** | Clamps to Feb 28 (or Feb 29 on leap years), then returns to Mar 31 using `anchor_day = 31`. |
| **User changes phone clock backward / offline for 6 months** | Recurring generator uses strict `<= today` and unique `(recurring_rule_id, recurring_occurrence_date)` index so duplicates are impossible; caps runaway catch-up alerts cleanly with a single summary toast. |
| **Corrupted, truncated, or renamed random file imported as backup** | Parser / checksum validation fails before touching SQLite; existing data remains 100% untouched; clear error dialog shown. |
| **Wrong password on encrypted backup** | AES-256-GCM authentication fails; user is told *"Incorrect password or damaged file"* and can retry; existing data untouched. |
| **Import interrupted mid-write (crash / low battery)** | SQLite transaction rolls back automatically; previous database state stays intact. |
| **Device has no biometrics enrolled (or S9+ fingerprint disabled)** | Biometric toggle is disabled with explanation; 4-digit PIN lock still works independently. |
| **Forgot App Lock PIN** | Cooldown after 5 wrong attempts (30s); clear help note explaining that because data is 100% offline, clearing app data and restoring from a backup is the only reset path. |
| **Special characters / commas / Bangla text in Notes during CSV export** | Proper RFC-4180 CSV quoting + UTF-8 BOM so commas, quotes, newlines, and Bangla notes open cleanly in Excel and Google Sheets. |
| **Font scaling / smaller viewport on Samsung Galaxy S9+** | Layouts scroll cleanly without overflow even at 1.3× system font size; minimum 48×48 dp touch targets everywhere. |

---

## 10. Non-Functional Requirements

- **Offline-First & Zero Telemetry:** App works 100% offline with zero network calls, zero ads, zero analytics SDKs, and zero accounts/sign-ins.
- **Performance:**
  - Cold start to interactive Dashboard: `< 1.5s` on Samsung Galaxy S9+ (Snapdragon 845 / Exynos 9810, Android 10).
  - End-to-end "Add Expense" flow: `< 10 seconds` for a returning user (3 taps + digits).
  - Smooth 60 FPS scrolling on History list with `5,000+` transactions (indexed SQLite queries + paginated/lazy rendering).
- **Accessibility & UX:**
  - WCAG AA contrast ratio (`>= 4.5:1` for body text, `>= 3:1` for large text/icons) in both Light and Dark themes.
  - Minimum `48×48 dp` interactive touch targets.
  - Color is never the sole indicator (income `+` / arrow-down, expense `-` / arrow-up, budget warning/exceeded icons + labels).
- **Localization-Ready (i18n):**
  - Zero hardcoded user-facing strings in UI widgets; all strings live in centralized localization files (English in v1.0, ready for Bangla in v1.1).
  - Flexible text layouts tested for 30%+ string expansion so Bangla translations will not overflow.
- **Security:**
  - App Lock PIN stored only as salted cryptographic hash inside Android Keystore / secure storage.
  - Backup encryption uses AES-256-GCM + PBKDF2-HMAC-SHA256 (high iteration count + random 16-byte salt + 12-byte nonce).
  - App screen contents masked in Android Recent Apps switcher when App Lock is enabled (`FLAG_SECURE` option).
- **Compatibility:**
  - Minimum SDK: **Android 8.0 (API 26)**; Target SDK: latest stable Android SDK.
  - Verified on emulator AND physical **Samsung Galaxy S9+**.

---

## 11. Out of Scope (v1.0)

To ship a polished, bug-free v1.0 without bloat, the following are **explicitly out of scope**:
- Cloud sync, user accounts, login/registration, or web portal.
- Automatic SMS/bank/bKash notification parsing or Open Banking API integration.
- Business invoicing, GST/VAT calculation, inventory/stock SKU tracking, or double-entry trial balances.
- Cross-book transfers between Personal and Business books.
- Credit card billing-cycle / statement-due accounting.
- Multi-currency accounts and live exchange rates.
- Receipt photo attachments and OCR scanning.
- Daily push reminder notifications.
- Bangla UI translation pack (string infrastructure IS in v1.0; Bangla `.arb`/translation pack ships in v1.1).
- iOS binary build and App Store submission (blocked until macOS/Xcode is available).

---

## 12. Acceptance Criteria for Every Must Feature

| ID | Feature | Acceptance Criteria (Verifiable) |
|---|---|---|
| **M-01** | **Onboarding** | Fresh install launches Onboarding. User selects currency (defaults to BDT `৳`), confirms formats, sets initial wallet balance(s), and sees offline-storage warning. Completing onboarding lands on Dashboard with `Personal` & `Business` books created and does not reappear on subsequent launches. |
| **M-02** | **Separate Books** | User can switch between `Personal` and `Business` from the Dashboard header in ≤ 2 taps. Adding an account, transaction, budget, recurring rule, or Baki in `Business` never appears in `Personal` totals or lists. User can create a 3rd custom book, rename it, and delete it (blocked if only 1 book remains). |
| **M-03** | **Accounts / Wallets** | User can create Cash, Bank, Mobile Wallet, and Savings accounts with an opening balance (including `0`). Account balance updates immediately and accurately after every income, expense, transfer, and Baki action. Archiving an account with history hides it from new-entry pickers while preserving past transactions. |
| **M-04** | **Income & Expense (+ Undo)** | Returning user can add an expense in ≤ 3 taps + amount entry (< 10 seconds). Edit updates amount, category, account, date, and note accurately (recomputing both old and new account balances if account changed). Deleting shows a 5-second **Undo** snackbar; tapping Undo restores the exact transaction and balances; letting it dismiss removes the transaction permanently. |
| **M-05** | **Transfers (+ Fee)** | Transferring `৳1,000` with `৳18.50` fee from bKash to Cash reduces bKash by `৳1,018.50`, increases Cash by `৳1,000.00`, does NOT change monthly Income, and adds exactly `৳18.50` (not `৳1,018.50`) to monthly Expense under Transfer Fees. Selecting the same source and destination account is blocked. |
| **M-06** | **Categories** | Personal and Business books launch with tailored default categories. User can add a custom category (name, type, icon, color) and immediately use it. Deleting a category that has transactions prompts to either Archive or Reassign transactions to another category—zero orphaned transactions are possible. |
| **M-07** | **Dashboard** | Displays active book name, **Liquid Balance** across active accounts, **True Net Worth** breakdown (`Liquid + Invested/Receivable − Capital Held/Payable`), current period Income & Expense, wallet cards, budget warning cards (only when ≥ threshold), backup reminder banner (when due), and latest 5 transactions. All numbers match exact integer SQLite sums. |
| **M-08** | **History (Search, Filter, Sort)** | Lists active book's transactions grouped by date. Searching matches note, category name, or Baki person name case-insensitively. Combining filters (e.g., Expense + bKash + This Month) returns exact matching rows. Sorting by Newest, Oldest, Highest Amount, and Lowest Amount works accurately. |
| **M-09** | **Reports & Charts** | Displays Monthly Income vs. Expense chart across recent months and Category Spending chart (donut/bar + percentage breakdown) for the selected period. Changing period updates all charts and totals; percentages sum accurately and match Dashboard totals for the same month. |
| **M-10** | **Monthly Budgets** | User sets a monthly limit on an expense category. Spending 0–79% shows healthy state; 80–99% shows Warning badge on Budgets & Dashboard; ≥ 100% shows Exceeded badge with exact over-budget amount. "Copy from last month" clones prior budgets into a new month without duplicating existing ones. |
| **M-11** | **Recurring Transactions** | User creates a recurring rule (e.g., Monthly Rent). Advancing date / reopening app when due automatically creates the transaction once, updates `next_run_date`, updates wallet balance, and shows a catch-up notice. Reopening the app repeatedly on the same day never creates duplicates. Pausing stops generation; editing affects future runs only. |
| **M-12** | **Baki & Investments** | **Baki test:** Lending `৳5,000` from Cash reduces Cash by `৳5,000`, does NOT increase Expense; partial repayment `৳2,000` into bKash leaves `৳3,000` remaining; over-repayment (`৳3,001`) is blocked; final `৳3,000` marks it Settled. **Investment, Partial Returns & Pooled Capital test:** Starting with `৳2,00,000` Bank → `Capital Taken` `৳5,00,000` (Aunt → Bank; Bank = `৳7L`, Net Worth = `৳2L`, Income = `৳0`) → `Investment Given` `৳4,00,000` (Friend ← Bank; Bank = `৳3L`, Invested = `৳4L`, Net Worth = `৳2L`, Expense = `৳0`) → Profit `৳25,000` from Friend (Bank = `৳3.25L`, Income = `+৳25k`, Friend principal still `৳4L`) → Profit Share Paid `৳10,000` to Aunt (Bank = `৳3.15L`, Expense = `৳10k`, Net Worth = `৳2.15L`, Aunt principal still `৳5L`) → **Partial return** from Friend `৳2,00,000` (Bank = `৳5.15L`, Friend Active Principal = `৳2,00,000`, status = Open, Net Worth still `৳2.15L`) → **Partial return** to Aunt `৳2,00,000` (Bank = `৳3.15L`, Aunt Active Principal = `৳3,00,000`, status = Open, Net Worth still `৳2.15L`) → **1-step final return** from Friend (`৳2,00,000` principal + `৳15,000` profit; Bank = `৳5.30L`, Friend = Settled, Lifetime Profit = `৳40k`, Monthly Income = `+৳15k` only) → **Opening record test:** adding a pre-existing investment with *"Already existed"* does not alter Bank balance → **Reinvested profit test:** toggling *"Reinvest into Principal"* raises Active Principal & Lifetime Profit without altering Bank → **Loss/Write-Off test:** recording a non-cash loss reduces Active Principal cleanly to `0` (Settled) and adjusts True Net Worth without changing Bank. |
| **M-13** | **Offline Backup & Safe Restore** | **End-to-end required test:** Create multi-book data (accounts, income, expense, transfer with fee, budgets, recurring rules, open & partially repaid Baki, active & settled Investments/Capital Taken with profit entries) → Export backup (test both plain AND password-encrypted) outside app storage → **Uninstall app** → **Reinstall app** → Import backup → Verify Preview matches exact counts and balances → Confirm overwrite → Verify every book, account balance, net worth, transaction count, budget, recurring rule, and Baki/Investment record matches 100%. Additionally: importing a corrupted file or wrong password fails cleanly and leaves existing data completely intact; an older backup format (`v1`) migrates cleanly into newer schema versions (verified by automated test). |
| **M-14** | **Backup Reminders** | After crossing the configured threshold (e.g., 14 days or 25 transactions since last backup, or first 5 transactions with zero backups), Dashboard displays a clear banner reminding that uninstalling deletes local data, with working "Back up now" and "Snooze" actions. Completing a backup clears the banner immediately. |
| **M-15** | **CSV Export** | Exporting active book to CSV creates a valid RFC-4180 UTF-8 (with BOM) `.csv` file saved/shared outside app private storage. Opening it shows accurate columns, formatted decimal amounts (converted cleanly from integer minor units), and properly escaped notes with commas/quotes. |
| **M-16** | **App Lock (PIN & Biometric)** | Enabling a 4-digit PIN prompts for PIN on cold launch and after background timeout. Wrong PIN is rejected (with 30s cooldown after 5 failures). Enabling Biometric allows fingerprint unlock on supported devices (Galaxy S9+) with PIN fallback. PIN is never stored in plaintext or included in backup files. |
| **M-17** | **Settings, Themes & l10n-Ready** | Switching Light / Dark / System updates all screens immediately with readable contrast. Changing number format (`1,00,000.00` ↔ `100,000.00`), date format, first day of week, or first day of month updates formatting and period boundaries everywhere. All UI strings come from localization resource files with zero hardcoded UI text. |
| **M-18** | **Empty, Loading & Error States** | Fresh book with zero transactions, zero budgets, zero Baki, zero recurring rules, and zero search results each display a clean, friendly empty state with a primary action button. Invalid inputs display clear inline errors. No placeholder screens, fake buttons, or TODO stubs exist anywhere. |
