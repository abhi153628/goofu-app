import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../config/app_config.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';
import '../../services/fx.dart';

/// Bottom panel with the 12 theme swatches (web `#swPanel`).
class AppearancePanel extends StatelessWidget {
  const AppearancePanel({
    super.key,
    required this.selected,
    required this.onPick,
    required this.onBack,
    required this.onDone,
  });

  final int selected;
  final ValueChanged<int> onPick;
  final VoidCallback onBack;
  final VoidCallback onDone;

  static const _xs = [57.0, 115.0, 172.0, 230.0, 287.0, 345.0];

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final locked = paywallEnabled && !themes[selected].free;
    return LayoutBuilder(
      builder: (context, c) {
        final k = c.maxWidth / 402;
        return Container(
          decoration: BoxDecoration(
            color: t.swPanel,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
          ),
          child: Stack(
            children: [
              for (var i = 0; i < themes.length; i++)
                Positioned(
                  left: _xs[i % 6] * k - 26,
                  top: (i < 6 ? 55 : 120) - 26,
                  child: _Swatch(
                    index: i,
                    selected: i == selected,
                    onTap: () => onPick(i),
                  ),
                ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 28 + MediaQuery.paddingOf(context).bottom * .4,
                height: 48,
                child: Row(
                  children: [
                    Pressable(
                      onTap: onBack,
                      semanticLabel: 'Back',
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: t.swBack,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          PhosphorIconsBold.arrowLeft,
                          size: 20,
                          color: Color(0xFFBDBDBD),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Pressable(
                        onTap: onDone,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: t.accent,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                locked ? 'Unlock' : 'Done',
                                style: TextStyle(
                                  fontFamily: Fonts.text,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: t.btnText,
                                ),
                              ),
                              if (locked) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  PhosphorIconsFill.lock,
                                  size: 17,
                                  color: t.btnText,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.index,
    required this.selected,
    required this.onTap,
  });
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (inner, outer) = themes[index].swatch;
    final t = AppTheme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Theme ${index + 1}${themes[index].tokens.dark ? ', dark' : ''}',
      child: GestureDetector(
        onTap: () {
          Fx.play(Sfx.theme);
          onTap();
        },
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            // On dark panels the outer ring melts halfway into the panel.
            color: t.dark ? Color.lerp(outer, t.swPanel, .5) : outer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          // Selected: the inner colour fills the whole swatch, with a little pop.
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            width: selected ? 52 : 40,
            height: selected ? 52 : 40,
            decoration: BoxDecoration(color: inner, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
