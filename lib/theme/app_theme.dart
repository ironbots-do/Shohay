import 'package:flutter/material.dart';

abstract final class ShohayColors {
  static const crimson = Color(0xFFC8102E);
  static const crimsonDark = Color(0xFF8E0B1E);
  static const paleRose = Color(0xFFFFF1F3);
  static const maroonText = Color(0xFF3A0811);
  static const muted = Color(0xFF78666A);
  static const success = Color(0xFF327A55);
  static const darkCrimson = Color(0xFFFF8797);
  static const darkMuted = Color(0xFFD0B7BD);
  static const darkSuccess = Color(0xFF86D7A5);
  static const darkBackground = Color(0xFF1A0A0D);
  static const darkCard = Color(0xFF2B171B);
  static const darkText = Color(0xFFFFF1F3);

  static const legacyRed = crimson;
  static const legacyDeepRed = crimsonDark;
  static const legacyLightInk = maroonText;
  static const legacyDarkEdge = Color(0xFFC48B98);
  static const legacyLightEdge = Color(0xFFA65A69);
  static const legacyLightBackground = paleRose;
  static const legacyLightBackgroundEnd = paleRose;
  static const legacyDarkBackground = darkBackground;
  static const legacyDarkBackgroundEnd = darkBackground;
}

abstract final class ShohaySpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class ShohayRadii {
  static const card = 24.0;
  static const button = 28.0;
  static const chip = 20.0;
}

abstract final class ShohayTextStyles {
  static const title = TextStyle(
    color: ShohayColors.maroonText,
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );
  static const body = TextStyle(
    color: ShohayColors.maroonText,
    fontSize: 14,
  );
}

final ValueNotifier<bool> darkMode = ValueNotifier<bool>(false);

const red = ShohayColors.legacyRed;
const deepRed = ShohayColors.legacyDeepRed;

Color get ink => darkMode.value ? Colors.white : ShohayColors.legacyLightInk;

Color get edge =>
    darkMode.value ? ShohayColors.legacyDarkEdge : ShohayColors.legacyLightEdge;

BoxDecoration cardDecoration({bool action = false, double radius = 36}) =>
    BoxDecoration(
      color: action
          ? ShohayColors.crimson
          : darkMode.value
              ? ShohayColors.darkCard
              : Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: action ? ShohayColors.crimsonDark : edge,
      ),
      boxShadow: [
        BoxShadow(
          color: darkMode.value ? Colors.black26 : const Color(0x18000000),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );

abstract final class AppTheme {
  static final ThemeData light = _createTheme(false);
  static final ThemeData dark = _createTheme(true);

  static ThemeData _createTheme(bool isDark) => ThemeData(
        useMaterial3: true,
        fontFamilyFallback: const ['ShohayBangla'],
        colorScheme: ColorScheme.fromSeed(
          seedColor: red,
          brightness: isDark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: isDark ? ShohayColors.darkCrimson : ShohayColors.crimson,
          onPrimary: isDark ? const Color(0xff390710) : Colors.white,
          surface: isDark ? const Color(0xFF170407) : const Color(0xFFFFF0F2),
        ),
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          centerTitle: true,
        ),
      );
}
