# Amar Hisab

> **Private, offline-first personal & small-business income and expense tracker for Android (cross-platform Flutter codebase).**  
> *(Working name: Amar Hisab — rebrandable before v1.0 release.)*

[![License: MIT](https://img.shields.io/badge/License-MIT-4F46E5.svg)](LICENSE)
[![Status](https://img.shields.io/badge/Status-v1.0%20Feature%20Complete%20(Phase%203%20Done)-16A34A.svg)](docs/PROGRESS.md)

---

## Overview

**Amar Hisab** is designed for everyday money tracking in Bangladesh and beyond—where money flows across physical cash, bank accounts, and mobile wallets (bKash, Nagad, Rocket), and where lending/borrowing (**Baki**), informal profit-sharing investments, pooled family capital, and a side business often live on the same phone.

- **100% Offline & Private:** Local SQLite database on your device. No servers, no sign-ups, no ads, no tracking, and zero internet permission.
- **Exact Financial Math:** Every monetary amount is stored in **64-bit integer minor units** (paisa/cents)—never floating point. Balances and True Net Worth derive directly from a unified transaction ledger.
- **Fast Entry (`< 10s`):** Custom calculator keypad with smart default wallet and Today pre-selected.

---

## Features (v1.0 — Implemented & Verified)

- **Separate Books (Workspaces):** `Personal`, `Business`, and custom books with strict balance/category/budget/report isolation.
- **Accounts / Wallets & Transfers:** Cash, Bank, Mobile Wallet (bKash/Nagad/Rocket), and Savings with opening balances + same-book transfers (excluded from income/expense) with optional transfer/cash-out fees.
- **Fast Transactions & 5-Second Undo:** Add/edit/delete income, expense, and transfers with instant Undo snackbar.
- **Baki & Investments + True Net Worth:** Track Baki Lent, Baki Borrowed, Investment Given, and Capital Taken—supporting pre-existing opening balances, top-ups, variable profit received/paid, reinvested profit, partial/full principal returns (including 1-step Principal + Profit settlement), and non-cash Loss/Write-Offs.
- **Dashboard & History:** Liquid Balance + True Net Worth hero card (with 1-tap privacy mask), monthly cashflow, search, multi-filters, and sorting.
- **Reports & Monthly Budgets:** Monthly Income vs. Expense bar charts, Category spending breakdown (with 1-tap Living-Only filter), and monthly category budgets with 80% alert & 100%+ exceeded indicators.
- **Recurring Transactions:** Daily/weekly/monthly/yearly rules with month-end clamping and automatic duplicate-proof catch-up on app launch.
- **Offline Backup, AES-256 Encryption, Safe Restore & CSV Export:** Single versioned `.ahbackup` file with SHA-256 checksum and optional AES-256-GCM password encryption, preview-before-overwrite, atomic SQLite rollback, backup reminders, and RFC-4180 UTF-8 CSV export.
- **App Lock & Themes:** Optional 4-digit PIN (Keystore/Keychain salted hash) + Biometric unlock; Light, Dark, and System themes in vibrant Electric Indigo & Violet; English UI in v1.0, Bangla-ready (`app_en.arb`).

---

## Screenshots

*(Screenshots of the live app on Android will be added in Phase 4 as release polish finishes. Pre-code design specifications are in [`docs/DESIGN.md`](docs/DESIGN.md).)*

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter `3.50.3` (Dart `3.14.3`, stable channel) |
| **State Management** | `flutter_riverpod` (reactive streams scoped to active Book) |
| **Navigation** | `go_router` (`StatefulShellRoute` 4-tab shell + App Lock/Onboarding gate) |
| **Local Database** | `drift` + `sqlite3_flutter_libs` (SQLite WAL mode, `PRAGMA user_version` migrations) |
| **Charts** | `fl_chart` |
| **Security & Crypto** | `cryptography` (AES-256-GCM, PBKDF2-HMAC-SHA256, SHA-256), `flutter_secure_storage`, `local_auth` |
| **File Export / Import** | `file_picker`, `share_plus` (Android SAF / external storage) |
| **Localization** | `flutter_localizations` + `intl` (`.arb` files) |

---

## Prerequisites (Exact Target Versions)

| Tool | Exact Verified Version | Notes |
|---|---|---|
| **OS** | Windows 11 26H2 (64-bit) *(or macOS/Linux)* | iOS builds require macOS + Xcode |
| **Flutter SDK** | `3.50.3` (stable channel, `Dart 3.14.3`) | Installed at `D:\dev\flutter` (`PUB_CACHE=D:\dev\pub-cache`) |
| **Java JDK** | `21 LTS` (`21+35-LTS-2513`) | Required by Android Gradle Plugin |
| **Android SDK** | Platform API `36` (`build-tools;36.0.0`, `minSdk 26` / Android 8.0+) + `adb 37.0.3` | Installed at `D:\dev\Android\Sdk` (`GRADLE_USER_HOME=D:\dev\.gradle`) |
| **Git** | `2.50.0.windows.2` | Local repo initialized on `main` |

---

## Clone & Install

```powershell
git clone https://github.com/prangon59/amarhisab.git
cd amarhisab
flutter pub get
dart run build_runner build
flutter gen-l10n
```

---

## Run on Emulator & Real Android Device (Android 8.0+)

### Real Phone (USB Debugging)
1. On your Android device: **Settings → About phone → Software information → tap Build number 7 times** to enable Developer Options.
2. Go to **Settings → Developer options → enable USB debugging**.
3. Connect via USB cable and tap **Allow USB debugging** on the phone.
4. Verify detection and launch:
   ```powershell
   flutter devices
   flutter run -t lib/main.dart
   ```
   Or build and install the debug APK directly:
   ```powershell
   flutter build apk --debug -t lib/main.dart --target-platform android-arm64
   adb install -r build/app/outputs/flutter-apk/app-debug.apk
   ```

### Android Emulator
```powershell
flutter emulators
flutter emulators --launch <emulator_id>
flutter run
```

---

## Running Analyzer & Tests

```powershell
flutter analyze
flutter test
```

---

## Release Build (Signed Android APK)

*(Configured with R8 shrinking and split-per-ABI builds. Never commit `*.jks`, `*.keystore`, or `android/key.properties` to Git.)*

```powershell
flutter build apk --release --split-per-abi -t lib/main.dart
```
Output APKs: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (~26.7 MB), `app-armeabi-v7a-release.apk`, and `app-x86_64-release.apk`.

### Automated GitHub Releases
Pushing any `v*` tag (e.g., `git tag v1.0.0 && git push origin v1.0.0`) triggers [`.github/workflows/release.yml`](.github/workflows/release.yml), which runs `flutter analyze`, `flutter test`, signs the release APKs using repository secrets (`KEYSTORE_BASE64`, `KEY_PROPERTIES`), and publishes them directly to **GitHub Releases**.

---

## Backup & Restore Guide

> **Important:** Amar Hisab is 100% offline. **Uninstalling the app deletes all local data on the device.** Back up regularly to Google Drive, SD card, or another device.

1. **Export Backup:** Open **More → Backup, Restore & Export → Export Backup** → optionally set a strong encryption password (AES-256-GCM; cannot be recovered if forgotten) → save/share the `.ahbackup` file outside the app.
2. **Restore Backup:** On a fresh install (or existing device), open **Backup, Restore & Export → Import Backup** → pick your `.ahbackup` file → enter password (if encrypted) → verify the **Restore Preview** (book names, entry counts, exact balances) → tap **Replace & Restore**.
3. **Safety Guarantee:** Corrupt files or wrong passwords fail in memory before touching SQLite. Restore runs inside a single atomic SQLite transaction with 100% rollback on failure.

---

## Folder Structure

```text
.
├── docs/
│   ├── PRD.md              # Product Requirements Document (v1.2)
│   ├── ARCHITECTURE.md     # Technical architecture & packages
│   ├── DESIGN.md           # Vibrant Electric Indigo UI design system (v2.0)
│   ├── TASKS.md            # Milestone roadmap (M0 -> Phase 4)
│   ├── DECISIONS.md        # Architecture Decision Records (ADRs)
│   └── PROGRESS.md         # Live milestone tracker
├── lib/                    # Flutter application source (scaffolded in Milestone 1)
├── test/                   # Unit, SQLite integration & widget tests
├── CHANGELOG.md
├── LICENSE                 # MIT License
└── README.md
```

---

## Troubleshooting

- **Low disk space on `C:` drive during Android/Flutter setup:** Place Flutter (`D:\dev\flutter`), Android SDK (`D:\dev\Android\Sdk`), `PUB_CACHE` (`D:\dev\pub-cache`), and `GRADLE_USER_HOME` (`D:\dev\.gradle`) on `D:\` to avoid filling `C:\`.
- **`flutter devices` doesn't show your Android phone:** Install your device manufacturer's USB driver (on Windows), use a data-capable USB cable (not charge-only), set USB mode to *File Transfer (MTP)*, and accept the RSA debugging prompt on the phone.
- **Windows path with spaces (`Error when reading '/main.dart'`):** Always pass `-t lib/main.dart` when running `flutter run` or `flutter build apk` inside a folder containing spaces (e.g., `Software Development lab`).
- **Gradle `Network is unreachable` / IPv6 download error:** Set `$env:JAVA_TOOL_OPTIONS='-Djava.net.preferIPv4Stack=true'` before running Gradle/Flutter Android builds.
- **Drift generated files missing:** Run `dart run build_runner build`. To refresh the versioned schema snapshot after a schema bump, run `dart run drift_dev schema dump lib/data/database/app_database.dart drift_schemas/`.
- **Android licenses not accepted:** Run `flutter doctor --android-licenses`.
