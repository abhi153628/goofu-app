import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../core/dates.dart';
import '../../core/motion.dart';
import '../../data/models.dart';
import '../../services/notifications.dart';
import '../../state/app_controller.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';
import '../widgets/glass.dart';
import 'sheet_kit.dart';
import '../../services/fx.dart';

enum SettingsPage { main, todo, nudges, lang, about, erase }

const _parent = {
  SettingsPage.todo: SettingsPage.main,
  SettingsPage.nudges: SettingsPage.main,
  SettingsPage.lang: SettingsPage.main,
  SettingsPage.about: SettingsPage.main,
  SettingsPage.erase: SettingsPage.about,
};

/// Speech languages offered under "Other Languages (Beta)".
const speechLanguages = <String, String>{
  'Português': 'pt_BR',
  '한국어 (Korean)': 'ko_KR',
  '日本語 (Japanese)': 'ja_JP',
  'Italiano': 'it_IT',
  'हिंदी (Hindi)': 'hi_IN',
  'Deutsch': 'de_DE',
  'Français': 'fr_FR',
  '中文 (Chinese)': 'zh_CN',
  'Español': 'es_ES',
  'English': 'en_US',
};

/// Things the settings sheet asks the home screen to do.
class SettingsActions {
  const SettingsActions({
    required this.close,
    required this.openAccomplishments,
    required this.openAppearance,
    required this.openOffer,
    required this.showMenu,
    required this.pickTime,
    required this.toast,
    required this.eraseAll,
    required this.replayIntro,
  });

  final VoidCallback replayIntro;

  final VoidCallback close;
  final VoidCallback openAccomplishments;
  final VoidCallback openAppearance;
  final VoidCallback openOffer;
  final void Function(
    List<String> items,
    Rect anchor,
    ValueChanged<String> onPick, {
    bool tall,
  })
  showMenu;
  final void Function(String title, int minutes, ValueChanged<int> onDone)
  pickTime;
  final void Function(String text) toast;
  final Future<void> Function() eraseAll;
}

class SettingsContent extends ConsumerStatefulWidget {
  const SettingsContent({super.key, required this.actions, this.dealText});
  final SettingsActions actions;
  final String? dealText;

  @override
  ConsumerState<SettingsContent> createState() => _SettingsContentState();
}

class _SettingsContentState extends ConsumerState<SettingsContent>
    with SingleTickerProviderStateMixin {
  SettingsPage _page = SettingsPage.main;
  SettingsPage? _old;
  int _dir = 1;
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _go(SettingsPage p, {bool back = false}) {
    setState(() {
      _old = _page;
      _page = p;
      _dir = back ? -1 : 1;
    });
    if (reduceMotionOf(context)) {
      _t.value = 1;
      setState(() => _old = null);
      return;
    }
    _t.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted) setState(() => _old = null);
    });
  }

  void _back() => _go(_parent[_page] ?? SettingsPage.main, back: true);

  double _height(SettingsPage p, Settings s) => switch (p) {
    SettingsPage.main => paywallEnabled ? 572 : 431,
    SettingsPage.todo => 275,
    // Each "Time" row only exists while its nudge is on.
    SettingsPage.nudges =>
      271 + 42.0 * ((s.morning ? 1 : 0) + (s.night ? 1 : 0)),
    SettingsPage.lang => 295,
    SettingsPage.about => paywallEnabled ? 439 : 355,
    SettingsPage.erase => 353,
  };

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appProvider.select((d) => d.settings));
    final solid = solidGlassOf(context);
    final sheet = AnimatedContainer(
      key: const ValueKey('settings-sheet'),
      duration: reduceMotionOf(context) ? reducedFade : Reveal.duration,
      curve: Reveal.curve,
      height: _height(_page, s),
      decoration: BoxDecoration(
        // Glass: white 84 % over a 30 pt blur (solid when contrast is raised).
        color: solid ? const Color(0xFFFFFFFF) : const Color(0xD6FFFFFF),
        borderRadius: BorderRadius.circular(38),
        border: Border.all(
          color: solid ? const Color(0x33000000) : const Color(0x99FFFFFF),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, _) {
          final v = Curves.easeInOut.transform(_t.value);
          return Stack(
            children: [
              if (_old != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 1 - v,
                      child: Transform.translate(
                        offset: Offset(-120 * _dir * v, 0),
                        child: _pageView(_old!),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: Opacity(
                  opacity: _old == null ? 1 : v,
                  child: Transform.translate(
                    offset: Offset(_old == null ? 0 : 120 * _dir * (1 - v), 0),
                    child: _pageView(_page),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    if (solid) return sheet;
    return ClipRRect(
      borderRadius: BorderRadius.circular(38),
      child: BackdropFilter.grouped(filter: glassFilter(30), child: sheet),
    );
  }

  Widget _frame({
    required String title,
    required List<Widget> rows,
    Widget? foot,
    List<Widget> extra = const [],
  }) {
    return Stack(
      children: [
        Positioned(
          left: 32,
          top: 39,
          right: 80,
          child: Semantics(
            header: true,
            child: Text(title, style: sheetTitle()),
          ),
        ),
        Positioned(
          right: 26,
          top: 28,
          child: CloseX(onTap: widget.actions.close),
        ),
        Positioned(left: 0, right: 0, top: 103, child: Column(children: rows)),
        ...extra,
        if (foot != null)
          Positioned(left: 18, right: 16, bottom: 16, child: foot),
      ],
    );
  }

  Widget _foot() => SheetFoot(
    onBack: _back,
    button: BigButton(label: 'Done', onTap: widget.actions.close),
  );

  Widget _pageView(SettingsPage p) {
    final s = ref.watch(appProvider.select((d) => d.settings));
    final ctl = ref.read(appProvider.notifier);
    final a = widget.actions;
    switch (p) {
      case SettingsPage.main:
        return _frame(
          title: 'Settings',
          rows: [
            SheetRow(
              icon: PhosphorIconsFill.rows,
              label: 'To-Do Settings',
              chevron: true,
              onTap: () => _go(SettingsPage.todo),
            ),
            SheetRow(
              icon: PhosphorIconsFill.sealCheck,
              label: 'Accomplishments',
              chevron: true,
              onTap: a.openAccomplishments,
            ),
            SheetRow(
              icon: PhosphorIconsFill.palette,
              label: 'Appearance',
              chevron: true,
              onTap: a.openAppearance,
            ),
            SheetRow(
              icon: PhosphorIconsFill.bellRinging,
              label: 'Nudges',
              chevron: true,
              onTap: () => _go(SettingsPage.nudges),
            ),
            SheetRow(
              icon: PhosphorIconsFill.lifebuoy,
              label: 'About & Support',
              chevron: true,
              onTap: () => _go(SettingsPage.about),
            ),
            SheetRow(
              icon: PhosphorIconsFill.globeHemisphereWest,
              label: 'To-Do Language',
              chevron: true,
              onTap: () => _go(SettingsPage.lang),
            ),
            SheetRow(
              icon: PhosphorIconsFill.playCircle,
              label: 'Replay Intro',
              chevron: true,
              onTap: a.replayIntro,
            ),
          ],
          extra: [
            if (paywallEnabled) ...[
              Positioned(left: 20, right: 20, top: 421, child: _Allowance()),
              Positioned(
                left: 20,
                right: 20,
                top: 504,
                child: _DealButton(
                  text: widget.dealText ?? '$appName Deal',
                  onTap: a.openOffer,
                ),
              ),
            ],
          ],
        );
      case SettingsPage.todo:
        return _frame(
          title: 'To-Do Settings',
          rows: [
            SheetRow(
              icon: PhosphorIconsFill.arrowsDownUp,
              label: 'Add New To-Dos',
              trailing: RowValue(
                text: s.addNew == AddPosition.top ? 'On Top' : 'At Bottom',
                onTap: (r) => a.showMenu(['On Top', 'At Bottom'], r, (v) {
                  ctl.updateSettings(
                    (x) => x.copyWith(
                      addNew: v == 'On Top'
                          ? AddPosition.top
                          : AddPosition.bottom,
                    ),
                  );
                }),
              ),
            ),
            SheetRow(
              icon: PhosphorIconsFill.vibrate,
              label: 'Haptics',
              trailing: SwitchPill(
                value: s.haptics,
                label: 'Haptics',
                onChanged: (v) =>
                    ctl.updateSettings((x) => x.copyWith(haptics: v)),
              ),
            ),
          ],
          foot: _foot(),
        );
      case SettingsPage.nudges:
        // The switch moves at once; the system asks for permission after.
        // If it is denied, the switch slides back off and we say why.
        Future<void> toggle(bool morning, bool v) async {
          ctl.updateSettings(
            (x) => morning ? x.copyWith(morning: v) : x.copyWith(night: v),
          );
          if (!v) return;
          final ok = await Nudges.requestPermission();
          if (!ok) {
            ctl.updateSettings(
              (x) => morning
                  ? x.copyWith(morning: false)
                  : x.copyWith(night: false),
            );
            a.toast('Turn on notifications for $appName in Settings');
          }
        }

        return _frame(
          title: 'Nudges',
          rows: [
            SheetRow(
              icon: PhosphorIconsFill.sun,
              label: 'Morning Nudge',
              trailing: SwitchPill(
                value: s.morning,
                label: 'Morning Nudge',
                onChanged: (v) => toggle(true, v),
              ),
            ),
            Reveal(
              visible: s.morning,
              child: SheetRow(
                icon: null,
                label: 'Time',
                trailing: RowValue(
                  text: timeLabel(s.morningMinutes),
                  onTap: (_) => a.pickTime(
                    'Morning Nudge Time',
                    s.morningMinutes,
                    (m) => ctl.updateSettings(
                      (x) => x.copyWith(morningMinutes: m),
                    ),
                  ),
                ),
              ),
            ),
            SheetRow(
              icon: PhosphorIconsFill.moonStars,
              label: 'Night Nudge',
              trailing: SwitchPill(
                value: s.night,
                label: 'Night Nudge',
                onChanged: (v) => toggle(false, v),
              ),
            ),
            Reveal(
              visible: s.night,
              child: SheetRow(
                icon: null,
                label: 'Time',
                trailing: RowValue(
                  text: timeLabel(s.nightMinutes),
                  onTap: (_) => a.pickTime(
                    'Night Nudge Time',
                    s.nightMinutes,
                    (m) =>
                        ctl.updateSettings((x) => x.copyWith(nightMinutes: m)),
                  ),
                ),
              ),
            ),
          ],
          foot: _foot(),
        );
      case SettingsPage.lang:
        final english = s.speechLocale == 'en_US';
        return _frame(
          title: 'To-Do Language',
          rows: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _Choice(
                label: 'English',
                on: english,
                onTap: () => ctl.updateSettings(
                  (x) => x.copyWith(speechLocale: 'en_US'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Builder(
                builder: (context) {
                  final other = speechLanguages.entries
                      .where((e) => e.value == s.speechLocale)
                      .firstOrNull
                      ?.key;
                  return _Choice(
                    label: english || other == null
                        ? 'Other Languages (Beta)'
                        : other,
                    on: !english,
                    onTap: () {
                      final box = context.findRenderObject() as RenderBox;
                      a.showMenu(
                        speechLanguages.keys.toList(),
                        box.localToGlobal(Offset.zero) & box.size,
                        (v) {
                          ctl.updateSettings(
                            (x) => x.copyWith(speechLocale: speechLanguages[v]),
                          );
                        },
                        tall: true,
                      );
                    },
                  );
                },
              ),
            ),
          ],
          foot: _foot(),
        );
      case SettingsPage.about:
        return _frame(
          title: 'About & Support',
          rows: [
            SheetRow(
              icon: PhosphorIconsFill.handPalm,
              label: 'Privacy Policy',
              chevron: true,
              onTap: () => _open(privacyPolicyUrl),
            ),
            SheetRow(
              icon: PhosphorIconsFill.fileText,
              label: 'Terms of Use',
              chevron: true,
              onTap: () => _open(termsUrl),
            ),
            SheetRow(
              icon: PhosphorIconsFill.question,
              label: 'Support',
              chevron: true,
              onTap: () => _open(supportUrl),
            ),
            if (paywallEnabled) ...[
              SheetRow(
                icon: PhosphorIconsFill.arrowClockwise,
                label: 'Restore Purchases',
                chevron: true,
                onTap: () => a.toast('Nothing to restore'),
              ),
              SheetRow(
                icon: PhosphorIconsFill.tag,
                label: 'Redeem Code',
                chevron: true,
                onTap: () => a.toast('Codes are not available yet'),
              ),
            ],
            SheetRow(
              icon: PhosphorIconsFill.trash,
              label: 'Erase All Data',
              chevron: true,
              onTap: () => _go(SettingsPage.erase),
            ),
          ],
          foot: _foot(),
        );
      case SettingsPage.erase:
        final body = TextStyle(
          fontFamily: Fonts.text,
          fontSize: 14.5,
          height: 19.5 / 14.5,
          color: const Color(0xFF6E6E6E),
        );
        return Stack(
          children: [
            Positioned(
              left: 32,
              top: 39,
              child: Text('About & Support', style: sheetTitle()),
            ),
            Positioned(right: 26, top: 28, child: CloseX(onTap: a.close)),
            Positioned(
              left: 26,
              top: 110,
              child: Text(
                'Erase All Data',
                style: TextStyle(
                  fontFamily: Fonts.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: sheetText,
                ),
              ),
            ),
            Positioned(
              left: 26,
              right: 30,
              top: 149,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This permanently deletes all your to-dos, accomplishments and settings from this device. It cannot be undone.',
                    style: body,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    '$appName keeps everything on your device only. Nothing is stored on a server.',
                    style: body,
                  ),
                ],
              ),
            ),
            Positioned(
              left: 18,
              right: 16,
              bottom: 16,
              child: SheetFoot(
                onBack: _back,
                button: BigButton(
                  label: 'Erase Everything',
                  color: const Color(0xFFED1D2B),
                  icon: PhosphorIconsFill.trash,
                  onTap: () async {
                    Fx.play(Sfx.delete);
                    await a.eraseAll();
                  },
                ),
              ),
            ),
          ],
        );
    }
  }

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
    } catch (_) {
      widget.actions.toast('Could not open the page');
    }
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: '$label${on ? ', selected' : ''}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? Tokens.pink : const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: Fonts.text,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: on ? const Color(0xFFFFFFFF) : sheetText,
          ),
        ),
      ),
    );
  }
}

class _Allowance extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F0F0),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Free allowance',
                style: TextStyle(
                  fontFamily: Fonts.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: sheetText,
                ),
              ),
              const Spacer(),
              Text(
                'Voice minutes',
                style: TextStyle(
                  fontFamily: Fonts.text,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF8A8A8A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: const SizedBox(
              height: 8,
              child: Row(
                children: [
                  Expanded(flex: 98, child: ColoredBox(color: Tokens.pink)),
                  Expanded(
                    flex: 2,
                    child: ColoredBox(color: Color(0xFFD6D6D6)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DealButton extends StatelessWidget {
  const _DealButton({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BigButton(label: text, onTap: onTap);
  }
}
