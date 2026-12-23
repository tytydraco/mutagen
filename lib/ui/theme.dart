import 'package:material_ui/material_ui.dart';

// Neutral greys, so the interface never tints how the art looks.
const ground = Color(0xFF151515);
const panel = Color(0xFF212121);
const raised = Color(0xFF2E2E2E);
const ink = Color(0xFFF2F2F2);
const inkSoft = Color(0xFFB4B4B4);
const accent = Color(0xFFFF93AE);
const onAccent = Color(0xFF3A0716);

ThemeData appTheme() {
  const scheme = ColorScheme.dark(
    primary: accent,
    onPrimary: onAccent,
    secondary: accent,
    onSecondary: onAccent,
    secondaryContainer: Color(0xFF5A2A38),
    onSecondaryContainer: ink,
    surface: panel,
    onSurface: ink,
    onSurfaceVariant: inkSoft,
    surfaceContainerHighest: raised,
    outline: Color(0xFF6A6A6A),
    outlineVariant: Color(0xFF3C3C3C),
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Figtree',
    scaffoldBackgroundColor: ground,
    appBarTheme: const AppBarTheme(
      backgroundColor: ground,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(fontFamily: 'Figtree', fontSize: 20, fontWeight: FontWeight.w800, color: ink),
    ),
    sliderTheme: const SliderThemeData(trackHeight: 4, inactiveTrackColor: Color(0xFF484848)),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w600, fontSize: 15),
        minimumSize: const Size(48, 48),
      ),
    ),
  );
}
