import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Colour tokens for one theme.
@immutable
class Tokens {
  const Tokens({
    required this.bg,
    required this.bgBottom,
    required this.panel,
    required this.card,
    required this.text,
    required this.ring,
    required this.accent,
    required this.btnText,
    required this.chipSel,
    required this.chipSelText,
    required this.chipBg,
    required this.setBg,
    required this.setIcon,
    required this.addOuter,
    required this.addInner,
    required this.addPlus,
    required this.circleLabel,
    required this.dateChip,
    required this.dateText,
    required this.iconMuted,
    required this.endLine,
    required this.swPanel,
    required this.swBack,
    required this.mascot,
    required this.dark,
  });

  /// Background, top → bottom gradient.
  final Color bg, bgBottom;
  final Color panel, card, text;

  /// State rings on the cards.
  final Color ring;

  /// Record button, primary buttons, undo.
  final Color accent;

  /// Text and icons on [accent].
  final Color btnText;
  final Color chipSel, chipSelText, chipBg;
  final Color setBg, setIcon;
  final Color addOuter, addInner, addPlus;

  /// The curved words on the Completed / Upcoming circles.
  final Color circleLabel;
  final Color dateChip, dateText, iconMuted, endLine;
  final Color swPanel, swBack;

  /// The mascot's body colour in this theme.
  final Color mascot;
  final bool dark;

  Color get undoBg => accent;
  Color get undoIcon => btnText;

  static const blue = Color(0xFF0A77F6);
  static const pink = Color(0xFFED1755);
  static const muted = Color(0xFFA4A4A8);

  static Tokens lerp(Tokens a, Tokens b, double t) {
    Color c(Color x, Color y) => Color.lerp(x, y, t)!;
    return Tokens(
      bg: c(a.bg, b.bg),
      bgBottom: c(a.bgBottom, b.bgBottom),
      panel: c(a.panel, b.panel),
      card: c(a.card, b.card),
      text: c(a.text, b.text),
      ring: c(a.ring, b.ring),
      accent: c(a.accent, b.accent),
      btnText: c(a.btnText, b.btnText),
      chipSel: c(a.chipSel, b.chipSel),
      chipSelText: c(a.chipSelText, b.chipSelText),
      chipBg: c(a.chipBg, b.chipBg),
      setBg: c(a.setBg, b.setBg),
      setIcon: c(a.setIcon, b.setIcon),
      addOuter: c(a.addOuter, b.addOuter),
      addInner: c(a.addInner, b.addInner),
      addPlus: c(a.addPlus, b.addPlus),
      circleLabel: c(a.circleLabel, b.circleLabel),
      dateChip: c(a.dateChip, b.dateChip),
      dateText: c(a.dateText, b.dateText),
      iconMuted: c(a.iconMuted, b.iconMuted),
      endLine: c(a.endLine, b.endLine),
      swPanel: c(a.swPanel, b.swPanel),
      swBack: c(a.swBack, b.swBack),
      mascot: c(a.mascot, b.mascot),
      dark: t < .5 ? a.dark : b.dark,
    );
  }
}

class AppThemeDef {
  const AppThemeDef(this.swatch, this.tokens, {this.free = false});

  /// (inner, outer) colours of the swatch in Appearance.
  final (Color, Color) swatch;
  final Tokens tokens;
  final bool free;
}

Color _h(int v) => Color(0xFF000000 | v);

/// A light theme; unspecified tokens follow the panel / text.
Tokens _light({
  required int bg,
  int? bgBottom,
  required int panel,
  int card = 0xFFFFFF,
  int text = 0x303030,
  required int ring,
  required int accent,
  int btnText = 0xFFFFFF,
  required int chipSel,
  int chipSelText = 0xFFFFFF,
  required int setBg,
  required int setIcon,
  required int addOuter,
  required int addInner,
  required int addPlus,
  required int circleLabel,
  int? mascot,
}) {
  return Tokens(
    bg: _h(bg),
    bgBottom: _h(bgBottom ?? bg),
    panel: _h(panel),
    card: _h(card),
    text: _h(text),
    ring: _h(ring),
    accent: _h(accent),
    btnText: _h(btnText),
    chipSel: _h(chipSel),
    chipSelText: _h(chipSelText),
    chipBg: _h(card),
    setBg: _h(setBg),
    setIcon: _h(setIcon),
    addOuter: _h(addOuter),
    addInner: _h(addInner),
    addPlus: _h(addPlus),
    circleLabel: _h(circleLabel),
    dateChip: _h(panel),
    dateText: Color.lerp(_h(text), _h(panel), .2)!,
    iconMuted: Color.lerp(_h(text), _h(panel), .7)!,
    endLine: _h(card),
    swPanel: _h(0xFFFFFF),
    swBack: _h(0xF4F4F4),
    mascot: _h(mascot ?? accent),
    dark: false,
  );
}

Tokens _darkT({
  required int bg,
  int? bgBottom,
  required int panel,
  required int card,
  required int text,
  required int ring,
  required int accent,
  int btnText = 0xFFFFFF,
  required int chipSel,
  required int chipSelText,
  required int setBg,
  required int setIcon,
  required int addOuter,
  required int addInner,
  required int addPlus,
  required int circleLabel,
  required int swPanel,
  int? mascot,
}) {
  return Tokens(
    bg: _h(bg),
    bgBottom: _h(bgBottom ?? bg),
    panel: _h(panel),
    card: _h(card),
    text: _h(text),
    ring: _h(ring),
    accent: _h(accent),
    btnText: _h(btnText),
    chipSel: _h(chipSel),
    chipSelText: _h(chipSelText),
    chipBg: _h(card),
    setBg: _h(setBg),
    setIcon: _h(setIcon),
    addOuter: _h(addOuter),
    addInner: _h(addInner),
    addPlus: _h(addPlus),
    circleLabel: _h(circleLabel),
    dateChip: _h(panel),
    dateText: Color.lerp(_h(text), _h(panel), .25)!,
    iconMuted: Color.lerp(_h(text), _h(panel), .65)!,
    endLine: _h(card),
    swPanel: _h(swPanel),
    swBack: Color.lerp(_h(swPanel), const Color(0xFFFFFFFF), .08)!,
    mascot: _h(mascot ?? accent),
    dark: true,
  );
}

/// The 12 themes, colours measured from the reference screenshots.
final themes = <AppThemeDef>[
  // 0 · white
  AppThemeDef(
    (_h(0xD8D8D8), _h(0xEFEFEF)),
    free: true,
    _light(
      bg: 0xFFFFFF,
      panel: 0xF3F3F3,
      ring: 0x0080FF,
      accent: 0xFF375F,
      chipSel: 0x303030,
      setBg: 0xF1F1F1,
      setIcon: 0xD0D0D0,
      addOuter: 0xE8EE00,
      addInner: 0xF8FF00,
      addPlus: 0xD0D600,
      circleLabel: 0xC8C8CA,
      mascot: 0xFFCC00,
    ),
  ),
  // 1 · sand + olive
  AppThemeDef(
    (_h(0xBF9E8F), _h(0xE4D7CF)),
    _light(
      bg: 0xF0E5DC,
      bgBottom: 0xE5D4C5,
      panel: 0xF9F2EC,
      text: 0x342E2A,
      ring: 0xC2BF50,
      accent: 0xC2BF50,
      chipSel: 0xC2BF50,
      setBg: 0xC2BF50,
      setIcon: 0xFFFFFF,
      addOuter: 0xC9AC9A,
      addInner: 0xDFC7BA,
      addPlus: 0xB8957F,
      circleLabel: 0xE4D3C5,
    ),
  ),
  // 2 · coral pink
  AppThemeDef(
    (_h(0xF36676), _h(0xFABFC5)),
    _light(
      bg: 0xF2A09E,
      bgBottom: 0xF9D8D6,
      panel: 0xFBE9E9,
      ring: 0xEF8884,
      accent: 0xEF8884,
      chipSel: 0xEF8884,
      setBg: 0xF9DCDC,
      setIcon: 0xEF8884,
      addOuter: 0xF6C5C4,
      addInner: 0xF9DCDC,
      addPlus: 0xEF8884,
      circleLabel: 0xF3AEAC,
    ),
  ),
  // 3 · sky blue
  AppThemeDef(
    (_h(0x93D9FD), _h(0xD1EEFC)),
    _light(
      bg: 0xE0F4FF,
      bgBottom: 0xA7DFFF,
      panel: 0xF1FAFF,
      ring: 0x52C0FF,
      accent: 0x52C0FF,
      btnText: 0x163447,
      chipSel: 0x52C0FF,
      setBg: 0xF1FAFF,
      setIcon: 0x52C0FF,
      addOuter: 0xF4F400,
      addInner: 0xFFFF00,
      addPlus: 0xDAD200,
      circleLabel: 0x52C0FF,
      mascot: 0xFFD43B,
    ),
  ),
  // 4 · sage night
  AppThemeDef(
    (_h(0x759379), _h(0xC4D1C7)),
    _darkT(
      bg: 0x000000,
      bgBottom: 0x181D17,
      panel: 0x272D25,
      card: 0x30392E,
      text: 0xC9D6C9,
      ring: 0xEE8231,
      accent: 0xEE8231,
      chipSel: 0xB8C8B9,
      chipSelText: 0x30392E,
      setBg: 0x30392E,
      setIcon: 0x8FA390,
      addOuter: 0x5E6D5F,
      addInner: 0x707F71,
      addPlus: 0x4C5A4D,
      circleLabel: 0x6B796A,
      swPanel: 0x30392E,
    ),
  ),
  // 5 · black + yellow (first launch)
  AppThemeDef(
    (_h(0x000000), _h(0x8D8D8D)),
    _darkT(
      bg: 0x000000,
      panel: 0x121212,
      card: 0x242424,
      text: 0xFFFFFF,
      ring: 0xFFF700,
      accent: 0xFFF700,
      btnText: 0x000000,
      chipSel: 0xB8B8B8,
      chipSelText: 0x000000,
      setBg: 0x1E1E1E,
      setIcon: 0x6A6A6A,
      addOuter: 0x333333,
      addInner: 0x121212,
      addPlus: 0x6A6A6A,
      circleLabel: 0x9A9A9A,
      swPanel: 0x2A2A2A,
    ),
  ),
  // 6 · greige + orange
  AppThemeDef(
    (_h(0xC6BEB3), _h(0xE5E4E0)),
    _light(
      bg: 0xE8E3DC,
      panel: 0xF5F2EC,
      ring: 0xFF6F00,
      accent: 0xFF6F00,
      chipSel: 0x00C2FF,
      setBg: 0xF5F2EC,
      setIcon: 0xCFC9BE,
      addOuter: 0x7DDFFF,
      addInner: 0x9CE7FF,
      addPlus: 0x00B4EE,
      circleLabel: 0xC7C0B5,
    ),
  ),
  // 7 · peach
  AppThemeDef(
    (_h(0xF2563D), _h(0xF7B7AB)),
    _light(
      bg: 0xFFEDE2,
      panel: 0xFFF5ED,
      text: 0x372E2A,
      ring: 0xFF7043,
      accent: 0xFF7043,
      chipSel: 0xFF7043,
      setBg: 0xFF9A6F,
      setIcon: 0xFFFFFF,
      addOuter: 0xFFAF94,
      addInner: 0xFFC9B3,
      addPlus: 0xFF8A66,
      circleLabel: 0xF0C1AC,
    ),
  ),
  // 8 · rose
  AppThemeDef(
    (_h(0xD52162), _h(0xED9EBD)),
    _light(
      bg: 0xFAE4EB,
      bgBottom: 0xF5C4D4,
      panel: 0xFDF2F6,
      text: 0x332B2E,
      ring: 0xD54C6E,
      accent: 0xD54C6E,
      chipSel: 0xD54C6E,
      setBg: 0xE07694,
      setIcon: 0xFFFFFF,
      addOuter: 0xF2A7BE,
      addInner: 0xF4BBD1,
      addPlus: 0xEE81A2,
      circleLabel: 0xE2B7C5,
    ),
  ),
  // 9 · lilac + tangerine
  AppThemeDef(
    (_h(0xE2A3FC), _h(0xF2D8FD)),
    _light(
      bg: 0xFDD3FF,
      bgBottom: 0xEEBDFE,
      panel: 0xFFDFFF,
      card: 0xFFEEFF,
      text: 0x3D2359,
      ring: 0xFF7A3C,
      accent: 0xFF7A3C,
      chipSel: 0xFF7A3C,
      setBg: 0xFF7A3C,
      setIcon: 0xFFFFFF,
      addOuter: 0xD496EC,
      addInner: 0xEBBCFF,
      addPlus: 0xC77FE3,
      circleLabel: 0xD7A0EC,
    ),
  ),
  // 10 · mint + blue
  AppThemeDef(
    (_h(0x27BC7A), _h(0xA0E4C8)),
    _light(
      bg: 0xE1F8ED,
      bgBottom: 0xC2EDD8,
      panel: 0xF0FBF6,
      text: 0x29332F,
      ring: 0x68A0FF,
      accent: 0x68A0FF,
      chipSel: 0x68A0FF,
      setBg: 0x68A0FF,
      setIcon: 0xFFFFFF,
      addOuter: 0xBDEAD5,
      addInner: 0xE3F9EE,
      addPlus: 0x8FCFB0,
      circleLabel: 0xA9D9C4,
    ),
  ),
  // 11 · navy
  AppThemeDef(
    (_h(0x181C35), _h(0x989AA6)),
    _darkT(
      bg: 0x1A2342,
      bgBottom: 0x26355C,
      panel: 0x212E51,
      card: 0x293960,
      text: 0xDBE7F4,
      ring: 0x7CB8DF,
      accent: 0x7CB8DF,
      btnText: 0x14203B,
      chipSel: 0x7CB8DF,
      chipSelText: 0x18213F,
      setBg: 0x293960,
      setIcon: 0xDBE7F4,
      addOuter: 0x293960,
      addInner: 0x212E51,
      addPlus: 0x7CB8DF,
      circleLabel: 0x6A80A8,
      swPanel: 0x293960,
    ),
  ),
];

/// Provides the current tokens to the tree.
class AppTheme extends InheritedWidget {
  const AppTheme({super.key, required this.tokens, required super.child});
  final Tokens tokens;

  static Tokens of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTheme>()?.tokens ??
      themes[5].tokens;

  @override
  bool updateShouldNotify(AppTheme old) => old.tokens != tokens;
}

/// Font families: SF Pro on iOS (system), Inter elsewhere; Nunito for rounded labels.
abstract final class Fonts {
  static String? get text => (!kIsWeb && Platform.isIOS) ? null : 'Inter';
  static const rounded = 'Nunito';
}
