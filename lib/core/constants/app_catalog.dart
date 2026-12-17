import 'package:material_ui/material_ui.dart';

/// Curated offline icons, vibrant accent colors, and supported currencies.
abstract final class AppIconCatalog {
  static const Map<String, IconData> all = {
    'restaurant': Icons.restaurant_rounded,
    'directions_bus': Icons.directions_bus_rounded,
    'shopping_basket': Icons.shopping_basket_rounded,
    'home': Icons.home_rounded,
    'bolt': Icons.bolt_rounded,
    'smartphone': Icons.smartphone_rounded,
    'medical_services': Icons.medical_services_rounded,
    'school': Icons.school_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'family_restroom': Icons.family_restroom_rounded,
    'movie': Icons.movie_rounded,
    'more_horiz': Icons.more_horiz_rounded,
    'payments': Icons.payments_rounded,
    'laptop': Icons.laptop_mac_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
    'star': Icons.star_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'attach_money': Icons.attach_money_rounded,
    'inventory_2': Icons.inventory_2_rounded,
    'local_shipping': Icons.local_shipping_rounded,
    'store': Icons.store_rounded,
    'groups': Icons.groups_rounded,
    'delivery_dining': Icons.delivery_dining_rounded,
    'campaign': Icons.campaign_rounded,
    'build': Icons.build_rounded,
    'handyman': Icons.handyman_rounded,
    'point_of_sale': Icons.point_of_sale_rounded,
    'work': Icons.work_rounded,
    'handshake': Icons.handshake_rounded,
    'percent': Icons.percent_rounded,
    'account_balance': Icons.account_balance_rounded,
    'savings': Icons.savings_rounded,
    'person': Icons.person_rounded,
    'storefront': Icons.storefront_rounded,
    'coffee': Icons.coffee_rounded,
    'local_gas_station': Icons.local_gas_station_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'flight': Icons.flight_rounded,
    'pets': Icons.pets_rounded,
    'category': Icons.category_rounded,
  };

  static const List<String> categoryPickerKeys = [
    'restaurant',
    'directions_bus',
    'shopping_basket',
    'home',
    'bolt',
    'smartphone',
    'medical_services',
    'school',
    'shopping_bag',
    'coffee',
    'local_gas_station',
    'family_restroom',
    'movie',
    'fitness_center',
    'flight',
    'pets',
    'payments',
    'laptop',
    'work',
    'store',
    'inventory_2',
    'local_shipping',
    'campaign',
    'star',
    'card_giftcard',
    'savings',
    'handshake',
    'more_horiz',
  ];

  static IconData iconFor(String key) => all[key] ?? Icons.category_rounded;

  static IconData iconForAccountType(String type) => switch (type) {
    'cash' => Icons.payments_rounded,
    'bank' => Icons.account_balance_rounded,
    'mobile_wallet' => Icons.smartphone_rounded,
    'savings' => Icons.savings_rounded,
    _ => Icons.account_balance_wallet_rounded,
  };
}

abstract final class AppPaletteCatalog {
  static const List<int> accentColors = [
    0xFF4F46E5, // Electric Indigo
    0xFF7C3AED, // Vivid Violet
    0xFF06B6D4, // Cyan Glow
    0xFF0284C7, // Sky Blue
    0xFF16A34A, // Spring Green
    0xFF0D9488, // Teal
    0xFFD97706, // Warm Amber
    0xFFEA580C, // Tangerine
    0xFFDC2626, // Bold Red
    0xFFDB2777, // Magenta
    0xFF2563EB, // Cobalt
    0xFF64748B, // Slate
  ];
}

class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.name,
    this.decimalDigits = 2,
  });

  final String code;
  final String symbol;
  final String name;
  final int decimalDigits;

  static const List<CurrencyOption> popular = [
    CurrencyOption(code: 'BDT', symbol: '৳', name: 'Bangladeshi Taka'),
    CurrencyOption(code: 'USD', symbol: r'$', name: 'US Dollar'),
    CurrencyOption(code: 'INR', symbol: '₹', name: 'Indian Rupee'),
    CurrencyOption(code: 'EUR', symbol: '€', name: 'Euro'),
    CurrencyOption(code: 'GBP', symbol: '£', name: 'British Pound'),
    CurrencyOption(code: 'AED', symbol: 'د.إ', name: 'UAE Dirham'),
    CurrencyOption(code: 'SAR', symbol: '﷼', name: 'Saudi Riyal'),
    CurrencyOption(code: 'MYR', symbol: 'RM', name: 'Malaysian Ringgit'),
    CurrencyOption(code: 'CAD', symbol: r'C$', name: 'Canadian Dollar'),
    CurrencyOption(code: 'AUD', symbol: r'A$', name: 'Australian Dollar'),
  ];
}
