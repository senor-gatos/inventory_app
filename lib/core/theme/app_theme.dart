import 'package:flutter/material.dart';

class AppTheme {
  static const _seed = Color(0xFF2E7D32);

  static ThemeData get light => ThemeData(
        colorSchemeSeed: _seed,
        brightness: Brightness.light,
        useMaterial3: true,
        cardTheme: _cardTheme,
        inputDecorationTheme: _inputTheme,
      );

  static ThemeData get dark => ThemeData(
        colorSchemeSeed: _seed,
        brightness: Brightness.dark,
        useMaterial3: true,
        cardTheme: _cardTheme,
        inputDecorationTheme: _inputTheme,
      );

  static const _cardTheme = CardThemeData(
    elevation: 1,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
  );

  static const _inputTheme = InputDecorationTheme(
    border: OutlineInputBorder(),
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  );
}

// Low-stock colors — work on both light and dark
const kLowStockBg = Color(0xFFFFF3E0);
const kLowStockBgDark = Color(0xFF3E2000);
const kLowStockBorder = Color(0xFFE65100);
