import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'typography.dart';

ThemeData _build(AppColors c, Brightness brightness) {
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.text,
    onPrimary: c.background,
    secondary: c.accent,
    onSecondary: Colors.white,
    error: c.tag(TagColor.red).foreground,
    onError: Colors.white,
    surface: c.background,
    onSurface: c.text,
    outline: c.border,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: c.background,
    canvasColor: c.background,
    dividerColor: c.border,
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.hover,
    hoverColor: c.hover,
    textTheme: buildTextTheme(c.text, c.muted),
    extensions: [c],
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppText.h3.copyWith(color: c.text),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.background,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.hover,
      elevation: 0,
      height: 60,
      labelTextStyle: WidgetStatePropertyAll(AppText.label.copyWith(color: c.muted)),
    ),
    cardTheme: CardThemeData(
      color: c.background,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: c.border),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: false,
      hintStyle: AppText.body.copyWith(color: c.muted),
      border: InputBorder.none,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.text,
      foregroundColor: c.background,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}

final lightTheme = _build(AppColors.light, Brightness.light);
final darkTheme = _build(AppColors.dark, Brightness.dark);
