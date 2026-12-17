import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/dates.dart';
import '../../core/motion.dart';
import '../../core/task_parser.dart' show whenLabel;
import '../../data/models.dart';
import '../theme/tokens.dart';
import '../widgets/ring_icon.dart';
import 'hug.dart';
import '../../services/fx.dart';

enum CardKind { todo, done, upcoming }

const _swipeThreshold = 60.0;
const _swipeMaxForward = 175.0;
const _swipeMaxBack = 120.0;
const _cardWidthRef = 344.0;
const greyRing = Color(0xFFA6A6AA);
const doneGrey = Color(0xFFA6A5AA);

/// One task row. Hugs the notch, swipes between states, collapses away.
class TaskCard extends StatefulWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.kind,
    required this.now,
    this.processing = false,
    this.revealing = false,
    this.deleting = false,
    this.leaving = false,
    this.hidden = false,
    this.link,
    this.onRing,
    this.onTap,
    this.onSwipe,
    this.onLeft,
  });

  final Task task;
  final CardKind kind;
  final DateTime now;
  final bool processing;

  /// Slides right to show its date before moving to Upcoming.
  final bool revealing;
  final bool deleting;

  /// Collapses, then calls [onLeft].
  final bool leaving;

  /// Hidden while the edit card floats over it.
  final bool hidden;
  final LayerLink? link;
  final VoidCallback? onRing;

  /// Tap on the card body (gets the card's context, to scroll it into view).
  final void Function(BuildContext context)? onTap;

  /// Called after a committed swipe. forward = next state.
  final void Function(bool forward)? onSwipe;
  final VoidCallback? onLeft;

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard>
    with TickerProviderStateMixin
    implements HugClient {
  late final _width = AnimationController.unbounded(vsync: this);
  late final _slide = AnimationController.unbounded(vsync: this);
  late final _collapse = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 250),
  );
  final _boxKey = GlobalKey();
  HugController? _hug;
  bool _hugged = false;
  double _target = 0;

  // swipe
  double _dragX = 0;
  int _dir = 0;
  bool _passed = false;
  bool _swiping = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final h = HugScope.of(context);
    if (h != _hug) {
      _hug?.remove(this);
      _hug = h?..add(this);
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.leaving) _startLeave();
    if (widget.revealing) _startReveal();
  }

  @override
  void didUpdateWidget(TaskCard old) {
    super.didUpdateWidget(old);
    if (widget.leaving && !old.leaving) _startLeave();
    if (!widget.leaving && old.leaving) _collapse.value = 1;
    if (widget.revealing && !old.revealing) _startReveal();
    if (!widget.revealing && old.revealing && !_swiping) _slide.value = 0;
    _hug?.schedule();
  }

  void _startLeave() {
    _collapse.animateTo(0, curve: Curves.easeIn).whenCompleteOrCancel(() {
      if (mounted && widget.leaving) widget.onLeft?.call();
    });
  }

  void _startReveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _slide.animateTo(
        134,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _hug?.remove(this);
    _width.dispose();
    _slide.dispose();
    _collapse.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- hug

  @override
  RenderBox? get hugBox =>
      _boxKey.currentContext?.findRenderObject() as RenderBox?;

  @override
  void hugTo(double w) {
    if (!mounted) return;
    if (!_hugged) {
      _hugged = true;
      _target = w;
      setState(() => _width.value = w);
      return;
    }
    if ((_target - w).abs() < .5) return;
    _target = w;
    if (reduceMotionOf(context)) {
      _width.value = w;
    } else {
      springTo(_width, w, Springs.move);
    }
  }

  // ---------------------------------------------------------------- swipe

  bool get _canSwipe =>
      widget.onSwipe != null &&
      widget.kind == CardKind.todo &&
      !widget.processing &&
      !widget.deleting &&
      !widget.leaving;

  bool _allowed(int dir) =>
      dir < 0 ? widget.task.st < St.done : widget.task.st > St.todo;

  double _mapX(double dx) {
    if (_dir == 0) return 0;
    if (!_allowed(_dir)) return rubberBand(dx, _cardWidthRef) * .4;
    if (_dir < 0) {
      if (dx > 0) return rubberBand(dx, _cardWidthRef) * .4;
      if (dx < -_swipeMaxForward) {
        return -_swipeMaxForward +
            rubberBand(dx + _swipeMaxForward, _cardWidthRef);
      }
      return dx;
    }
    if (dx < 0) return rubberBand(dx, _cardWidthRef) * .4;
    if (dx > _swipeMaxBack) {
      return _swipeMaxBack + rubberBand(dx - _swipeMaxBack, _cardWidthRef);
    }
    return dx;
  }

  void _onStart(DragStartDetails d) {
    _slide.stop();
    _dragX = _slide.value;
    _dir = 0;
    _passed = false;
    setState(() => _swiping = true);
  }

  void _onUpdate(DragUpdateDetails d) {
    _dragX += d.delta.dx;
    if (_dir == 0 && _dragX != 0) setState(() => _dir = _dragX < 0 ? -1 : 1);
    final x = _mapX(_dragX);
    _slide.value = x;
    final passed = _dir != 0 && _allowed(_dir) && x * _dir > _swipeThreshold;
    if (passed != _passed) {
      Fx.play(Sfx.tick);
      setState(() => _passed = passed);
    }
  }

  void _onEnd(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dx;
    final x = _slide.value;
    final projected = x + project(v);
    final commit =
        _dir != 0 &&
        _allowed(_dir) &&
        (_passed || (projected * _dir > _swipeThreshold && x * _dir > 16));
    springTo(_slide, 0, Springs.flick, velocity: v).whenCompleteOrCancel(() {
      if (mounted) setState(() => _swiping = false);
    });
    if (commit) widget.onSwipe?.call(_dir < 0);
  }

  void _onCancel() {
    springTo(_slide, 0, Springs.move);
    setState(() => _swiping = false);
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final task = widget.task;
    Widget body = widget.kind == CardKind.upcoming
        ? _upcomingBody(t, task)
        : _taskBody(t, task);
    body = Container(
      key: _boxKey,
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: body,
    );
    // Hide the card under the edit field, but keep painting the anchor
    // (an opacity of 0 skips painting, and the field would lose its place).
    body = Opacity(opacity: widget.hidden ? 0 : 1, child: body);
    if (widget.link != null) {
      body = CompositedTransformTarget(link: widget.link!, child: body);
    }

    final sliding = AnimatedBuilder(
      animation: _slide,
      builder: (_, child) =>
          Transform.translate(offset: Offset(_slide.value, 0), child: child),
      child: body,
    );

    Widget? behind;
    if (widget.revealing && task.due != null) {
      behind = _revealLabel(task);
    } else if (_swiping && _dir != 0) {
      behind = _swipeLabel(t);
    }

    Widget card = Stack(
      children: [
        if (behind != null) Positioned.fill(child: behind),
        sliding,
      ],
    );

    card = AnimatedBuilder(
      animation: _width,
      builder: (_, child) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: SizedBox(width: _hugged ? _width.value : null, child: child),
      ),
      child: card,
    );

    if (_canSwipe) {
      card = GestureDetector(
        onHorizontalDragStart: _onStart,
        onHorizontalDragUpdate: _onUpdate,
        onHorizontalDragEnd: _onEnd,
        onHorizontalDragCancel: _onCancel,
        child: card,
      );
    }

    card = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap == null ? null : () => widget.onTap!(context),
      child: card,
    );
    card = _semantics(task, card);

    return SizeTransition(
      sizeFactor: CurvedAnimation(parent: _collapse, curve: Curves.easeIn),
      axisAlignment: -1,
      child: FadeTransition(
        opacity: _collapse,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: RepaintBoundary(child: card),
        ),
      ),
    );
  }

  Widget _semantics(Task task, Widget child) {
    final due = task.due == null
        ? ''
        : ', due ${whenLabel(task.due!, task.minutes, widget.now)}';
    final state = widget.kind == CardKind.upcoming
        ? ''
        : ', ${St.names[task.st]}';
    return Semantics(
      container: true,
      label: '${task.title}$state$due',
      button: widget.onTap != null,
      onTapHint: 'Edit',
      customSemanticsActions: {
        if (widget.onRing != null)
          CustomSemanticsAction(
            label: task.isDone ? 'Mark not done' : 'Complete',
          ): widget.onRing!,
        if (_canSwipe && task.st < St.done)
          const CustomSemanticsAction(label: 'Next state'): () =>
              widget.onSwipe!(true),
        if (_canSwipe && task.st > St.todo)
          const CustomSemanticsAction(label: 'Back to to do'): () =>
              widget.onSwipe!(false),
      },
      child: ExcludeSemantics(child: child),
    );
  }

  Color _ringColor(Tokens t, Task task) {
    if (widget.kind == CardKind.done) return const Color(0xFFA2A2A4);
    if (widget.processing || !task.sorted) return greyRing;
    return t.ring;
  }

  Widget _taskBody(Tokens t, Task task) {
    final hasChips =
        task.due != null ||
        (widget.kind == CardKind.done &&
            task.completedAt != null &&
            task.due != null);
    final isDone = task.isDone;
    final titleColor = widget.deleting
        ? Tokens.pink
        : isDone
        ? doneGrey
        : widget.processing
        ? Tokens.muted
        : t.text;
    final ring = widget.deleting
        ? const DeleteRing()
        : RingIcon(
            state: task.st,
            color: _ringColor(t, task),
            checkColor: t.card,
          );
    return Padding(
      padding: EdgeInsets.only(bottom: hasChips ? 12 : 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: hasChips ? 50 : 52,
            child: Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onRing,
                  child: SizedBox(
                    width: 48,
                    height: double.infinity,
                    child: Padding(
                      padding: EdgeInsets.only(left: 15, top: hasChips ? 4 : 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ring,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: 16, top: hasChips ? 4 : 0),
                    child: Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 21,
                        height: 26 / 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.45,
                        color: titleColor,
                        decoration: (isDone || widget.deleting)
                            ? TextDecoration.lineThrough
                            : null,
                        decorationThickness: 2,
                        decorationColor: titleColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (hasChips)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  DateChip(
                    label: isDone && task.completedAt != null
                        ? 'Completed ${shortDate(task.completedAt!)}'
                        : whenLabel(task.due!, task.minutes, widget.now),
                    faded: isDone,
                  ),
                  const Spacer(),
                  if (task.bell)
                    const IconChip(icon: PhosphorIconsRegular.bell),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _upcomingBody(Tokens t, Task task) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              task.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 21,
                height: 26 / 21,
                fontWeight: FontWeight.w600,
                letterSpacing: -.4,
                color: t.text,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Transform.translate(
            offset: const Offset(-4, 0),
            child: Row(
              children: [
                DateChip(
                  label: task.due == null
                      ? 'Someday'
                      : whenLabel(task.due!, task.minutes, widget.now),
                ),
                const Spacer(),
                if (task.bell) const IconChip(icon: PhosphorIconsRegular.bell),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _revealLabel(Task task) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.only(left: 14),
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(PhosphorIconsFill.clock, size: 20, color: Tokens.blue),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                whenLabel(task.due!, task.minutes, widget.now),
                maxLines: 1,
                style: TextStyle(
                  fontFamily: Fonts.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Tokens.blue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _swipeLabel(Tokens t) {
    final forward = _dir < 0;
    final allowed = _allowed(_dir);
    if (!allowed) return const SizedBox.shrink();
    final next = forward ? widget.task.st + 1 : St.todo;
    const grey = Color(0xFFA0A0A0);
    final name = forward
        ? (next == St.done
              ? 'Done'
              : St.names[next].replaceAll('In progress', 'In Progress'))
        : 'Uncheck';
    final icon = RingIcon(
      state: next,
      color: grey,
      size: 21,
      checkColor: t.panel,
    );
    final text = Text(
      name,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w500,
        color: grey,
      ),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        height: 54,
        child: AnimatedOpacity(
          opacity: _passed ? 1 : .55,
          duration: const Duration(milliseconds: 120),
          child: Padding(
            padding: EdgeInsets.only(
              left: forward ? 0 : 16,
              right: forward ? 14 : 0,
            ),
            child: Row(
              mainAxisAlignment: forward
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              children: forward
                  ? [text, const SizedBox(width: 8), icon]
                  : [icon, const SizedBox(width: 8), text],
            ),
          ),
        ),
      ),
    );
  }
}

class DateChip extends StatelessWidget {
  const DateChip({super.key, required this.label, this.faded = false});
  final String label;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.dateChip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontFamily: Fonts.rounded,
          fontWeight: FontWeight.w800,
          fontSize: 11.5,
          letterSpacing: .1,
          height: 1,
          color: faded ? const Color(0xFFA8A8AA) : t.dateText,
        ),
      ),
    );
  }
}

class IconChip extends StatelessWidget {
  const IconChip({super.key, required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Container(
      width: 28,
      height: 24,
      decoration: BoxDecoration(
        color: t.dateChip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 13, color: t.iconMuted),
    );
  }
}
