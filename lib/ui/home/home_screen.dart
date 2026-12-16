import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../../core/dates.dart';
import '../../core/haptics.dart';
import '../../core/motion.dart';
import '../../core/task_parser.dart';
import '../../data/models.dart';
import '../../services/notifications.dart';
import '../../services/purchase_service.dart';
import '../../services/sound.dart';
import '../../services/speech.dart';
import '../../state/app_controller.dart';
import '../sheets/accomplishments.dart';
import '../sheets/appearance.dart';
import '../sheets/paywall.dart';
import '../sheets/popups.dart';
import '../sheets/settings_sheet.dart';
import '../sheets/sheet_kit.dart';
import '../theme/tokens.dart';
import '../welcome/welcome_screen.dart';
import 'dock.dart';
import 'geometry.dart';
import 'header.dart';
import 'hug.dart';
import 'input_overlay.dart';
import 'overlays.dart';
import 'task_card.dart';
import 'task_panel.dart';

enum _Input { none, add, edit }

/// Lets tests swap the voice engine.
final voiceProvider = Provider<Voice>((ref) => Voice());
final purchaseProvider = Provider<PurchaseService>(
  (ref) => const FreePurchaseService(),
);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _hug = HugController();
  final _scroll = ScrollController();
  final _inputLink = LayerLink();
  final _editLink = LayerLink();
  final _toast = ToastController();
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _panelH = ValueNotifier<double>(636);
  final _sheetP = ValueNotifier<double>(0);
  final _accP = ValueNotifier<double>(0);
  final _payP = ValueNotifier<double>(0);
  late final Voice _voice = ref.read(voiceProvider);

  late final _voiceC = AnimationController.unbounded(vsync: this)
    ..addListener(_syncPanel);
  late final _appearC = AnimationController.unbounded(vsync: this)
    ..addListener(_syncPanel);
  late final AnimationController _welcomeOut;
  late final _appIn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1,
  );

  _Input _input = _Input.none;
  String? _editId;
  CardKind _editKind = CardKind.todo;
  int _editSt = 0;
  String _editCat = 'Unsorted';
  String? _stateTip;
  int _stateTipN = 0;

  bool _recording = false;
  bool _thinking = false;
  bool _tip = false;
  bool _nudge = false;
  bool _settings = false;
  bool _acc = false;
  bool _appear = false;
  int _themeAtOpen = 0;
  PaywallMode? _paywall;
  MenuSpec? _menu;
  TimeSpec? _time;
  int _settingsKey = 0;

  bool _undo = false;
  Timer? _undoTimer;
  Timer? _tipTimer;

  int? _countdown;
  Timer? _countdownTimer;

  double _panelBase = 636;
  double _panelLimit = double.infinity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _welcomeOut = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 230),
    );
    _voice.onAutoStop = () {
      if (_recording) _stopRecording();
    };
    final flags = ref.read(appProvider).flags;
    if (flags.seenWelcome && !flags.seenTip) _queueTip();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _undoTimer?.cancel();
    _tipTimer?.cancel();
    _countdownTimer?.cancel();
    _voice.cancel();
    _voiceC.dispose();
    _appearC.dispose();
    _welcomeOut.dispose();
    _appIn.dispose();
    _scroll.dispose();
    _text.dispose();
    _focus.dispose();
    _panelH.dispose();
    _sheetP.dispose();
    _accP.dispose();
    _payP.dispose();
    _toast.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      ref.read(appProvider.notifier).rollover();
    } else if (s == AppLifecycleState.paused && _recording) {
      _voice.cancel();
      setState(() => _recording = false);
      _animVoice(0);
    }
  }

  AppController get _ctl => ref.read(appProvider.notifier);
  bool get _reduce => reduceMotionOf(context);

  // ---------------------------------------------------------------- panel size

  void _syncPanel() {
    final h = math.min(
      _panelBase -
          Geo.voiceShrink * _voiceC.value.clamp(0.0, 1.0) -
          Geo.appearanceShrink * _appearC.value.clamp(0.0, 1.0),
      _panelLimit,
    );
    _panelH.value = math.max(160, h);
  }

  void _animVoice(double to) {
    if (_reduce) {
      _voiceC.animateTo(to, duration: reducedFade);
    } else {
      _voiceC.animateTo(
        to,
        duration: Duration(milliseconds: to > 0 ? 120 : 200),
        curve: Curves.easeOut,
      );
    }
  }

  // ---------------------------------------------------------------- undo

  void _showUndo() {
    _undoTimer?.cancel();
    setState(() => _undo = true);
    _undoTimer = Timer(const Duration(seconds: 6), _hideUndo);
  }

  void _hideUndo() {
    _undoTimer?.cancel();
    if (!mounted) return;
    if (_undo) setState(() => _undo = false);
    _ctl.clearUndo();
  }

  void _onUndo() {
    _ctl.undo();
    _hideUndo();
  }

  // ---------------------------------------------------------------- feedback

  void _success() {
    Haptics.play(Hap.success);
    if (ref.read(appProvider).settings.pop) Sound.pop();
  }

  void _say(String text, {String? underline, VoidCallback? onTap}) =>
      _toast.show(text, underline: underline, onTap: onTap);

  // ---------------------------------------------------------------- add / edit

  bool get _busy => _input != _Input.none || _recording || _thinking;

  Future<void> _openAdd() async {
    if (_busy) return;
    if (ref.read(appProvider).page != ListPage.todo) {
      _ctl.setPage(ListPage.todo);
      await Future<void>.delayed(const Duration(milliseconds: 260));
      if (!mounted) return;
    }
    _ctl.setFilter('All');
    _text.clear();
    setState(() => _input = _Input.add);
    final top = ref.read(appProvider).settings.addNew == AddPosition.top;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final target = top ? 0.0 : _scroll.position.maxScrollExtent;
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 430),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _closeAdd({required bool save}) {
    if (_input != _Input.add) return;
    final text = _text.text;
    _focus.unfocus();
    setState(() => _input = _Input.none);
    if (!save || text.trim().isEmpty) return;
    final r = _ctl.addTyped(text);
    if (r == null) return;
    _success();
    if (r.toUpcoming) {
      _say(
        'Task added to Upcoming for ${dueLabel(r.task.due!, DateTime.now())}',
      );
    } else {
      _say(
        'Task added and categorized as ${r.task.cat}',
        underline: r.task.cat,
      );
      if (ref.read(appProvider).settings.addNew == AddPosition.top &&
          _scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  void _openEdit(Task t, CardKind kind, BuildContext cardContext) {
    if (_busy) return;
    if (ref.read(appProvider).leaving.containsKey(t.id) ||
        ref.read(appProvider).deleting.contains(t.id)) {
      return;
    }
    _text.text = t.title;
    setState(() {
      _input = _Input.edit;
      _editId = t.id;
      _editKind = kind;
      _editSt = t.st;
      _editCat = t.cat;
    });
    Scrollable.ensureVisible(
      cardContext,
      alignment: .02,
      duration: const Duration(milliseconds: 430),
      curve: Curves.easeOutCubic,
    );
  }

  void _closeEdit({required bool save}) {
    final id = _editId;
    if (_input != _Input.edit || id == null) return;
    _focus.unfocus();
    final task = ref.read(appProvider).find(id);
    setState(() {
      _input = _Input.none;
      _editId = null;
      _stateTip = null;
    });
    if (task == null) return;
    if (save) _ctl.editTask(id, title: _text.text, cat: _editCat);
    if (_editKind == CardKind.todo && _editSt != task.st) {
      if (_editSt == St.done) {
        _success();
        _ctl.complete(id);
        _maybeNudge();
      } else {
        _ctl.setTaskState(id, _editSt);
      }
    } else if (_editKind == CardKind.done && _editSt != St.done) {
      _ctl.uncomplete(id);
    }
  }

  void _deleteEditing() {
    final id = _editId;
    if (id == null) return;
    _closeEdit(save: false);
    _ctl.delete(id);
  }

  void _onEditState(int s) {
    Haptics.play(s == St.done ? Hap.success : Hap.select);
    setState(() {
      _editSt = s;
      _stateTip = St.names[s];
      _stateTipN++;
    });
  }

  // ---------------------------------------------------------------- list actions

  void _onRing(Task t, CardKind kind) {
    if (_input != _Input.none) return;
    if (kind == CardKind.done) {
      Haptics.play(Hap.select);
      _ctl.uncomplete(t.id);
      return;
    }
    if (t.isDone) {
      Haptics.play(Hap.select);
      _ctl.reopen(t.id);
      return;
    }
    _success();
    _ctl.complete(t.id);
    _maybeNudge();
  }

  void _onSwipe(Task t, bool forward) {
    final next = forward ? math.min(St.done, t.st + 1) : St.todo;
    if (next == St.done) {
      _success();
      _maybeNudge();
    } else {
      Haptics.play(Hap.select);
    }
    _ctl.swipe(t.id, forward: forward);
  }

  void _maybeNudge() {
    if (ref.read(appProvider).flags.seenNudge) return;
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (!mounted ||
          _nudge ||
          _busy ||
          _settings ||
          ref.read(appProvider).flags.seenNudge) {
        return;
      }
      _ctl.updateFlags((f) => f.copyWith(seenNudge: true));
      setState(() => _nudge = true);
    });
  }

  Future<void> _nudgeContinue() async {
    Haptics.play(Hap.success);
    setState(() => _nudge = false);
    final ok = await Nudges.requestPermission();
    _ctl.updateSettings(
      (s) => s.copyWith(
        morning: ok ? true : s.morning,
        night: ok ? true : s.night,
      ),
    );
  }

  // ---------------------------------------------------------------- tip card

  void _queueTip() {
    _tipTimer?.cancel();
    _tipTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      final d = ref.read(appProvider);
      if (d.flags.seenTip || !d.flags.seenWelcome) return;
      if (d.page != ListPage.todo || _busy || _settings || _acc || _appear) {
        return _queueTip();
      }
      _ctl.updateFlags((f) => f.copyWith(seenTip: true));
      setState(() => _tip = true);
    });
  }

  void _closeTip() => setState(() => _tip = false);

  // ---------------------------------------------------------------- voice

  Future<void> _toggleRecord() async {
    if (_input != _Input.none || _thinking) return;
    if (_recording) return _stopRecording();
    Haptics.play(Hap.toggle);
    if (_tip) _closeTip();
    if (ref.read(appProvider).page != ListPage.todo) {
      _ctl.setPage(ListPage.todo);
    }
    _hideUndo();
    setState(() => _recording = true);
    _animVoice(1);
    final r = await _voice.start(ref.read(appProvider).settings.speechLocale);
    if (!mounted) return;
    if (r != VoiceStart.listening) {
      setState(() => _recording = false);
      _animVoice(0);
      Haptics.play(Hap.warn);
      if (r == VoiceStart.denied) {
        _say(
          'Allow microphone & speech in Settings',
          underline: 'Settings',
          onTap: _openSystemSettings,
        );
      } else {
        _say('Voice input is not available right now');
      }
    }
  }

  Future<void> _openSystemSettings() async {
    if (!kIsWeb && Platform.isIOS) {
      try {
        await launchUrl(Uri.parse('app-settings:'));
      } catch (_) {}
    }
  }

  Future<void> _stopRecording() async {
    if (!_recording) return;
    Haptics.play(Hap.toggle);
    setState(() {
      _recording = false;
      _thinking = true;
    });
    _animVoice(0);
    final started = DateTime.now();
    final text = await _voice.stop();
    _voice.reset();
    final wait = 700 - DateTime.now().difference(started).inMilliseconds;
    if (wait > 0) await Future<void>.delayed(Duration(milliseconds: wait));
    if (!mounted) return;
    setState(() => _thinking = false);
    if (text.trim().isEmpty) {
      Haptics.play(Hap.warn);
      _say('No Speech Detected');
      return;
    }
    final items = parseVoice(text, DateTime.now());
    if (items.isEmpty) {
      Haptics.play(Hap.warn);
      _say('No To-Dos or Instructions Detected');
      return;
    }
    _ctl.addVoice(
      items,
      onSettled: () {
        if (!mounted) return;
        _say('${items.length} task${items.length > 1 ? 's' : ''} created');
        _success();
      },
      onMovedToUpcoming: () {
        if (mounted) _success();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ---------------------------------------------------------------- sheets

  void _openSettings() {
    if (_busy) return;
    _hideUndo();
    setState(() {
      _settings = true;
      _settingsKey++;
    });
  }

  void _closeSettings() => setState(() => _settings = false);

  void _openAcc() {
    if (_input != _Input.none) return;
    setState(() => _acc = true);
  }

  void _openAppearance() {
    setState(() {
      _settings = false;
      _appear = true;
      _themeAtOpen = ref.read(appProvider).settings.theme;
    });
    _appearC.animateTo(
      1,
      duration: Duration(milliseconds: _reduce ? 150 : 320),
      curve: Curves.easeInOut,
    );
  }

  void _closeAppearance({bool revert = false}) {
    if (revert) _ctl.updateSettings((s) => s.copyWith(theme: _themeAtOpen));
    setState(() => _appear = false);
    _appearC.animateTo(
      0,
      duration: Duration(milliseconds: _reduce ? 150 : 300),
      curve: Curves.easeInOut,
    );
  }

  void _openPay(PaywallMode m) {
    if (!paywallEnabled) return;
    setState(() => _paywall = m);
  }

  void _closePay() {
    final m = _paywall;
    setState(() => _paywall = null);
    if (m == PaywallMode.unlock) _closeAppearance(revert: true);
    if (m == PaywallMode.offer && _countdown == null) _startCountdown();
  }

  void _startCountdown() {
    _countdown = 299;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() {
        _countdown = _countdown! - 1;
        if (_countdown! < 0) {
          _countdown = null;
          t.cancel();
        }
      });
    });
  }

  String? get _countdownText => _countdown == null
      ? null
      : '${_countdown! ~/ 60}:${(_countdown! % 60).toString().padLeft(2, '0')}';

  Future<void> _eraseAll() async {
    setState(() => _settings = false);
    await Nudges.cancelAll();
    await _ctl.eraseAll();
    _say('Everything was erased');
  }

  // ---------------------------------------------------------------- back button

  bool get _anythingOpen =>
      _input != _Input.none ||
      _recording ||
      _tip ||
      _settings ||
      _acc ||
      _appear ||
      _paywall != null ||
      _menu != null ||
      _time != null;

  void _closeTop() {
    if (_menu != null) return setState(() => _menu = null);
    if (_time != null) return setState(() => _time = null);
    if (_paywall != null) return _closePay();
    if (_acc) return setState(() => _acc = false);
    if (_settings) return _closeSettings();
    if (_appear) return _closeAppearance(revert: true);
    if (_input == _Input.add) return _closeAdd(save: false);
    if (_input == _Input.edit) return _closeEdit(save: true);
    if (_recording) {
      _voice.cancel();
      setState(() => _recording = false);
      _animVoice(0);
      return;
    }
    if (_tip) return _closeTip();
  }

  // ---------------------------------------------------------------- welcome

  Future<void> _start() async {
    Haptics.play(Hap.success);
    _appIn.value = 0;
    await _welcomeOut.forward();
    _ctl.updateFlags((f) => f.copyWith(seenWelcome: true));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    await _appIn.forward();
    _queueTip();
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final geo = Geo.of(context);
    final mq = MediaQuery.of(context);
    final kb = mq.viewInsets.bottom;
    final d = ref.watch(appProvider);

    ref.listen(appProvider.select((x) => x.undoToken), (a, b) {
      if (b != a && ref.read(appProvider).canUndo) _showUndo();
    });

    // Panel height: rest, minus voice bar / theme panel, capped above the keyboard.
    _panelBase = geo.panelHeight;
    _panelLimit = switch (_input) {
      _Input.add when kb > 0 => geo.height - kb - 5 - geo.panelTop,
      _Input.edit when kb > 0 => geo.height - kb - 9 - 56 - 4 - geo.panelTop,
      _ => double.infinity,
    };
    _syncPanel();
    _hug.panelHeight = _panelH.value;

    final dimTarget = _nudge
        ? .32
        : (_input != _Input.none || _tip)
        ? .18
        : 0.0;
    final editTask = _editId == null ? null : d.find(_editId!);

    final app = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [t.bg, Color.lerp(t.bg, t.panel, .12)!],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: geo.headerTop,
          child: Header(
            width: geo.width,
            showUndo: _undo && d.canUndo,
            onUndo: _onUndo,
            onSettings: _openSettings,
            timerText: _countdownText,
          ),
        ),
        Positioned(
          left: geo.panelLeft,
          top: geo.panelTop,
          child: HugScope(
            controller: _hug,
            child: TaskPanel(
              width: geo.panelWidth,
              height: _panelH,
              hug: _hug,
              scroll: _scroll,
              inputLink: _inputLink,
              editLink: _editLink,
              editingId: _editId,
              slot: _input == _Input.add ? d.settings.addNew : null,
              extraBottom: _input != _Input.none ? 440 : 0,
              callbacks: PanelCallbacks(
                onRing: _onRing,
                onEdit: _openEdit,
                onSwipe: _onSwipe,
                onAccomplishments: _openAcc,
              ),
            ),
          ),
        ),
        Positioned(
          left: geo.dockLeft,
          top: geo.dockTop,
          child: Dock(
            onLeft: () {
              if (_busy) return;
              _ctl.setPage(
                d.page == ListPage.completed
                    ? ListPage.todo
                    : ListPage.completed,
              );
            },
            onRight: () {
              if (_busy) return;
              _ctl.setPage(
                d.page == ListPage.upcoming ? ListPage.todo : ListPage.upcoming,
              );
            },
            onAdd: _openAdd,
            onRecord: _toggleRecord,
            recording: _recording,
            thinking: _thinking,
            hint: _tip,
          ),
        ),
        // dim
        Positioned.fill(
          child: IgnorePointer(
            ignoring: dimTarget == 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_input == _Input.add) return _closeAdd(save: true);
                if (_input == _Input.edit) return _closeEdit(save: true);
                if (_tip) return _closeTip();
              },
              child: AnimatedOpacity(
                opacity: dimTarget,
                duration: Duration(milliseconds: dimTarget > 0 ? 430 : 250),
                curve: Curves.easeOutCubic,
                child: const ColoredBox(color: Color(0xFF000000)),
              ),
            ),
          ),
        ),
        // voice bar
        Positioned(
          left: 14,
          right: 14,
          top: geo.voiceTop,
          height: 90,
          child: AnimatedBuilder(
            animation: _voiceC,
            builder: (_, child) {
              final v = _voiceC.value.clamp(0.0, 1.0);
              if (v < .01) return const SizedBox.shrink();
              return Opacity(
                opacity: v,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(
                    .3 + .7 * v,
                    .38 + .62 * v,
                    1,
                  ),
                  child: child,
                ),
              );
            },
            child: VoiceBar(level: _voice.level, color: t.accent),
          ),
        ),
        // tip card
        if (_tip)
          Positioned(
            left: 22,
            right: 22,
            top: geo.panelBottom - 166,
            child: _SlideUp(child: TipCard(onClose: _closeTip)),
          ),
        // new to-do input
        if (_input == _Input.add)
          Positioned(
            left: 0,
            top: 0,
            child: CompositedTransformFollower(
              link: _inputLink,
              showWhenUnlinked: false,
              child: SizedBox(
                width: geo.panelWidth - 20,
                child: InputCard(
                  controller: _text,
                  focus: _focus,
                  ringState: 0,
                  ringColor: greyRing,
                  onSubmit: () => _closeAdd(save: true),
                ),
              ),
            ),
          ),
        // edit card + bar
        if (_input == _Input.edit && editTask != null) ...[
          Positioned(
            left: 0,
            top: 0,
            child: CompositedTransformFollower(
              link: _editLink,
              showWhenUnlinked: false,
              child: SizedBox(
                width: _editLink.leaderSize?.width ?? geo.panelWidth - 20,
                child: InputCard(
                  controller: _text,
                  focus: _focus,
                  ringState: _editSt,
                  ringColor: (_editKind != CardKind.todo || !editTask.sorted)
                      ? const Color(0xFFA2A2A4)
                      : t.ring,
                  hint: 'To-do',
                  chip: editTask.due == null
                      ? null
                      : dueLabel(editTask.due!, DateTime.now()),
                  onSubmit: () => _closeEdit(save: true),
                ),
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: kb + 9,
            child: _SlideUp(
              from: 269,
              child: EditBar(
                state: _editSt,
                category: _editCat,
                showStates: _editKind != CardKind.upcoming,
                onState: _onEditState,
                onCategory: (c) => setState(() => _editCat = c),
                onDelete: _deleteEditing,
              ),
            ),
          ),
          if (_stateTip != null)
            Positioned(
              left: 22,
              bottom: kb + 9 + 56 + 18,
              child: _StateTip(key: ValueKey(_stateTipN), text: _stateTip!),
            ),
        ],
        // toast
        Positioned(
          left: 0,
          right: 0,
          top: geo.toastTop,
          child: Center(child: Toast(controller: _toast)),
        ),
        if (_nudge)
          Positioned(
            left: 0,
            right: 0,
            top: geo.headerTop + 130,
            child: Center(
              child: _SlideUp(
                from: 20,
                child: NudgeCard(onContinue: _nudgeContinue),
              ),
            ),
          ),
      ],
    );

    // App surface: pushed back under sheets, shortened for the theme panel.
    final surface = AnimatedBuilder(
      animation: Listenable.merge([_sheetP, _accP, _appearC, _appIn]),
      builder: (context, child) {
        final sp = _sheetP.value, ap = _acc ? _accP.value : 0.0;
        final a = _appearC.value.clamp(0.0, 1.0).toDouble();
        final double scale =
            1 - math.max(.088 * sp, (_settings ? .0 : .07) * ap);
        final double dy = math.max(36 * sp, 30 * ap);
        final double r = 40 * math.max(math.max(sp, ap), a);
        return Opacity(
          opacity: _appIn.value,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: geo.height - (Geo.swatchPanelHeight + 18) * a,
              child: Transform(
                alignment: Alignment.topCenter,
                transform: Matrix4.translationValues(0, dy, 0)
                  ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
                child: ClipRRect(
                  borderRadius: a > 0
                      ? BorderRadius.vertical(bottom: Radius.circular(r))
                      : BorderRadius.circular(r),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
      child: app,
    );

    final sheetDim = AnimatedBuilder(
      animation: Listenable.merge([_sheetP, _accP, _payP]),
      builder: (_, _) {
        final v = math.max(
          .33 * _sheetP.value,
          math.max(.33 * _accP.value, .33 * _payP.value),
        );
        if (v <= .001) return const SizedBox.shrink();
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _closeTop,
          child: ColoredBox(color: Color.fromRGBO(0, 0, 0, v)),
        );
      },
    );

    final tallTop = geo.safeTop > 0 ? geo.safeTop : 24.0;

    final body = ColoredBox(
      color: _appear || _appearC.value > 0 ? const Color(0xFF000000) : t.bg,
      child: Stack(
        children: [
          Positioned.fill(child: surface),
          Positioned.fill(child: sheetDim),
          // settings
          Positioned(
            left: 14,
            right: 14,
            bottom: math.max(geo.safeBottom, 14),
            child: SpringSheet(
              key: ValueKey(_settingsKey),
              open: _settings,
              progress: _sheetP,
              onDismiss: _closeSettings,
              child: SettingsContent(
                dealText: _countdownText == null
                    ? null
                    : 'Goofy Good Deal  $_countdownText',
                actions: SettingsActions(
                  close: _closeSettings,
                  openAccomplishments: _openAcc,
                  openAppearance: _openAppearance,
                  openOffer: () => _openPay(PaywallMode.offer),
                  showMenu: (items, anchor, onPick, {tall = false}) => setState(
                    () => _menu = MenuSpec(items, anchor, onPick, tall: tall),
                  ),
                  pickTime: (title, m, done) =>
                      setState(() => _time = TimeSpec(title, m, done)),
                  toast: _say,
                  eraseAll: _eraseAll,
                ),
              ),
            ),
          ),
          // theme picker
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: Geo.swatchPanelHeight,
            child: AnimatedBuilder(
              animation: _appearC,
              builder: (_, child) {
                final a = _appearC.value;
                if (a <= .001) return const SizedBox.shrink();
                return Transform.translate(
                  offset: Offset(0, (1 - a) * (Geo.swatchPanelHeight + 26)),
                  child: child,
                );
              },
              child: AppearancePanel(
                selected: d.settings.theme,
                onPick: (i) => _ctl.updateSettings((s) => s.copyWith(theme: i)),
                onBack: () => _closeAppearance(revert: true),
                onDone: () {
                  if (paywallEnabled && !themes[d.settings.theme].free) {
                    return _openPay(PaywallMode.unlock);
                  }
                  _closeAppearance();
                },
              ),
            ),
          ),
          // accomplishments
          Positioned(
            left: 0,
            right: 0,
            top: tallTop,
            bottom: 0,
            child: SpringSheet(
              open: _acc,
              progress: _accP,
              travel: geo.height,
              onDismiss: () => setState(() => _acc = false),
              child: AccomplishmentsContent(
                onClose: () => setState(() => _acc = false),
              ),
            ),
          ),
          if (paywallEnabled)
            Positioned(
              left: 0,
              right: 0,
              top: tallTop,
              bottom: 0,
              child: SpringSheet(
                open: _paywall != null,
                progress: _payP,
                travel: geo.height,
                onDismiss: _closePay,
                child: PaywallContent(
                  mode: _paywall ?? PaywallMode.offer,
                  service: ref.read(purchaseProvider),
                  onClose: _closePay,
                ),
              ),
            ),
          if (_menu != null)
            Positioned.fill(
              child: GlassMenu(
                spec: _menu!,
                screen: geo.size,
                onClose: () => setState(() => _menu = null),
              ),
            ),
          if (_time != null)
            Positioned.fill(
              child: TimePickerPop(
                spec: _time!,
                onClose: () => setState(() => _time = null),
              ),
            ),
          if (!d.flags.seenWelcome)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _welcomeOut,
                builder: (_, child) => Transform.translate(
                  offset: Offset(
                    0,
                    -geo.height * Curves.easeIn.transform(_welcomeOut.value),
                  ),
                  child: child,
                ),
                child: WelcomeScreen(onStart: _start),
              ),
            ),
        ],
      ),
    );

    return PopScope(
      canPop: !_anythingOpen && d.flags.seenWelcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeTop();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            (t.dark || _appear
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(
                  statusBarColor: const Color(0x00000000),
                  systemNavigationBarColor: const Color(0x00000000),
                ),
        child: body,
      ),
    );
  }
}

/// Slides up into place with a small back-out (web tip card / edit bar).
class _SlideUp extends StatefulWidget {
  const _SlideUp({required this.child, this.from = 150});
  final Widget child;
  final double from;

  @override
  State<_SlideUp> createState() => _SlideUpState();
}

class _SlideUpState extends State<_SlideUp>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 430),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        if (reduce) return Opacity(opacity: _c.value, child: child);
        final v = const Cubic(.34, 1.4, .64, 1).transform(_c.value);
        return Transform.translate(
          offset: Offset(0, widget.from * (1 - v)),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// "Started" bubble above the edit bar after a state tap.
class _StateTip extends StatefulWidget {
  const _StateTip({super.key, required this.text});
  final String text;

  @override
  State<_StateTip> createState() => _StateTipState();
}

class _StateTipState extends State<_StateTip>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  )..forward();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 1300), () {
      if (mounted) {
        _c.animateBack(0, duration: const Duration(milliseconds: 200));
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final v = Curves.easeOutBack.transform(_c.value);
          return Opacity(
            opacity: _c.value,
            child: Transform.translate(
              offset: Offset(0, 6 * (1 - v)),
              child: Transform.scale(scale: .85 + .15 * v, child: child),
            ),
          );
        },
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            widget.text,
            style: TextStyle(
              fontFamily: Fonts.text,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1A1A1A),
            ),
          ),
        ),
      ),
    );
  }
}
