import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/models.dart';
import '../theme/tokens.dart';
import '../widgets/glass.dart';
import '../widgets/pressable.dart';
import '../widgets/ring_icon.dart';
import 'task_card.dart';
import '../../services/fx.dart';

/// The floating card with a real text field (new to-do or edit).
class InputCard extends StatelessWidget {
  const InputCard({
    super.key,
    required this.controller,
    required this.focus,
    required this.ringState,
    required this.ringColor,
    required this.onSubmit,
    this.chip,
    this.hint = 'New to-do',
  });

  final TextEditingController controller;
  final FocusNode focus;
  final int ringState;
  final Color ringColor;
  final VoidCallback onSubmit;
  final String? chip;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final hasChip = chip != null;
    return Material(
      type: MaterialType.transparency,
      child: Container(
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14141428),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        padding: EdgeInsets.only(bottom: hasChip ? 12 : 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: hasChip ? 50 : 52,
              child: Row(
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      left: 15,
                      right: 12,
                      top: hasChip ? 4 : 0,
                    ),
                    child: RingIcon(
                      state: ringState,
                      color: ringColor,
                      checkColor: t.card,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: 16, top: hasChip ? 4 : 0),
                      child: TextField(
                        controller: controller,
                        focusNode: focus,
                        autofocus: true,
                        maxLines: 1,
                        textInputAction: TextInputAction.done,
                        textCapitalization: TextCapitalization.sentences,
                        keyboardAppearance: t.dark
                            ? Brightness.dark
                            : Brightness.light,
                        cursorColor: Tokens.blue,
                        cursorWidth: 2.5,
                        cursorHeight: 25,
                        cursorRadius: const Radius.circular(1),
                        maxLength: 200,
                        style: TextStyle(
                          fontFamily: Fonts.text,
                          fontSize: 21,
                          height: 26 / 21,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -.45,
                          color: t.text,
                        ),
                        decoration: InputDecoration.collapsed(
                          hintText: hint,
                          hintStyle: TextStyle(
                            fontFamily: Fonts.text,
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                            color: Tokens.muted.withValues(alpha: .6),
                          ),
                        ).copyWith(counterText: ''),
                        onSubmitted: (_) => onSubmit(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (hasChip)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
                child: Row(
                  children: [
                    DateChip(label: chip!),
                    const Spacer(),
                    const IconChip(icon: PhosphorIconsRegular.bell),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Edit bar above the keyboard: four state buttons, a category wheel and delete.
class EditBar extends StatefulWidget {
  const EditBar({
    super.key,
    required this.state,
    required this.category,
    required this.onState,
    required this.onCategory,
    required this.onDelete,
    this.showStates = true,
  });

  final int state;
  final String category;
  final ValueChanged<int> onState;
  final ValueChanged<String> onCategory;
  final VoidCallback onDelete;
  final bool showStates;

  @override
  State<EditBar> createState() => _EditBarState();
}

class _EditBarState extends State<EditBar> {
  late final _wheel = FixedExtentScrollController(
    initialItem: _index(widget.category),
  );

  int _index(String c) {
    final i = categoryPicker.indexOf(c);
    return i < 0 ? 0 : i;
  }

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return SizedBox(
      height: 56,
      child: Glass(
        radius: BorderRadius.circular(28),
        tint: t.panel,
        tintOpacity: .8,
        solid: t.panel,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      if (widget.showStates)
                        for (var s = 0; s < 4; s++) ...[
                          if (s > 0) const SizedBox(width: 12),
                          Pressable(
                            onTap: () => widget.onState(s),
                            fx: Sfx.tick,
                            semanticLabel:
                                '${St.names[s]}${widget.state == s ? ', selected' : ''}',
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: widget.state == s
                                    ? t.card
                                    : const Color(0x00FFFFFF),
                                boxShadow: widget.state == s
                                    ? const [
                                        BoxShadow(
                                          color: Color(0x14000000),
                                          blurRadius: 3,
                                          offset: Offset(0, 1),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: RingIcon(
                                  state: s,
                                  color: const Color(0xFF9F9FA3),
                                  checkColor: t.card,
                                ),
                              ),
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 104,
              height: 56,
              child: Semantics(
                label: 'Category, ${categoryPicker[_index(widget.category)]}',
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x00000000),
                      Color(0xFF000000),
                      Color(0xFF000000),
                      Color(0x00000000),
                    ],
                    stops: [0, .3, .7, 1],
                  ).createShader(r),
                  child: ListWheelScrollView.useDelegate(
                    controller: _wheel,
                    itemExtent: 30,
                    diameterRatio: 50,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (i) {
                      Fx.play(Sfx.tick);
                      widget.onCategory(categoryPicker[i]);
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: categoryPicker.length,
                      builder: (context, i) {
                        final on = categoryPicker[i] == widget.category;
                        return GestureDetector(
                          onTap: () {
                            final cur = _wheel.selectedItem;
                            final to = i == cur
                                ? (i + 1) % categoryPicker.length
                                : i;
                            _wheel.animateToItem(
                              to,
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            );
                          },
                          child: Center(
                            child: on
                                ? Container(
                                    height: 24,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: t.chipSel,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      categoryPicker[i],
                                      style: TextStyle(
                                        fontFamily: Fonts.rounded,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11,
                                        color: t.chipSelText,
                                      ),
                                    ),
                                  )
                                : Text(
                                    categoryPicker[i],
                                    style: TextStyle(
                                      fontFamily: Fonts.rounded,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 10,
                                      color: t.text.withValues(alpha: .6),
                                    ),
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Pressable(
              onTap: widget.onDelete,
              fx: Sfx.delete,
              semanticLabel: 'Delete to-do',
              child: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: Tokens.pink,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      PhosphorIconsBold.minus,
                      size: 13,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
