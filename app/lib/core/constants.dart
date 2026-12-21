import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'SmartSpend AI';
  static const String currency = 'Rs.';

  /// Backend address. 10.0.2.2 = "the laptop" when using the Android emulator.
  static const String apiBaseUrl = 'http://10.0.2.2:8000';
}

class ExpenseCategory {
  final String name;
  final IconData icon;
  final Color color;
  const ExpenseCategory(this.name, this.icon, this.color);
}

const List<ExpenseCategory> kCategories = [
  ExpenseCategory('Food', Icons.restaurant, Color(0xFFFF7043)),
  ExpenseCategory('Transport', Icons.directions_car, Color(0xFF42A5F5)),
  ExpenseCategory('Shopping', Icons.shopping_bag, Color(0xFFAB47BC)),
  ExpenseCategory('Bills', Icons.receipt_long, Color(0xFFFFCA28)),
  ExpenseCategory('Health', Icons.favorite, Color(0xFFEF5350)),
  ExpenseCategory('Education', Icons.school, Color(0xFF26A69A)),
  ExpenseCategory('Entertainment', Icons.movie, Color(0xFF7E57C2)),
  ExpenseCategory('Other', Icons.more_horiz, Color(0xFF78909C)),
];


/// Finds a category by its name (falls back to "Other").
ExpenseCategory categoryByName(String name) {
  return kCategories.firstWhere(
    (c) => c.name == name,
    orElse: () => kCategories.last,
  );
}