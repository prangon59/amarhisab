import 'package:material_ui/material_ui.dart';

/// Semantic color & gradient tokens for Amar Hisab.
///
/// Electric Indigo & Violet brand palette paired with
/// Pure Spring Green (Income) and Bold Red (Expense), WCAG AA verified.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.primary,
    required this.secondary,
    required this.accentCyan,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.income,
    required this.incomeSoft,
    required this.expense,
    required this.expenseSoft,
    required this.transfer,
    required this.transferSoft,
    required this.warning,
    required this.warningSoft,
    required this.liability,
    required this.liabilitySoft,
    required this.progressTrack,
    required this.primaryGradient,
    required this.heroGradient,
    required this.incomeGradient,
    required this.expenseGradient,
    required this.progressOkGradient,
    required this.progressWarningGradient,
    required this.progressExceededGradient,
    required this.dockBackground,
    required this.cardShadowColor,
    required this.heroGlowColor,
    required this.buttonGlowColor,
  });

  final Color primary;
  final Color secondary;
  final Color accentCyan;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  final Color income;
  final Color incomeSoft;
  final Color expense;
  final Color expenseSoft;
  final Color transfer;
  final Color transferSoft;
  final Color warning;
  final Color warningSoft;
  final Color liability;
  final Color liabilitySoft;
  final Color progressTrack;

  final LinearGradient primaryGradient;
  final LinearGradient heroGradient;
  final LinearGradient incomeGradient;
  final LinearGradient expenseGradient;
  final LinearGradient progressOkGradient;
  final LinearGradient progressWarningGradient;
  final LinearGradient progressExceededGradient;

  final Color dockBackground;
  final Color cardShadowColor;
  final Color heroGlowColor;
  final Color buttonGlowColor;

  static const light = AppColorTokens(
    primary: Color(0xFF4F46E5),
    secondary: Color(0xFF7C3AED),
    accentCyan: Color(0xFF06B6D4),
    primarySoft: Color(0xFFEEF2FF),
    onPrimarySoft: Color(0xFF4338CA),
    background: Color(0xFFF4F6FB),
    surface: Color(0xFFFFFFFF),
    surfaceVariant: Color(0xFFEEF1FA),
    border: Color(0xFFE2E7F4),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF52607A),
    income: Color(0xFF15803D),
    incomeSoft: Color(0xFFDCFCE7),
    expense: Color(0xFFDC2626),
    expenseSoft: Color(0xFFFEE2E2),
    transfer: Color(0xFF0284C7),
    transferSoft: Color(0xFFE0F2FE),
    warning: Color(0xFFD97706),
    warningSoft: Color(0xFFFEF3C7),
    liability: Color(0xFF7C3AED),
    liabilitySoft: Color(0xFFEDE9FE),
    progressTrack: Color(0xFFE6EAF5),
    primaryGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
    ),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: [0.0, 0.52, 1.0],
      colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF7C3AED)],
    ),
    incomeGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
    ),
    expenseGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
    ),
    progressOkGradient: LinearGradient(
      colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
    ),
    progressWarningGradient: LinearGradient(
      colors: [Color(0xFFF59E0B), Color(0xFFF97316)],
    ),
    progressExceededGradient: LinearGradient(
      colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
    ),
    dockBackground: Color(0xEBFFFFFF),
    cardShadowColor: Color(0x0D0F172A),
    heroGlowColor: Color(0x524F46E5),
    buttonGlowColor: Color(0x594F46E5),
  );

  static const dark = AppColorTokens(
    primary: Color(0xFF818CF8),
    secondary: Color(0xFFA78BFA),
    accentCyan: Color(0xFF22D3EE),
    primarySoft: Color(0xFF1E1B4B),
    onPrimarySoft: Color(0xFFC7D2FE),
    background: Color(0xFF090D16),
    surface: Color(0xFF121826),
    surfaceVariant: Color(0xFF1A2236),
    border: Color(0xFF25304B),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    income: Color(0xFF4ADE80),
    incomeSoft: Color(0xFF052E16),
    expense: Color(0xFFF87171),
    expenseSoft: Color(0xFF450A0A),
    transfer: Color(0xFF38BDF8),
    transferSoft: Color(0xFF0C4A6E),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF451A03),
    liability: Color(0xFFC4B5FD),
    liabilitySoft: Color(0xFF2E1065),
    progressTrack: Color(0xFF1E293B),
    primaryGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    ),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: [0.0, 0.55, 1.0],
      colors: [Color(0xFF1E1B4B), Color(0xFF4338CA), Color(0xFF6D28D9)],
    ),
    incomeGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF4ADE80), Color(0xFF22C55E)],
    ),
    expenseGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFF87171), Color(0xFFEF4444)],
    ),
    progressOkGradient: LinearGradient(
      colors: [Color(0xFF818CF8), Color(0xFF22D3EE)],
    ),
    progressWarningGradient: LinearGradient(
      colors: [Color(0xFFFBBF24), Color(0xFFFB923C)],
    ),
    progressExceededGradient: LinearGradient(
      colors: [Color(0xFFF87171), Color(0xFFEF4444)],
    ),
    dockBackground: Color(0xEB121826),
    cardShadowColor: Color(0x47000000),
    heroGlowColor: Color(0x594338CA),
    buttonGlowColor: Color(0x616366F1),
  );

  @override
  AppColorTokens copyWith({
    Color? primary,
    Color? secondary,
    Color? accentCyan,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? income,
    Color? incomeSoft,
    Color? expense,
    Color? expenseSoft,
    Color? transfer,
    Color? transferSoft,
    Color? warning,
    Color? warningSoft,
    Color? liability,
    Color? liabilitySoft,
    Color? progressTrack,
    LinearGradient? primaryGradient,
    LinearGradient? heroGradient,
    LinearGradient? incomeGradient,
    LinearGradient? expenseGradient,
    LinearGradient? progressOkGradient,
    LinearGradient? progressWarningGradient,
    LinearGradient? progressExceededGradient,
    Color? dockBackground,
    Color? cardShadowColor,
    Color? heroGlowColor,
    Color? buttonGlowColor,
  }) {
    return AppColorTokens(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      accentCyan: accentCyan ?? this.accentCyan,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      income: income ?? this.income,
      incomeSoft: incomeSoft ?? this.incomeSoft,
      expense: expense ?? this.expense,
      expenseSoft: expenseSoft ?? this.expenseSoft,
      transfer: transfer ?? this.transfer,
      transferSoft: transferSoft ?? this.transferSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      liability: liability ?? this.liability,
      liabilitySoft: liabilitySoft ?? this.liabilitySoft,
      progressTrack: progressTrack ?? this.progressTrack,
      primaryGradient: primaryGradient ?? this.primaryGradient,
      heroGradient: heroGradient ?? this.heroGradient,
      incomeGradient: incomeGradient ?? this.incomeGradient,
      expenseGradient: expenseGradient ?? this.expenseGradient,
      progressOkGradient: progressOkGradient ?? this.progressOkGradient,
      progressWarningGradient:
          progressWarningGradient ?? this.progressWarningGradient,
      progressExceededGradient:
          progressExceededGradient ?? this.progressExceededGradient,
      dockBackground: dockBackground ?? this.dockBackground,
      cardShadowColor: cardShadowColor ?? this.cardShadowColor,
      heroGlowColor: heroGlowColor ?? this.heroGlowColor,
      buttonGlowColor: buttonGlowColor ?? this.buttonGlowColor,
    );
  }

  @override
  AppColorTokens lerp(covariant ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      primary: Color.lerp(primary, other.primary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      accentCyan: Color.lerp(accentCyan, other.accentCyan, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimarySoft: Color.lerp(onPrimarySoft, other.onPrimarySoft, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeSoft: Color.lerp(incomeSoft, other.incomeSoft, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseSoft: Color.lerp(expenseSoft, other.expenseSoft, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      transferSoft: Color.lerp(transferSoft, other.transferSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      liability: Color.lerp(liability, other.liability, t)!,
      liabilitySoft: Color.lerp(liabilitySoft, other.liabilitySoft, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      primaryGradient: LinearGradient.lerp(primaryGradient, other.primaryGradient, t)!,
      heroGradient: LinearGradient.lerp(heroGradient, other.heroGradient, t)!,
      incomeGradient: LinearGradient.lerp(incomeGradient, other.incomeGradient, t)!,
      expenseGradient: LinearGradient.lerp(expenseGradient, other.expenseGradient, t)!,
      progressOkGradient:
          LinearGradient.lerp(progressOkGradient, other.progressOkGradient, t)!,
      progressWarningGradient: LinearGradient.lerp(
        progressWarningGradient,
        other.progressWarningGradient,
        t,
      )!,
      progressExceededGradient: LinearGradient.lerp(
        progressExceededGradient,
        other.progressExceededGradient,
        t,
      )!,
      dockBackground: Color.lerp(dockBackground, other.dockBackground, t)!,
      cardShadowColor: Color.lerp(cardShadowColor, other.cardShadowColor, t)!,
      heroGlowColor: Color.lerp(heroGlowColor, other.heroGlowColor, t)!,
      buttonGlowColor: Color.lerp(buttonGlowColor, other.buttonGlowColor, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColorTokens get colors => Theme.of(this).extension<AppColorTokens>()!;
}
