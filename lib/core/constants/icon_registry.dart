import 'package:flutter/material.dart';

/// Maps string keys to [IconData] so icon choices survive serialization.
///
/// Category and account icons are persisted as string keys and resolved at
/// render time through this registry.
class IconRegistry {
  IconRegistry._();

  static const Map<String, IconData> _icons = {
    'category': Icons.category_outlined,
    'restaurant': Icons.restaurant_outlined,
    'restaurant_rounded': Icons.restaurant_rounded,
    'fastfood': Icons.fastfood_outlined,
    'coffee': Icons.coffee_outlined,
    'local_cafe': Icons.local_cafe_outlined,
    'transport': Icons.directions_bus_outlined,
    'car': Icons.directions_car_outlined,
    'train': Icons.train_outlined,
    'taxi': Icons.local_taxi_outlined,
    'fuel': Icons.local_gas_station_outlined,
    'flight': Icons.flight_outlined,
    'shopping': Icons.shopping_bag_outlined,
    'shopping_cart': Icons.shopping_cart_outlined,
    'shopping_basket': Icons.shopping_basket_outlined,
    'clothing': Icons.checkroom_outlined,
    'health': Icons.favorite_outline,
    'medical': Icons.medical_services_outlined,
    'fitness': Icons.fitness_center_outlined,
    'bills': Icons.receipt_long_outlined,
    'utilities': Icons.bolt_outlined,
    'home': Icons.home_outlined,
    'phone': Icons.phone_outlined,
    'internet': Icons.wifi_outlined,
    'entertainment': Icons.movie_outlined,
    'music': Icons.music_note_outlined,
    'gamepad': Icons.sports_esports_outlined,
    'tv': Icons.tv_outlined,
    'education': Icons.school_outlined,
    'book': Icons.menu_book_outlined,
    'travel': Icons.luggage_outlined,
    'beach': Icons.beach_access_outlined,
    'salary': Icons.payments_outlined,
    'work': Icons.work_outline,
    'investment': Icons.trending_up_outlined,
    'chart': Icons.bar_chart_outlined,
    'gift': Icons.card_giftcard_outlined,
    'celebration': Icons.celebration_outlined,
    'wallet': Icons.account_balance_wallet_outlined,
    'bank': Icons.account_balance_outlined,
    'credit_card': Icons.credit_card_outlined,
    'savings': Icons.savings_outlined,
    'cash': Icons.payments_outlined,
    'phone_pay': Icons.phone_iphone_outlined,
    'sports': Icons.sports_basketball_outlined,
    'pets': Icons.pets_outlined,
    'baby': Icons.child_care_outlined,
    'tools': Icons.build_outlined,
    'mail': Icons.mail_outlined,
    'food_other': Icons.lunch_dining_outlined,
    'alcohol': Icons.local_bar_outlined,
    'smoke': Icons.smoke_free_outlined,
    'laundry': Icons.local_laundry_service_outlined,
    'hair': Icons.content_cut_outlined,
    'repair': Icons.handyman_outlined,
    'car_repair': Icons.build_circle_outlined,
    'donation': Icons.volunteer_activism_outlined,
    'insurance': Icons.verified_user_outlined,
    'tax': Icons.request_quote_outlined,
    'subscription': Icons.auto_awesome_outlined,
    'parking': Icons.local_parking_outlined,
    'toll': Icons.toll_outlined,
    'dating': Icons.favorite_outline,
  };

  /// Resolves a key to an icon, falling back to the category icon.
  static IconData resolve(String? key) => _icons[key] ?? Icons.category_outlined;
}
