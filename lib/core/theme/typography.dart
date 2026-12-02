import 'package:material_ui/material_ui.dart';

const _sans = 'Inter';
const _mono = 'JetBrainsMono';

/// Notion-like type scale. Colours are applied by the theme.
class AppText {
  static const pageTitle = TextStyle(
    fontFamily: _sans, fontSize: 30, fontWeight: FontWeight.w700, height: 1.2);
  static const h1 = TextStyle(
    fontFamily: _sans, fontSize: 24, fontWeight: FontWeight.w700, height: 1.25);
  static const h2 = TextStyle(
    fontFamily: _sans, fontSize: 19, fontWeight: FontWeight.w600, height: 1.3);
  static const h3 = TextStyle(
    fontFamily: _sans, fontSize: 16, fontWeight: FontWeight.w600, height: 1.35);
  static const body = TextStyle(
    fontFamily: _sans, fontSize: 15, fontWeight: FontWeight.w400, height: 1.45);
  static const bodyMedium = TextStyle(
    fontFamily: _sans, fontSize: 15, fontWeight: FontWeight.w500, height: 1.45);
  static const small = TextStyle(
    fontFamily: _sans, fontSize: 13, fontWeight: FontWeight.w400, height: 1.4);
  static const label = TextStyle(
    fontFamily: _sans, fontSize: 12, fontWeight: FontWeight.w500, height: 1.3,
    letterSpacing: 0.2);

  /// Numbers in stats and dashboards.
  static const mono = TextStyle(
    fontFamily: _mono, fontSize: 14, fontWeight: FontWeight.w500, height: 1.3);
  static const monoLarge = TextStyle(
    fontFamily: _mono, fontSize: 28, fontWeight: FontWeight.w500, height: 1.15);
}

TextTheme buildTextTheme(Color text, Color muted) => TextTheme(
      displayLarge: AppText.pageTitle.copyWith(color: text),
      headlineLarge: AppText.h1.copyWith(color: text),
      headlineMedium: AppText.h2.copyWith(color: text),
      titleLarge: AppText.h2.copyWith(color: text),
      titleMedium: AppText.h3.copyWith(color: text),
      titleSmall: AppText.bodyMedium.copyWith(color: text),
      bodyLarge: AppText.body.copyWith(color: text),
      bodyMedium: AppText.body.copyWith(color: text),
      bodySmall: AppText.small.copyWith(color: muted),
      labelLarge: AppText.bodyMedium.copyWith(color: text),
      labelMedium: AppText.label.copyWith(color: muted),
      labelSmall: AppText.label.copyWith(color: muted),
    );
