# UI/UX Design System — Amar Hisab

**Document Version:** 2.0  
**Status:** Draft — Pending Approval  
**Visual Direction:** Vibrant Modern Fintech (Revolut / Nubank / Linear inspired)  
**Primary Palette:** Electric Indigo & Violet (`#4F46E5` → `#7C3AED`) + Cyan Glow (`#06B6D4`) with **Pure Spring Green** (`#22C55E`) for Income & **Bold Red** (`#EF4444`) for Expense  
**Themes:** Light · Dark · System (default: System)  
**Target Viewport Baseline:** 360×740 dp (Samsung Galaxy S9+) up to large phones & tablets, scaling cleanly to `1.3×` system font size

---

## 1. Design Principles

1. **Speed First (< 10-Second Entry):** Floating blurred bottom dock puts the glowing gradient `+` CTA right under your thumb. Tapping it focuses the tactile calculator keypad immediately—**digits → 1 category tap → Save**. Account defaults to the last-used wallet and date defaults to Today.
2. **Instant Financial Clarity:** Mesh-gradient Hero Card shows **Liquid Balance** (spendable wallets) alongside a frosted-glass **True Net Worth** strip (`Liquid + Invested/Receivable − Capital Held/Payable`) so borrowed/held money never distorts spending decisions.
3. **Modern Depth & Tactile Polish:** Generous `20–24 dp` rounded cards, soft ambient elevation in Light mode, crisp luminous borders in Dark mode, gradient CTA buttons, thick `10–12 dp` gradient progress bars, and tabular numerals (`FontFeature.tabularFigures()`) on every monetary figure.
4. **Accessible & Inclusive by Default:**
   - WCAG AA contrast (`>= 4.5:1` for body text, `>= 3:1` for large numbers/icons) verified across both Light and Dark modes.
   - Minimum `48×48 dp` interactive hit targets for every button, chip, nav item, and keypad key.
   - **Never rely on color alone:** Income pairs green with `+` / `↓` badge; Expense pairs red with `−` / `↑` badge; Budgets pair gradient progress with explicit percentage & status pills (`On Track`, `Alert`, `Over`).
5. **Bangla-Ready Layouts:** All button labels, chips, and card headers allow `30%+` horizontal expansion or graceful wrapping so adding Bangla (`app_bn.arb`) in v1.1 never clips or overflows.

---

## 2. Color Tokens (Electric Indigo & Violet · WCAG AA Verified)

### Brand & Surface Palette
| Token | Light Hex | Dark Hex | Usage | Contrast Check |
|---|---|---|---|---|
| `primary` | `#4F46E5` (Electric Indigo) | `#818CF8` (Luminous Indigo) | Active tabs, focus rings, links, primary icons | White on `#4F46E5` = `6.3:1` · `#818CF8` on `#121826` = `6.2:1` |
| `secondary` | `#7C3AED` (Vivid Violet) | `#A78BFA` (Soft Violet) | Gradient partner for CTAs, Hero Card & active pills | High contrast |
| `accentCyan` | `#06B6D4` | `#22D3EE` | Hero mesh glow highlight, On-Track gradient end | Decorative / large UI accent |
| `primaryGradient` | `#4F46E5` → `#7C3AED` | `#6366F1` → `#8B5CF6` | Primary CTA buttons, floating `+` FAB, active pill segments | White text `>= 4.6:1` |
| `primarySoft` | `#EEF2FF` | `#1E1B4B` | Selected chips, active nav pill fill, selected category tile | `#4338CA` on `#EEF2FF` = `7.8:1` |
| `onPrimarySoft` | `#4338CA` | `#C7D2FE` | Text/icons inside `primarySoft` pills | Passes AAA/AA |
| `background` | `#F4F6FB` (Cool Snow) | `#090D16` (Midnight Obsidian) | Main screen canvas | Clean separation from elevated cards |
| `surface` | `#FFFFFF` | `#121826` (Elevated Slate) | Cards, bottom sheets, keypad surface | Soft depth (L) / luminous separation (D) |
| `surfaceVariant` | `#EEF1FA` | `#1A2236` | Nested list tiles, pill tracks, input fills | Subtle inner grouping |
| `border` | `#E2E7F4` | `#25304B` | Crisp `1 dp` card outlines & dividers | Clean definition without clutter |
| `textPrimary` | `#0F172A` | `#F8FAFC` | Headings, balances, primary titles | `16.4:1` (L) / `16.8:1` (D) |
| `textSecondary` | `#52607A` | `#94A3B8` | Dates, wallet subtitles, helper hints | `6.1:1` (L) / `6.5:1` (D) |

### Financial Semantic Colors (Pure Spring Green & Bold Red)
| Meaning | Light Text / Icon | Light Gradient / Fill | Light Soft Pill | Dark Text / Icon | Dark Soft Pill |
|---|---|---|---|---|---|
| **Income / Profit In (`+`)** | `#15803D` | `#22C55E` → `#16A34A` | `#DCFCE7` | `#4ADE80` | `#052E16` |
| **Expense / Profit Out (`−`)** | `#DC2626` | `#EF4444` → `#DC2626` | `#FEE2E2` | `#F87171` | `#450A0A` |
| **Transfer / Principal Move (`⇄`)** | `#0284C7` | `#0EA5E9` → `#0284C7` | `#E0F2FE` | `#38BDF8` | `#0C4A6E` |
| **Warning / Budget 80%+ / Backup Due** | `#D97706` | `#F59E0B` → `#F97316` | `#FEF3C7` | `#FBBF24` | `#451A03` |
| **Capital Held / Liability** | `#7C3AED` | `#8B5CF6` → `#7C3AED` | `#EDE9FE` | `#C4B5FD` | `#2E1065` |

### Hero Mesh-Gradient Cards
- **Light Mode:** `#312E81` → `#4F46E5` (52%) → `#7C3AED` with subtle soft cyan radial glow orb (`rgba(6, 182, 212, 0.45)`) and translucent frosted-glass inner pills (`rgba(255, 255, 255, 0.16)` + `1 px` `rgba(255, 255, 255, 0.22)` rim).
- **Dark Mode:** `#1E1B4B` → `#4338CA` (55%) → `#6D28D9` with soft cyan glow orb (`rgba(34, 211, 238, 0.38)`) and glowing drop shadow (`rgba(67, 56, 202, 0.35)`).

---

## 3. Typography

- **Primary Font Family:** `Plus Jakarta Sans` (bundled locally in `assets/fonts/` — 100% offline, zero network font fetching) with fallback to system `Roboto` / `Noto Sans Bengali` for Bangla notes & v1.1 UI.
- **Tabular Figures:** Enforced globally on all currency numbers, percentages, dates, and keypad keys (`FontFeature.tabularFigures()`).

| Style Token | Size / Line Height | Weight | Usage |
|---|---|---|---|
| `displayBalance` | `30 sp / 36 sp` | ExtraBold (`800`) | Hero Liquid Balance & Add Entry live amount |
| `titleLarge` | `20 sp / 26 sp` | Bold (`700`) | Screen titles, modal headers |
| `titleMedium` | `16 sp / 22 sp` | Bold (`700`) | Section headers, card titles, Deal principal |
| `bodyLarge` | `15 sp / 22 sp` | SemiBold (`600`) | Transaction titles, button labels, wallet balances |
| `bodyMedium` | `14 sp / 20 sp` | Regular (`400`) | Notes, descriptions, secondary figures |
| `labelMedium` | `12 sp / 16 sp` | Bold (`700`) | Status pills, nav labels, date headers (minimum readable text size) |

---

## 4. Spacing, Radii & Modern Elevation

- **Base Grid:** `4 dp` scale (`4, 8, 12, 16, 20, 24, 32`).
- **Screen Horizontal Padding:** `16 dp`.
- **Card Padding:** `16 dp` standard (`20 dp` on Hero mesh cards).
- **Modern Corner Radii:**
  - Hero mesh cards, bottom sheets & dialogs: `24 dp`
  - Standard elevated cards: `20 dp`
  - Nested activity tiles, keypad keys, primary buttons: `16 dp`
  - Icon squircle badges (`40×40 dp`): `12 dp`
  - Segmented tabs, book switcher, status chips, progress tracks: `999 dp` (full pill)
- **Depth System:**
  - **Light Mode:** Soft multi-layer ambient shadow (`color: #0F172A` at 5% opacity, blur `18`, offset `(0, 6)`) + crisp `1 dp` `#E2E7F4` border.
  - **Dark Mode:** Elevated `#121826` surface + luminous `1 dp` `#25304B` border + subtle colored glow behind Hero Card and primary gradient CTA buttons.
- **Touch Targets:** Minimum `48×48 dp` on every interactive control.

---

## 5. Modern Reusable UI Components

1. **Floating Blurred Bottom Dock (`FloatingNavDock`):**
   - Detached `20 dp` rounded translucent dock floating `12 dp` above the bottom inset with subtle blur (`BackdropFilter`), active `primarySoft` pill indicator, and elevated glowing gradient `+` center button (`52×52 dp`, `16 dp` radius).
2. **Book Switcher Pill:**
   - Top-left pill (`Personal Book ▾` / `Business Book ▾`) with vibrant status dot; opens a 1-tap Book Switcher bottom sheet.
3. **Mesh-Gradient Hero Balance + True Net Worth Card:**
   - Primary **Liquid Balance** (`৳ 3,15,000.00`) + privacy Eye toggle pill (`৳ ••••••`).
   - Frosted-glass **True Net Worth** inner container (auto-shown when active Baki/Investments exist): shows Net Worth + `Invested/Out` and `Held/In` breakdown.
4. **Gradient CTA Buttons (`PrimaryGradientButton`):**
   - `52 dp` tall, `16 dp` radius, `primaryGradient` fill (`#4F46E5` → `#7C3AED`) with soft indigo glow shadow and subtle `0.97` press scale animation.
5. **Gradient Progress Bars (`ModernProgressBar`):**
   - Thick `10–12 dp` rounded pill track (`#E6EAF5` Light / `#1E293B` Dark) with animated gradient fill:
     - **On Track (`<80%`):** `#4F46E5` → `#06B6D4` (Light) / `#818CF8` → `#22D3EE` (Dark)
     - **Alert (`80–99%`):** `#F59E0B` → `#F97316`
     - **Over (`≥100%`):** `#EF4444` → `#DC2626` (Light) / `#F87171` → `#EF4444` (Dark)
6. **Tactile Fast-Entry Calculator Keypad:**
   - Rounded `16 dp` surface keys with built-in `+`, `−`, `×`, `÷` live integer evaluation, paired with pill segmented mode switcher (`Expense | Income | Transfer`) and bold bordered category grid.
7. **Baki & Investments Deal Hero Card:**
   - Mesh-gradient card showing Active Principal, a live **Principal Returned %** progress bar, frosted-glass Total Invested / Lifetime Profit stats, and prominent action pills (`+ Record Profit`, `↑ Top-Up`, `↩ Return Principal + Profit`).
8. **Rounded Pill-Capped Charts (`fl_chart`):**
   - Monthly Cashflow grouped bar chart using Spring Green (`#22C55E` → `#16A34A`) and Bold Red (`#EF4444` → `#DC2626`) pill-capped bars, plus Category Spending Donut + gradient breakdown bars.
9. **Safe Restore Preview Card & Undo Snackbar:**
   - Highlighted `2 dp` primary-bordered preview dialog with `✓ SHA-256 Verified` green badge, per-book verified balances, atomic rollback warning pill, and gradient `Replace & Restore` CTA.
   - 5-second floating Undo snackbar positioned cleanly above the Floating Bottom Dock.

---

## 6. Key Screen Coverage (Pre-Code Mockups Verified)

All 5 core flows have been reviewed visually at `360 dp` Samsung Galaxy S9+ proportions in Light & Dark modes:
1. **Dashboard (Home Tab):** Book Switcher pill, Mesh Hero Card (Liquid + True Net Worth), Spring Green Income & Bold Red Expense cards, Wallets strip, Backup Reminder banner (when due), Gradient Budget Alert card, Recent Activity tiles, Floating Glass Dock + glowing `+` CTA.
2. **Fast Add Transaction (`< 10s`):** Pill mode toggle (`Expense | Income | Transfer`), glowing live amount display, smart default Account + Today date, 4-column category grid (or From/To Wallet + optional Transfer Fee in Transfer mode), tactile calculator keypad, full-width gradient Save CTA.
3. **Baki & Investments Deal Detail:** Mesh Hero Card with Active Principal + live return progress bar + Lifetime Profit frosted stats, 3 primary actions (`Record Profit`, `Top-Up Capital`, `Return Principal + Optional Profit`), Loss/Write-Off menu, chronological ledger.
4. **Reports & Budgets:** Pill switcher (`Reports | Budgets`), period navigator, 1-tap `Include Investment Profit / Shares` filter toggle, Spring Green / Bold Red grouped monthly cashflow bars, category donut & gradient breakdown bars; Budgets hero summary + `Copy last month` + thick gradient progress cards.
5. **Safe Backup & Restore Preview:** Verified SHA-256 & AES-256-GCM status badges, exact book/wallet/entry/deal counts and balances, atomic rollback notice, `Cancel` / `Replace & Restore` confirmation.

---

## 7. App Icon & Splash Concept (Working Branding)

- **App Icon:** Rounded-square vibrant Indigo-to-Violet mesh gradient (`#312E81` → `#4F46E5` → `#7C3AED`) with subtle Cyan glow highlight and crisp white minimalist geometric wallet/ledger + Taka (`৳`) emblem—modern, unmistakable on both light and dark Android wallpapers.
- **Native Splash Screen:** `#F4F6FB` (Light) / `#090D16` (Dark) with centered vibrant brand emblem for an instant `< 1.5s` cold launch.
- **Rebranding Ready:** App display name (`l10n/app_en.arb` + `AndroidManifest.xml`) and Package ID (`com.amarhisab.app`) remain cleanly centralized so you can finalize a unique Play Store brand name before first release.
