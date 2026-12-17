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
import '../../core/motion.dart';
import '../../core/notch.dart';
import '../../core/task_parser.dart';
import '../../data/models.dart';
import '../../services/notifications.dart';
import '../../services/purchase_service.dart';
import '../../services/fx.dart';
import '../../services/speech.dart';
import '../../state/app_controller.dart';
import '../sheets/accomplishments.dart';
import '../sheets/appearance.dart';
import '../sheets/paywall.dart';
import '../sheets/popups.dart';
import '../sheets/settings_sheet.dart';
import '../sheets/sheet_kit.dart';
import '../theme/tokens.dart';
import '../mascot/mascot.dart';
import '../onboarding/onboarding.dart';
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
  late final _appIn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: ref.read(appProvider).flags.seenWelcome ? 1 : 0,
  );

  // The mascot: absolute position in the app, scale, tilt and visibility.
  final _mascot = GlobalKey<MascotState>();
  final _mascotHost = GlobalKey();
  final _contentRight = ValueNotifier<double>(200);
  late final _mx = AnimationController.unbounded(vsync: this);
  late final _my = AnimationController.unbounded(vsync: this);
  late final _ms = AnimationController.unbounded(vsync: this, value: 1);
  late final _mr = AnimationController.unbounded(vsync: this);
  late final _mo = AnimationController.unbounded(vsync: this, value: 1);
  Offset? _mTarget;
  Offset? _mKey;
  bool _mPlaced = false;
  bool _mFlying = false; // dragged or landing: drawn above everything
  bool _pointerOnMascot = false;
  _MascotDrag? _mDrag;
  bool _onboardingLanding = false;

  BuildContext? _editCtx;
  double _lastKb = 0;

  /// 0 = dock shown, 1 = slid away (typing). The notch closes with it.
  late final AnimationController _dockAway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  )..addListener(() => _depth.value = Notch.d * (1 - _dockAway.value));
  final _depth = ValueNotifier<double>(Notch.d);
  bool _awayShown = false;
  double _appearShrink = 0;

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
    _contentRight.addListener(() {
      if (mounted) setState(() {});
    });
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
    _appIn.dispose();
    for (final c in [_mx, _my, _ms, _mr, _mo]) {
      c.dispose();
    }
    _contentRight.dispose();
    _dockAway.dispose();
    _depth.dispose();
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
    _mascot.currentState?.paused = s != AppLifecycleState.resumed;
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
      _panelBase - _appearShrink * _appearC.value.clamp(0.0, 1.0),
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

  MascotState? get _m => _mascot.currentState;
  bool get _away => _input != _Input.none;

  /// Completing: "all done" when it was the last open to-do.
  void _completeFx(String id) {
    final open = ref
        .read(appProvider)
        .todo
        .where((x) => !x.isDone && x.id != id);
    Fx.play(open.isEmpty ? Sfx.allDone : Sfx.complete);
    _m?.hop();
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
    Fx.play(Sfx.openInput);
    _m?.look(0, 1);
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
    _m?.look(0, 0);
    setState(() => _input = _Input.none);
    if (!save || text.trim().isEmpty) return;
    final r = _ctl.addTyped(text);
    if (r == null) return;
    Fx.play(Sfx.taskAdded);
    _m?.hop();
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
    _editCtx = cardContext;
    _m?.look(0, 1);
    setState(() {
      _input = _Input.edit;
      _editId = t.id;
      _editKind = kind;
      _editSt = t.st;
      _editCat = t.cat;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _keepEditVisible());
  }

  /// Scrolls only as much as needed to keep the edited row in view above
  /// the keyboard and edit bar. Never jumps the row to the top.
  void _keepEditVisible() {
    final c = _editCtx;
    if (c == null || !c.mounted || _input != _Input.edit) return;
    for (final policy in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(
        c,
        alignmentPolicy: policy,
        duration: const Duration(milliseconds: 430),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _closeEdit({required bool save}) {
    final id = _editId;
    if (_input != _Input.edit || id == null) return;
    _focus.unfocus();
    final task = ref.read(appProvider).find(id);
    _editCtx = null;
    _m?.look(0, 0);
    setState(() {
      _input = _Input.none;
      _editId = null;
      _stateTip = null;
    });
    if (task == null) return;
    if (save) _ctl.editTask(id, title: _text.text, cat: _editCat);
    if (_editKind == CardKind.todo && _editSt != task.st) {
      if (_editSt == St.done) {
        _completeFx(id);
        _ctl.complete(id);
        _maybeNudge();
      } else {
        _ctl.setTaskState(id, _editSt);
      }
    } else if (_editKind == CardKind.done && _editSt != St.done) {
      Fx.play(Sfx.uncheck);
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
    Fx.play(s == St.done ? Sfx.complete : Sfx.tick);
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
      Fx.play(Sfx.uncheck);
      _ctl.uncomplete(t.id);
      return;
    }
    if (t.isDone) {
      Fx.play(Sfx.uncheck);
      _ctl.reopen(t.id);
      return;
    }
    _completeFx(t.id);
    _ctl.complete(t.id);
    _maybeNudge();
  }

  void _onSwipe(Task t, bool forward) {
    final next = forward ? math.min(St.done, t.st + 1) : St.todo;
    if (next == St.done) {
      _completeFx(t.id);
      _maybeNudge();
    } else {
      Fx.play(forward ? Sfx.toggleOn : Sfx.uncheck);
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
    Fx.play(Sfx.toggleOn);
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
    Fx.play(Sfx.recStart);
    _toast.hide();
    _m?.mood(Mood.wide);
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
      _m?.mood(Mood.open);
      Fx.play(Sfx.error);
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
    Fx.play(Sfx.recStop);
    _m?.mood(Mood.open);
    setState(() {
      _recording = false;
      _thinking = true;
    });
    _animVoice(0);
    final started = DateTime.now();
    final text = await _voice.stop();
    _voice.reset();
    Fx.restoreSession();
    final wait = 700 - DateTime.now().difference(started).inMilliseconds;
    if (wait > 0) await Future<void>.delayed(Duration(milliseconds: wait));
    if (!mounted) return;
    setState(() => _thinking = false);
    if (text.trim().isEmpty) {
      Fx.play(Sfx.error);
      _say('No Speech Detected');
      return;
    }
    final items = parseVoice(text, DateTime.now());
    if (items.isEmpty) {
      Fx.play(Sfx.error);
      _say('No To-Dos or Instructions Detected');
      return;
    }
    _ctl.addVoice(
      items,
      onSettled: () {
        if (!mounted) return;
        _say('${items.length} task${items.length > 1 ? 's' : ''} created');
        Fx.play(Sfx.voiceFound);
        _m?.hop();
      },
      onMovedToUpcoming: () {
        if (mounted) Fx.play(Sfx.dragDrop);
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
    Fx.play(Sfx.sheetOpen);
    setState(() {
      _settings = true;
      _settingsKey++;
    });
  }

  void _closeSettings() {
    if (_settings) Fx.play(Sfx.sheetClose);
    setState(() => _settings = false);
  }

  void _openAcc() {
    if (_input != _Input.none) return;
    Fx.play(Sfx.sheetOpen);
    setState(() => _acc = true);
  }

  void _closeAcc() {
    if (_acc) Fx.play(Sfx.sheetClose);
    setState(() => _acc = false);
  }

  /// Settings → Replay Intro.
  void _replayIntro() {
    setState(() => _settings = false);
    _appIn.value = 0;
    _ctl.updateFlags((f) => f.copyWith(seenWelcome: false, seenTip: false));
  }

  void _openAppearance() {
    Fx.play(Sfx.sheetOpen);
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
    Fx.play(Sfx.sheetClose);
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
    _appIn.value = 0;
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
    if (_acc) return _closeAcc();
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

  // ---------------------------------------------------------------- onboarding

  /// The big onboarding mascot has landed in its small spot.
  void _onboardingDone() {
    _ctl.updateFlags((f) => f.copyWith(seenWelcome: true));
    _ctl.updateSettings(
      (s) => s.copyWith(mascotOnDock: false, mascotLeft: _defaultMascotLeft),
    );
    final t = _mTarget;
    if (t != null) {
      _mx.value = t.dx;
      _my.value = t.dy - 34;
      _onboardingLanding = true;
      _my
          .animateTo(
            t.dy,
            duration: const Duration(milliseconds: 600),
            curve: const BackOut(2.6),
          )
          .whenCompleteOrCancel(() {
            if (mounted) setState(() => _onboardingLanding = false);
          });
    }
    Future.delayed(const Duration(milliseconds: 380), () {
      _m?.hop();
      Fx.play(Sfx.mascotDrop);
    });
    _queueTip();
  }

  // ---------------------------------------------------------------- mascot

  double _defaultMascotLeft = 214;

  /// Where the mascot rests: just right of the title/chips on the panel's
  /// top edge (at most 272), or on top of the dock.
  Offset _mascotSpot(Geo geo, Settings s) {
    final dock = Offset(geo.dockLeft + 1, geo.dockTopFor(geo.panelHeight) - 50);
    if (s.mascotOnDock) return dock;
    final maxLeft = geo.panelRight - 104;
    final minLeft = math.max(16.0, _contentRight.value + 2);
    final top = geo.headerTop + 6;
    // No room next to the chips: it waits on top of the dock instead.
    if (minLeft > maxLeft) return dock;
    return Offset(
      (s.mascotLeft ?? _defaultMascotLeft).clamp(minLeft, maxLeft),
      top,
    );
  }

  void _settleMascot(Offset to, {required bool away}) {
    if (_mDrag != null || _mFlying || _onboardingLanding) return;
    final x = to.dx + (away ? 96 : 0);
    if (!_mPlaced) {
      _mPlaced = true;
      _mx.value = x;
      _my.value = to.dy;
      _mo.value = away ? 0 : 1;
      return;
    }
    if (_reduce) {
      _mx.value = x;
      _my.value = to.dy;
    } else {
      springTo(_mx, x, Springs.move);
      springTo(_my, to.dy, Springs.move);
    }
    _mo.animateTo(
      away ? 0 : 1,
      duration: Duration(milliseconds: away ? 220 : 320),
      curve: Curves.easeOut,
    );
  }

  void _mDown(PointerDownEvent e) {
    _pointerOnMascot = true;
    _mDrag = _MascotDrag(e.pointer, e.position, Offset(_mx.value, _my.value))
      ..add(e.position, e.timeStamp);
    _m?.stretch(true);
  }

  void _mMove(PointerMoveEvent e) {
    final d = _mDrag;
    if (d == null || d.pointer != e.pointer) return;
    final delta = e.position - d.start;
    d.add(e.position, e.timeStamp);
    if (!d.moved) {
      if (delta.distance < 8) return;
      d.moved = true;
      for (final c in [_mx, _my, _ms, _mr]) {
        c.stop();
      }
      setState(() => _mFlying = true);
      Fx.play(Sfx.mascotGrab);
      _m?.busy = true;
      _m?.mood(Mood.wide);
      _m?.stretch(false);
      _ms.animateTo(
        1.18,
        duration: const Duration(milliseconds: 250),
        curve: const BackOut(2),
      );
    }
    _mx.value = d.origin.dx + delta.dx;
    _my.value = d.origin.dy + delta.dy;
    _mr.value = ((e.position.dx - d.samples.first.$1.dx) * .25).clamp(
      -14.0,
      14.0,
    );
    _m?.look((delta.dx / 60).clamp(-1.0, 1.0), (delta.dy / 60).clamp(-.6, 1.0));
  }

  void _mUp(PointerEvent e) {
    final d = _mDrag;
    if (d == null || d.pointer != e.pointer) return;
    _mDrag = null;
    if (!d.moved) {
      _m?.stretch(false);
      _m?.squish();
      Fx.play(Sfx.mascotTap);
      return;
    }
    final geo = Geo.of(context);
    // Throw: project where the finger was heading (d = 0.99).
    final v = d.velocity;
    final c = Offset(_mx.value + 32, _my.value + 32);
    final p = c + Offset(project(v.dx), project(v.dy));
    final toDock =
        p.dx > geo.panelRight - 110 &&
        p.dy > geo.dockTopFor(geo.panelHeight) - 120;
    _ctl.updateSettings(
      (s) => toDock
          ? s.copyWith(mascotOnDock: true)
          : s.copyWith(mascotOnDock: false, mascotLeft: p.dx - 32),
    );
    final t = _mascotSpot(geo, ref.read(appProvider).settings);
    _mTarget = t;
    _m?.mood(Mood.open);
    _m?.look(0, 0);
    // Fly above everything to just over the spot, drop in, hop, tuck in.
    const fly = Duration(milliseconds: 420);
    _ms.animateTo(1, duration: fly, curve: Curves.easeOutCubic);
    _mr.animateTo(0, duration: fly, curve: Curves.easeOutCubic);
    _mx.animateTo(t.dx, duration: fly, curve: Curves.easeOutCubic);
    _my
        .animateTo(t.dy - 22, duration: fly, curve: Curves.easeOutCubic)
        .whenCompleteOrCancel(() {
          if (!mounted) return;
          Fx.play(Sfx.mascotDrop);
          Future.delayed(const Duration(milliseconds: 100), () => _m?.hop());
          _my
              .animateTo(
                t.dy,
                duration: const Duration(milliseconds: 450),
                curve: const BackOut(2.4),
              )
              .whenCompleteOrCancel(() {
                if (!mounted) return;
                _m?.busy = false;
                setState(() => _mFlying = false);
              });
        });
  }

  Widget _mascotView() {
    return AnimatedBuilder(
      key: _mascotHost,
      animation: Listenable.merge([_mx, _my, _ms, _mr, _mo]),
      builder: (context, child) => Positioned(
        left: _mx.value,
        top: _my.value,
        child: IgnorePointer(
          ignoring: _mo.value < .5,
          child: Opacity(
            opacity: _mo.value.clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: _mr.value * math.pi / 180,
              child: Transform.scale(scale: _ms.value, child: child),
            ),
          ),
        ),
      ),
      child: Semantics(
        label: '$appName mascot',
        hint: 'Drag to move it',
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _mDown,
          onPointerMove: _mMove,
          onPointerUp: _mUp,
          onPointerCancel: _mUp,
          child: Mascot(key: _mascot, size: 64),
        ),
      ),
    );
  }

  Offset _toGlobal(Offset local) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) return box.localToGlobal(local);
    return local;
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
    ref.listen(appProvider.select((x) => x.page), (a, b) {
      if (a == null || a == b) return;
      Fx.play(Sfx.flip);
      _m?.duck();
    });

    // While typing or editing the dock (and a mascot sitting on it) slide away.
    final away = _input != _Input.none;
    if (away != _awayShown) {
      _awayShown = away;
      if (_reduce) {
        _dockAway.value = away ? 1 : 0;
      } else {
        _dockAway.animateTo(
          away ? 1 : 0,
          duration: Duration(milliseconds: away ? 240 : 360),
          curve: away ? Curves.easeInCubic : Curves.easeOutCubic,
        );
      }
    }
    _appearShrink = geo.appearanceShrink;
    _defaultMascotLeft = geo.panelLeft + 198;
    final spot = _mascotSpot(geo, d.settings);
    // On the dock it steps away with the dock (typing) and while picking a
    // theme (the dock moves up with the shrinking panel).
    final onDock = spot.dx == geo.dockLeft + 1;
    final mAway = (away || _appear) && onDock;
    final mKey = Offset(spot.dx + (mAway ? 96 : 0), spot.dy);
    if (_mKey != mKey) {
      _mKey = mKey;
      _mTarget = spot;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _settleMascot(spot, away: mAway);
      });
    }
    // Keep the edited row visible as the keyboard comes up.
    if (_input == _Input.edit && kb != _lastKb) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _keepEditVisible());
    }
    _lastKb = kb;
    final mLayer = _mFlying ? 2 : (d.settings.mascotOnDock ? 1 : 0);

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
            contentRight: _contentRight,
            timerText: _countdownText,
          ),
        ),
        if (mLayer == 0) _mascotView(),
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
              depth: _depth,
              extraBottom: _input != _Input.none
                  ? 440
                  : (_recording || _thinking ? 104 : 0),
              callbacks: PanelCallbacks(
                onRing: _onRing,
                onEdit: _openEdit,
                onSwipe: _onSwipe,
                onAccomplishments: _openAcc,
              ),
            ),
          ),
        ),
        if (mLayer == 1) _mascotView(),
        AnimatedBuilder(
          animation: Listenable.merge([_panelH, _dockAway]),
          builder: (context, child) => Positioned(
            left: geo.dockLeft + 96 * _dockAway.value,
            top: geo.dockTopFor(_away ? geo.panelHeight : _panelH.value),
            child: IgnorePointer(
              ignoring: _dockAway.value > .05,
              child: Opacity(
                opacity: (1 - _dockAway.value).clamp(0.0, 1.0).toDouble(),
                child: child,
              ),
            ),
          ),
          child: RepaintBoundary(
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
                  d.page == ListPage.upcoming
                      ? ListPage.todo
                      : ListPage.upcoming,
                );
              },
              onAdd: _openAdd,
              onRecord: _toggleRecord,
              recording: _recording,
              thinking: _thinking,
              hint: _tip,
            ),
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
          left: geo.panelLeft + 8,
          width: geo.dockLeft - geo.panelLeft - 16,
          top: geo.panelBottom - 98,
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
            top: geo.dockTopFor(geo.panelHeight) - 150,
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
          left: geo.panelLeft + 4,
          width: geo.dockLeft - geo.panelLeft - 8,
          top: geo.panelBottom - 58,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Toast(controller: _toast),
            ),
          ),
        ),
        if (mLayer == 2) _mascotView(),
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
                    : '$appName Deal  $_countdownText',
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
                  replayIntro: _replayIntro,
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
              onDismiss: _closeAcc,
              child: AccomplishmentsContent(onClose: _closeAcc),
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
              child: Onboarding(
                target:
                    _toGlobal(Offset(_defaultMascotLeft, geo.headerTop + 6)) &
                    const Size.square(64),
                onReveal: () => _appIn.forward(from: 0),
                onDone: _onboardingDone,
              ),
            ),
        ],
      ),
    );

    final root = Listener(
      // The mascot looks toward every touch.
      onPointerDown: (e) {
        if (!_pointerOnMascot) _m?.lookAt(e.position);
        _pointerOnMascot = false;
      },
      child: body,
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
        child: root,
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

/// One mascot drag: where it started and the last few samples (for velocity).
class _MascotDrag {
  _MascotDrag(this.pointer, this.start, this.origin);
  final int pointer;
  final Offset start;
  final Offset origin;
  bool moved = false;
  final samples = <(Offset, Duration)>[];

  void add(Offset p, Duration t) {
    samples.add((p, t));
    if (samples.length > 6) samples.removeAt(0);
  }

  /// Points per second over the recent samples.
  Offset get velocity {
    if (samples.length < 2) return Offset.zero;
    final a = samples.first, b = samples.last;
    final dt = math.max(16, (b.$2 - a.$2).inMilliseconds) / 1000;
    return (b.$1 - a.$1) / dt;
  }
}
