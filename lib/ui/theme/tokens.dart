import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Colour tokens for one theme (the web CSS variables).
@immutable
class Tokens {
  const Tokens({
    required this.bg,
    required this.panel,
    required this.card,
    required this.ring,
    required this.accent,
    required this.undoBg,
    required this.undoIcon,
    required this.addOuter,
    required this.addInner,
    required this.addPlus,
    required this.chipSel,
    required this.text,
    required this.chipBg,
    required this.setBg,
    required this.setIcon,
    required this.circleLabel,
    required this.dateChip,
    required this.dateText,
    required this.iconMuted,
    required this.endLine,
    required this.swPanel,
    required this.swBack,
    required this.btnText,
    required this.chipSelText,
    required this.dark,
  });

  final Color bg,
      panel,
      card,
      ring,
      accent,
      undoBg,
      undoIcon,
      addOuter,
      addInner,
      addPlus,
      chipSel;
  final Color text,
      chipBg,
      setBg,
      setIcon,
      circleLabel,
      dateChip,
      dateText,
      iconMuted,
      endLine;
  final Color swPanel, swBack, btnText, chipSelText;
  final bool dark;

  static const blue = Color(0xFF0A77F6);
  static const pink = Color(0xFFED1755);
  static const muted = Color(0xFFA4A4A8);

  Tokens copyWith({
    Color? bg,
    Color? panel,
    Color? card,
    Color? ring,
    Color? accent,
    Color? undoBg,
    Color? undoIcon,
    Color? addOuter,
    Color? addInner,
    Color? addPlus,
    Color? chipSel,
    Color? text,
    Color? chipBg,
    Color? setBg,
    Color? setIcon,
    Color? circleLabel,
    Color? dateChip,
    Color? dateText,
    Color? iconMuted,
    Color? endLine,
    Color? swPanel,
    Color? swBack,
    Color? btnText,
    Color? chipSelText,
  }) {
    return Tokens(
      bg: bg ?? this.bg,
      panel: panel ?? this.panel,
      card: card ?? this.card,
      ring: ring ?? this.ring,
      accent: accent ?? this.accent,
      undoBg: undoBg ?? this.undoBg,
      undoIcon: undoIcon ?? this.undoIcon,
      addOuter: addOuter ?? this.addOuter,
      addInner: addInner ?? this.addInner,
      addPlus: addPlus ?? this.addPlus,
      chipSel: chipSel ?? this.chipSel,
      text: text ?? this.text,
      chipBg: chipBg ?? this.chipBg,
      setBg: setBg ?? this.setBg,
      setIcon: setIcon ?? this.setIcon,
      circleLabel: circleLabel ?? this.circleLabel,
      dateChip: dateChip ?? this.dateChip,
      dateText: dateText ?? this.dateText,
      iconMuted: iconMuted ?? this.iconMuted,
      endLine: endLine ?? this.endLine,
      swPanel: swPanel ?? this.swPanel,
      swBack: swBack ?? this.swBack,
      btnText: btnText ?? this.btnText,
      chipSelText: chipSelText ?? this.chipSelText,
      dark: dark,
    );
  }

  static Tokens lerp(Tokens a, Tokens b, double t) {
    Color c(Color x, Color y) => Color.lerp(x, y, t)!;
    return Tokens(
      bg: c(a.bg, b.bg),
      panel: c(a.panel, b.panel),
      card: c(a.card, b.card),
      ring: c(a.ring, b.ring),
      accent: c(a.accent, b.accent),
      undoBg: c(a.undoBg, b.undoBg),
      undoIcon: c(a.undoIcon, b.undoIcon),
      addOuter: c(a.addOuter, b.addOuter),
      addInner: c(a.addInner, b.addInner),
      addPlus: c(a.addPlus, b.addPlus),
      chipSel: c(a.chipSel, b.chipSel),
      text: c(a.text, b.text),
      chipBg: c(a.chipBg, b.chipBg),
      setBg: c(a.setBg, b.setBg),
      setIcon: c(a.setIcon, b.setIcon),
      circleLabel: c(a.circleLabel, b.circleLabel),
      dateChip: c(a.dateChip, b.dateChip),
      dateText: c(a.dateText, b.dateText),
      iconMuted: c(a.iconMuted, b.iconMuted),
      endLine: c(a.endLine, b.endLine),
      swPanel: c(a.swPanel, b.swPanel),
      swBack: c(a.swBack, b.swBack),
      btnText: c(a.btnText, b.btnText),
      chipSelText: c(a.chipSelText, b.chipSelText),
      dark: t < .5 ? a.dark : b.dark,
    );
  }
}

/// Light base (web `L`).
const _l = Tokens(
  bg: Color(0xFFFFFFFF),
  panel: Color(0xFFF0F0F0),
  card: Color(0xFFFFFFFF),
  ring: Color(0xFF0A77F6),
  accent: Color(0xFFED1755),
  undoBg: Color(0xFFED1755),
  undoIcon: Color(0xFFFFFFFF),
  addOuter: Color(0xFFE4FC09),
  addInner: Color(0xFFF4FF0D),
  addPlus: Color(0xFFC6DE07),
  chipSel: Color(0xFF2A2A2A),
  text: Color(0xFF2A2A2A),
  chipBg: Color(0xFFFFFFFF),
  setBg: Color(0xFFEDEDED),
  setIcon: Color(0xFFC8C8C8),
  circleLabel: Color(0xFFC1C1C1),
  dateChip: Color(0xFFF0F0F0),
  dateText: Color(0xFF434343),
  iconMuted: Color(0xFFBABABA),
  endLine: Color(0xFFFEFEFE),
  swPanel: Color(0xFFFFFFFF),
  swBack: Color(0xFFF5F5F5),
  btnText: Color(0xFFFFFFFF),
  chipSelText: Color(0xFFFFFFFF),
  dark: false,
);

/// Dark base (web `D`).
const _d = Tokens(
  bg: Color(0xFF000000),
  panel: Color(0xFF111111),
  card: Color(0xFF202020),
  ring: Color(0xFF0A77F6),
  accent: Color(0xFFED1755),
  undoBg: Color(0xFFED1755),
  undoIcon: Color(0xFFFFFFFF),
  addOuter: Color(0xFF2D2D2D),
  addInner: Color(0xFF111111),
  addPlus: Color(0xFF2D2D2D),
  chipSel: Color(0xFFAEAEAE),
  text: Color(0xFFFFFFFF),
  chipBg: Color(0xFF2E2E2E),
  setBg: Color(0xFF262626),
  setIcon: Color(0xFF5E5E5E),
  circleLabel: Color(0xFF9A9A9A),
  dateChip: Color(0xFF111111),
  dateText: Color(0xFFD8D8D8),
  iconMuted: Color(0xFF5E5E5E),
  endLine: Color(0xFF3A3A3A),
  swPanel: Color(0xFF2D2D2D),
  swBack: Color(0xFF3A3A3A),
  btnText: Color(0xFFFFFFFF),
  chipSelText: Color(0xFF111111),
  dark: true,
);

class AppThemeDef {
  const AppThemeDef(this.swatch, this.tokens, {this.free = false});
  final (Color, Color) swatch;
  final Tokens tokens;
  final bool free;
}

Color _h(int v) => Color(0xFF000000 | v);

/// The 12 themes, copied from the web `THEMES` array.
final themes = <AppThemeDef>[
  AppThemeDef(
    (_h(0xD8D8D8), _h(0xEFEFEF)),
    free: true,
    _l.copyWith(
      bg: _h(0xFFFFFF),
      panel: _h(0xF0F0F0),
      card: _h(0xFFFFFF),
      ring: _h(0x0A77F6),
      accent: _h(0xED1755),
      undoBg: _h(0xED1755),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0xE4FC09),
      addInner: _h(0xF4FF0D),
      addPlus: _h(0xC6DE07),
      chipSel: _h(0x2A2A2A),
    ),
  ),
  AppThemeDef(
    (_h(0xBF9E8F), _h(0xE4D7CF)),
    _l.copyWith(
      bg: _h(0xEADCD3),
      panel: _h(0xF6EEE9),
      card: _h(0xFFFFFF),
      ring: _h(0xA97C68),
      accent: _h(0xA97C68),
      undoBg: _h(0xA97C68),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0xD9C2B6),
      addInner: _h(0xEBDDD5),
      addPlus: _h(0xB48D7C),
      chipSel: _h(0xA97C68),
      setBg: _h(0xD9C2B6),
      setIcon: _h(0xFFFFFF),
    ),
  ),
  AppThemeDef(
    (_h(0xF36676), _h(0xFABFC5)),
    _l.copyWith(
      bg: _h(0xF7A4AC),
      panel: _h(0xFCE1E6),
      card: _h(0xFFFFFF),
      ring: _h(0xF36676),
      accent: _h(0xF36676),
      undoBg: _h(0xFFFFFF),
      undoIcon: _h(0xF36676),
      addOuter: _h(0xF7B3BB),
      addInner: _h(0xFBD0D9),
      addPlus: _h(0xF46577),
      chipSel: _h(0xF16776),
      setBg: _h(0xFCCFD9),
      setIcon: _h(0xFFFFFF),
      circleLabel: _h(0xF59AA6),
    ),
  ),
  AppThemeDef(
    (_h(0x93D9FD), _h(0xD1EEFC)),
    _l.copyWith(
      bg: _h(0xCDEBFB),
      panel: _h(0xE7F5FD),
      card: _h(0xFFFFFF),
      ring: _h(0x2FA3E6),
      accent: _h(0x2FA3E6),
      undoBg: _h(0x2FA3E6),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0xA9DDF9),
      addInner: _h(0xCFEBFB),
      addPlus: _h(0x5DB9EE),
      chipSel: _h(0x2FA3E6),
      setBg: _h(0x2FA3E6),
      setIcon: _h(0xFFFFFF),
    ),
  ),
  AppThemeDef(
    (_h(0x759379), _h(0xC4D1C7)),
    _d.copyWith(
      bg: _h(0x0A0A08),
      panel: _h(0x232822),
      card: _h(0x293328),
      ring: _h(0xF26605),
      accent: _h(0xF26605),
      undoBg: _h(0xF26605),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0x506552),
      addInner: _h(0x617663),
      addPlus: _h(0x516353),
      chipSel: _h(0xAEC4AF),
      chipBg: _h(0x293328),
      text: _h(0xDDE5DC),
      setBg: _h(0x293328),
      setIcon: _h(0xAEC4AF),
      dateChip: _h(0x232822),
      dateText: _h(0xB9C6B9),
      swPanel: _h(0x293328),
      swBack: _h(0x3A4639),
      circleLabel: _h(0x506552),
      endLine: _h(0x3A463A),
    ),
  ),
  AppThemeDef(
    (_h(0x000000), _h(0x8D8D8D)),
    _d.copyWith(
      bg: _h(0x000000),
      panel: _h(0x111111),
      card: _h(0x202020),
      ring: _h(0xFAFF09),
      accent: _h(0xFAFF09),
      undoBg: _h(0xFAFF09),
      undoIcon: _h(0x000000),
      addOuter: _h(0x2D2D2D),
      addInner: _h(0x111111),
      addPlus: _h(0x2D2D2D),
      chipSel: _h(0xAEAEAE),
      chipBg: _h(0x202020),
      btnText: _h(0x000000),
      circleLabel: _h(0xEDEDED),
    ),
  ),
  AppThemeDef(
    (_h(0xC6BEB3), _h(0xE5E4E0)),
    _l.copyWith(
      bg: _h(0xE4DFD9),
      panel: _h(0xF1EEE9),
      card: _h(0xFFFFFF),
      ring: _h(0xF05906),
      accent: _h(0xF05906),
      undoBg: _h(0xF05906),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0x78E2FA),
      addInner: _h(0x98EBFB),
      addPlus: _h(0x10C9F9),
      chipSel: _h(0x11C9F8),
      setBg: _h(0xF1EEE9),
      setIcon: _h(0xFFFFFF),
    ),
  ),
  AppThemeDef(
    (_h(0xF2563D), _h(0xF7B7AB)),
    _l.copyWith(
      bg: _h(0xFBE9DF),
      panel: _h(0xFCF2E9),
      card: _h(0xFFFFFF),
      ring: _h(0xF2563D),
      accent: _h(0xF2563D),
      undoBg: _h(0xF2563D),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0xF59C88),
      addInner: _h(0xF8BDAB),
      addPlus: _h(0xF69B89),
      chipSel: _h(0xF1563D),
      setBg: _h(0xF58565),
      setIcon: _h(0xFFFFFF),
      circleLabel: _h(0xF4A895),
    ),
  ),
  AppThemeDef(
    (_h(0xD52162), _h(0xED9EBD)),
    _l.copyWith(
      bg: _h(0xFADAE7),
      panel: _h(0xFCEDF4),
      card: _h(0xFFFFFF),
      ring: _h(0xD52162),
      accent: _h(0xD52162),
      undoBg: _h(0xD52162),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0xF58BB7),
      addInner: _h(0xF6A4CA),
      addPlus: _h(0xF45B98),
      chipSel: _h(0xD42061),
      setBg: _h(0xE15188),
      setIcon: _h(0xFFFFFF),
      circleLabel: _h(0xEC8FB6),
    ),
  ),
  AppThemeDef(
    (_h(0xE2A3FC), _h(0xF2D8FD)),
    _l.copyWith(
      bg: _h(0xF0B7FB),
      panel: _h(0xFAD4FD),
      card: _h(0xFBE8FC),
      ring: _h(0xF16238),
      accent: _h(0xF16238),
      undoBg: _h(0xF16238),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0xC87CE8),
      addInner: _h(0xE3A8FA),
      addPlus: _h(0xC87CE7),
      chipSel: _h(0xF16238),
      setBg: _h(0xF16238),
      setIcon: _h(0xFFFFFF),
      chipBg: _h(0xFBE8FC),
      circleLabel: _h(0xD79AEC),
    ),
  ),
  AppThemeDef(
    (_h(0x27BC7A), _h(0xA0E4C8)),
    _l.copyWith(
      bg: _h(0xCEF6DE),
      panel: _h(0xEDFAF3),
      card: _h(0xFFFFFF),
      ring: _h(0x6192F8),
      accent: _h(0x6192F8),
      undoBg: _h(0x6192F8),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0xB8EDCF),
      addInner: _h(0xE2FAED),
      addPlus: _h(0xB8EECE),
      chipSel: _h(0x6292F6),
      setBg: _h(0x6192F8),
      setIcon: _h(0xFFFFFF),
      circleLabel: _h(0xA6E3C2),
    ),
  ),
  AppThemeDef(
    (_h(0x181C35), _h(0x989AA6)),
    _d.copyWith(
      bg: _h(0x1D2644),
      panel: _h(0x1F2847),
      card: _h(0x263053),
      ring: _h(0x74B3D6),
      accent: _h(0x74B3D6),
      undoBg: _h(0x74B3D6),
      undoIcon: _h(0xFFFFFF),
      addOuter: _h(0x263053),
      addInner: _h(0x1F2847),
      addPlus: _h(0x74B3D5),
      chipSel: _h(0x74B3D6),
      chipBg: _h(0x263053),
      setBg: _h(0x263053),
      setIcon: _h(0xFFFFFF),
      dateChip: _h(0x1F2847),
      dateText: _h(0xC9D3EA),
      swPanel: _h(0x263053),
      swBack: _h(0x2E3A63),
      circleLabel: _h(0x5D6A99),
      endLine: _h(0x2E3A63),
    ),
  ),
];

/// Provides the current tokens to the tree.
class AppTheme extends InheritedWidget {
  const AppTheme({super.key, required this.tokens, required super.child});
  final Tokens tokens;

  static Tokens of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTheme>()?.tokens ??
      themes.first.tokens;

  @override
  bool updateShouldNotify(AppTheme old) => old.tokens != tokens;
}

/// Font families: SF Pro on iOS (system), Inter elsewhere; Nunito for rounded labels.
abstract final class Fonts {
  static String? get text => (!kIsWeb && Platform.isIOS) ? null : 'Inter';
  static const rounded = 'Nunito';
}
