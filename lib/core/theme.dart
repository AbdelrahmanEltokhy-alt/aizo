import 'package:flutter/material.dart';

/// Aizo colour palette: red / black / white, with orange and blue as accents.
class C {
  static const red = Color(0xFFE11D2E);
  static const black = Color(0xFF0B0B0F);
  static const white = Colors.white;
  static const orange = Color(0xFFFF8A1F);
  static const blue = Color(0xFF2D7DFF);
  static const grey = Color(0xFF6B7280);
  static const light = Color(0xFFF3F3F6);
}

OutlineInputBorder _border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c));

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
      seedColor: C.red, primary: C.red, secondary: C.orange, tertiary: C.blue, surface: C.white),
  scaffoldBackgroundColor: C.white,
  appBarTheme: const AppBarTheme(
      backgroundColor: C.black, foregroundColor: C.white, centerTitle: true),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: C.light,
    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
    hintStyle: const TextStyle(color: C.grey),
    prefixIconColor: C.grey,
    border: _border(Colors.transparent),
    enabledBorder: _border(Colors.transparent),
    focusedBorder: _border(C.red),
    errorBorder: _border(C.red),
    focusedErrorBorder: _border(C.red),
  ),
  cardTheme: CardThemeData(
    color: C.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16), side: const BorderSide(color: C.light, width: 1.5)),
  ),
  navigationBarTheme: const NavigationBarThemeData(backgroundColor: C.white, indicatorColor: Color(0x22E11D2E)),
  chipTheme: const ChipThemeData(backgroundColor: C.light, selectedColor: Color(0x33E11D2E), side: BorderSide.none),
  textTheme: const TextTheme(
    titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.black),
    titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: C.black),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: C.red,
      foregroundColor: C.white,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: C.red, textStyle: const TextStyle(fontWeight: FontWeight.w700)),
  ),
);
