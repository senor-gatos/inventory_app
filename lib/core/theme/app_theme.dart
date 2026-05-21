import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get light {
    const seed = Color(0xFF2E7D32); // deep green
    return ThemeData(
      colorSchemeSeed: seed,
      brightness: Brightness.light,
      useMaterial3: true,
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }
}

// Low-stock colors
const kLowStockBg = Color(0xFFFFF3E0);
const kLowStockBorder = Color(0xFFE65100);
