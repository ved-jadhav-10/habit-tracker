import 'package:material_ui/material_ui.dart';

/// Notion's nine muted tag colours.
enum TagColor { gray, brown, orange, yellow, green, blue, purple, pink, red }

class TagStyle {
  const TagStyle(this.background, this.foreground);
  final Color background;
  final Color foreground;
}

/// Semantic colours for the app, available via `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.border,
    required this.text,
    required this.muted,
    required this.hover,
    required this.accent,
    required this.tags,
  });

  final Color background;
  final Color surface;
  final Color border;
  final Color text;
  final Color muted;
  final Color hover;
  final Color accent;
  final Map<TagColor, TagStyle> tags;

  TagStyle tag(TagColor c) => tags[c]!;

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF7F6F3),
    border: Color(0xFFE9E9E7),
    text: Color(0xFF37352F),
    muted: Color(0xFF787774),
    hover: Color(0xFFEFEFED),
    accent: Color(0xFF2383E2),
    tags: {
      TagColor.gray: TagStyle(Color(0xFFE3E2E0), Color(0xFF32302C)),
      TagColor.brown: TagStyle(Color(0xFFEEE0DA), Color(0xFF442A1E)),
      TagColor.orange: TagStyle(Color(0xFFFADEC9), Color(0xFF49290E)),
      TagColor.yellow: TagStyle(Color(0xFFFDECC8), Color(0xFF402C1B)),
      TagColor.green: TagStyle(Color(0xFFDBEDDB), Color(0xFF1C3829)),
      TagColor.blue: TagStyle(Color(0xFFD3E5EF), Color(0xFF183347)),
      TagColor.purple: TagStyle(Color(0xFFE8DEEE), Color(0xFF412454)),
      TagColor.pink: TagStyle(Color(0xFFF5E0E9), Color(0xFF4C2337)),
      TagColor.red: TagStyle(Color(0xFFFFE2DD), Color(0xFF5D1715)),
    },
  );

  static const dark = AppColors(
    background: Color(0xFF191919),
    surface: Color(0xFF202020),
    border: Color(0xFF2F2F2F),
    text: Color(0xCFFFFFFF),
    muted: Color(0xFF9B9B9B),
    hover: Color(0xFF2A2A2A),
    accent: Color(0xFF529CCA),
    tags: {
      TagColor.gray: TagStyle(Color(0xFF454B4E), Color(0xFFE6E6E6)),
      TagColor.brown: TagStyle(Color(0xFF603B2C), Color(0xFFE6E6E6)),
      TagColor.orange: TagStyle(Color(0xFF854C1D), Color(0xFFE6E6E6)),
      TagColor.yellow: TagStyle(Color(0xFF89632A), Color(0xFFE6E6E6)),
      TagColor.green: TagStyle(Color(0xFF2B593F), Color(0xFFE6E6E6)),
      TagColor.blue: TagStyle(Color(0xFF28456C), Color(0xFFE6E6E6)),
      TagColor.purple: TagStyle(Color(0xFF492F64), Color(0xFFE6E6E6)),
      TagColor.pink: TagStyle(Color(0xFF69314C), Color(0xFFE6E6E6)),
      TagColor.red: TagStyle(Color(0xFF6E3630), Color(0xFFE6E6E6)),
    },
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? border,
    Color? text,
    Color? muted,
    Color? hover,
    Color? accent,
    Map<TagColor, TagStyle>? tags,
  }) =>
      AppColors(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        border: border ?? this.border,
        text: text ?? this.text,
        muted: muted ?? this.muted,
        hover: hover ?? this.hover,
        accent: accent ?? this.accent,
        tags: tags ?? this.tags,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
