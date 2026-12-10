import 'package:material_ui/material_ui.dart';

import 'logic/ride_advisor.dart';

/// Palette « roadbook » : la couleur de l'écran porte le verdict.
abstract final class Palette {
  /// Maillot jaune : tu peux y aller.
  static const jersey = Color(0xFFF6D31F);

  /// Gravier : possible, à toi de voir.
  static const gravel = Color(0xFFDCD8CD);

  /// Ciel d'orage : pas aujourd'hui.
  static const storm = Color(0xFF26405F);

  /// Bitume : le texte sur fond clair.
  static const asphalt = Color(0xFF1E2329);

  /// Craie : le texte sur fond sombre.
  static const chalk = Color(0xFFEDF1F5);

  /// Flamme rouge : repère « maintenant » sur le profil.
  static const flag = Color(0xFFD7322A);
}

class VerdictStyle {
  const VerdictStyle({
    required this.background,
    required this.ink,
    required this.word,
    required this.brightness,
  });

  final Color background;
  final Color ink;
  final String word;
  final Brightness brightness;

  Color get muted => ink.withValues(alpha: 0.62);
  Color get faint => ink.withValues(alpha: 0.16);

  static VerdictStyle of(Verdict? v) => switch (v) {
        Verdict.go => const VerdictStyle(
            background: Palette.jersey,
            ink: Palette.asphalt,
            word: 'Vas-y.',
            brightness: Brightness.light,
          ),
        Verdict.maybe => const VerdictStyle(
            background: Palette.gravel,
            ink: Palette.asphalt,
            word: 'Jouable.',
            brightness: Brightness.light,
          ),
        Verdict.no => const VerdictStyle(
            background: Palette.storm,
            ink: Palette.chalk,
            word: 'Pas aujourd’hui.',
            brightness: Brightness.dark,
          ),
        null => const VerdictStyle(
            background: Palette.gravel,
            ink: Palette.asphalt,
            word: '…',
            brightness: Brightness.light,
          ),
      };
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.jersey,
    primary: Palette.asphalt,
    surface: const Color(0xFFF7F6F2),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Barlow',
    scaffoldBackgroundColor: Palette.gravel,
    sliderTheme: const SliderThemeData(
      activeTrackColor: Palette.asphalt,
      thumbColor: Palette.asphalt,
      inactiveTrackColor: Color(0x331E2329),
      overlayColor: Color(0x221E2329),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Palette.asphalt : null),
    ),
  );
}

const display = 'BarlowCondensed';
