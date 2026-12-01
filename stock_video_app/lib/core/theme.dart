import 'package:flutter/material.dart';

const _bg = Color(0xFF0F0A1E);

final darkTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorSchemeSeed: const Color(0xFF7C4DFF),
  scaffoldBackgroundColor: _bg,
  appBarTheme: const AppBarTheme(backgroundColor: _bg, surfaceTintColor: Colors.transparent),
  navigationBarTheme: const NavigationBarThemeData(backgroundColor: Color(0xFF181030)),
);
