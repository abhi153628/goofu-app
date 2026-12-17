import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/motion.dart';
import '../../core/notch.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../theme/tokens.dart';
import 'hug.dart';
import 'task_card.dart';
import '../../services/fx.dart';

/// What the panel needs from the home screen.
class PanelCallbacks {
  const PanelCallbacks({
    required this.onRing,
    required this.onEdit,
    required this.onSwipe,
    required this.onAccomplishments,
  });

  final void Function(Task task, CardKind kind) onRing;
  final void Function(Task task, CardKind kind, BuildContext cardContext)
  onEdit;
  final void Function(Task task, bool forward) onSwipe;
  final VoidCallback onAccomplishments;
}

/// The notched panel that holds the list, and flips between pages.
class TaskPanel extends ConsumerStatefulWidget {
  const TaskPanel({
    super.key,
    required this.width,
    required this.height,
    required this.depth,
    required this.hug,
    required this.scroll,
    required this.callbacks,
    required this.inputLink,
    required this.editLink,
    this.editingId,
    this.slot,
    this.extraBottom = 0,
  });

  final double width;
  final ValueListenable<double> height;

  /// Notch depth: full while the dock is shown, 0 while it slides away.
  final ValueListenable<double> depth;
  final HugController hug;
  final ScrollController scroll;
  final PanelCallbacks callbacks;
  final LayerLink inputLink;
  final LayerLink editLink;
  final String? editingId;

  /// Where the new-task input sits: top, bottom or nowhere.
  final AddPosition? slot;

  /// Extra scroll room while the keyboard is up.
  final double extraBottom;

  @override
  ConsumerState<TaskPanel> createState() => _TaskPanelState();
}

class _TaskPanelState extends ConsumerState<TaskPanel>
    with TickerProviderStateMixin {
  late final _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
  );
  late ListPage _shown = ref.read(appProvider).page;
  int _dir = 1;
  bool _fade = false;
  bool _secondHalf = false;
  bool _dragging = false;

  // .98 → 1 settle after a flip, and the rows rising in one after another.
  late final _settle = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 300),
  );
  late final _enter = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void initState() {
    super.initState();
    widget.scroll.addListener(widget.hug.schedule);
    widget.height.addListener(_onHeight);
    widget.depth.addListener(_onDepth);
  }

  void _onDepth() {
    widget.hug.depth = widget.depth.value;
    widget.hug.schedule();
  }

  @override
  void didUpdateWidget(TaskPanel old) {
    super.didUpdateWidget(old);
    if (old.scroll != widget.scroll) {
      old.scroll.removeListener(widget.hug.schedule);
      widget.scroll.addListener(widget.hug.schedule);
    }
    if (old.height != widget.height) {
      old.height.removeListener(_onHeight);
      widget.height.addListener(_onHeight);
    }
  }

  void _onHeight() {
    widget.hug.panelHeight = widget.height.value;
    widget.hug.schedule();
  }

  @override
  void dispose() {
    widget.scroll.removeListener(widget.hug.schedule);
    widget.height.removeListener(_onHeight);
    widget.depth.removeListener(_onDepth);
    _flip.dispose();
    _settle.dispose();
    _enter.dispose();
    super.dispose();
  }

  /// Port of `flipTo()`: 110 ms to 90°, swap, 110 ms back, then a small settle.
  Future<void> _flipTo(ListPage next) async {
    _dir = (next == ListPage.completed || _shown == ListPage.completed)
        ? -1
        : 1;
    if (reduceMotionOf(context)) {
      setState(() => _fade = true);
      await _flip.animateTo(1, duration: reducedFade);
      if (!mounted) return;
      setState(() => _shown = next);
      _jumpTop();
      await _flip.animateTo(0, duration: reducedFade);
      if (mounted) setState(() => _fade = false);
      return;
    }
    widget.hug.paused = true;
    _secondHalf = false;
    await _flip.animateTo(1, curve: Curves.easeIn);
    if (!mounted) return;
    setState(() {
      _shown = next;
      _secondHalf = true;
    });
    _jumpTop();
    await _flip.animateBack(0, curve: Curves.easeOut);
    _secondHalf = false;
    widget.hug.paused = false;
    widget.hug.schedule();
    if (!mounted) return;
    _settle.forward(from: 0);
    _enter.forward(from: 0);
  }

  void _jumpTop() {
    if (widget.scroll.hasClients) widget.scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(appProvider.select((d) => d.page));
    if (page != _shown && !_flip.isAnimating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(appProvider).page != _shown) {
          _flipTo(ref.read(appProvider).page);
        }
      });
    }
    final t = AppTheme.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([widget.height, widget.depth]),
      builder: (context, _) {
        final size = Size(widget.width, widget.height.value);
        final depth = widget.depth.value;
        return SizedBox.fromSize(
          size: size,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _flip,
              builder: (context, child) {
                if (_fade) {
                  return Opacity(opacity: 1 - _flip.value, child: child);
                }
                final angle = _flip.value * math.pi / 2 * _dir;
                final m = Matrix4.identity()
                  ..setEntry(3, 2, 0.0009)
                  ..rotateY(_secondHalf ? -angle : angle);
                return Transform(
                  transform: m,
                  alignment: Alignment.center,
                  child: child,
                );
              },
              child: ClipPath(
                key: widget.hug.panelKey,
                clipper: _NotchClipper(depth),
                child: ColoredBox(
                  color: t.panel,
                  child: Stack(
                    children: [
                      Positioned.fill(child: _list(context, t)),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _PanelLine(
                              size,
                              depth,
                              t.dark
                                  ? const Color(0x12FFFFFF)
                                  : t.card.withValues(alpha: .85),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _list(BuildContext context, Tokens t) {
    final d = ref.watch(appProvider);
    final now = DateTime.now();
    final slivers = <Widget>[];
    switch (_shown) {
      case ListPage.todo:
        slivers.addAll(_todo(d, now, t));
      case ListPage.upcoming:
        slivers.add(_upcoming(d, now, t));
      case ListPage.completed:
        slivers.add(_done(d, now, t));
    }
    slivers.add(
      SliverToBoxAdapter(child: SizedBox(height: widget.extraBottom)),
    );
    return ScaleTransition(
      scale: Tween(
        begin: .98,
        end: 1.0,
      ).animate(CurvedAnimation(parent: _settle, curve: Curves.easeOut)),
      child: MediaQuery(
        // 10 pt before a drag picks a direction (swipe vs scroll).
        data: MediaQuery.of(
          context,
        ).copyWith(gestureSettings: const DeviceGestureSettings(touchSlop: 10)),
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (_) {
            widget.hug.schedule();
            return false;
          },
          child: CustomScrollView(
            controller: widget.scroll,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
                sliver: SliverMainAxisGroup(slivers: slivers),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slot() => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CompositedTransformTarget(
        link: widget.inputLink,
        child: const SizedBox(height: 54),
      ),
    ),
  );

  List<Widget> _todo(AppData d, DateTime now, Tokens t) {
    bool vis(Task x) => d.filter == 'All' || x.cat == d.filter;
    final sorted = d.todo.where((x) => x.sorted && vis(x)).toList();
    final unsorted = d.todo.where((x) => !x.sorted).toList();
    final rows = [
      ...sorted.map((x) => x.id),
      AppController.divider,
      ...unsorted.map((x) => x.id),
    ];
    final byId = {for (final x in d.todo) x.id: x};
    return [
      if (widget.slot == AddPosition.top) _slot(),
      if (d.todo.isEmpty && widget.slot == null)
        SliverToBoxAdapter(
          child: _Hint(
            icon: PhosphorIconsBold.sparkle,
            text:
                'Nothing to do yet.\nTap + to type a to-do, or the record button below it to say it.',
          ),
        ),
      SliverReorderableList(
        itemCount: rows.length,
        onReorderStart: (_) {
          Fx.play(Sfx.dragLift);
          setState(() => _dragging = true);
        },
        onReorderEnd: (_) => setState(() => _dragging = false),
        onReorder: (a, b) {
          Fx.play(Sfx.dragDrop);
          ref.read(appProvider.notifier).reorderTodo(rows, a, b);
        },
        proxyDecorator: _proxy,
        itemBuilder: (context, i) {
          final id = rows[i];
          if (id == AppController.divider) {
            return KeyedSubtree(
              key: const ValueKey(AppController.divider),
              child: _EndLine(active: _dragging, color: t.endLine),
            );
          }
          final task = byId[id]!;
          return KeyedSubtree(
            key: ValueKey(id),
            child: _DelayedDrag(
              index: i,
              enabled:
                  !d.processing.contains(id) &&
                  !d.leaving.containsKey(id) &&
                  !d.deleting.contains(id),
              child: _Rise(
                index: i,
                anim: _enter,
                child: _card(d, task, CardKind.todo, now),
              ),
            ),
          );
        },
      ),
      if (widget.slot == AddPosition.bottom) _slot(),
    ];
  }

  Widget _card(AppData d, Task task, CardKind kind, DateTime now) {
    final cb = widget.callbacks;
    final editing = widget.editingId == task.id;
    return TaskCard(
      task: task,
      kind: kind,
      now: now,
      processing: d.processing.contains(task.id),
      revealing: d.revealing.contains(task.id),
      deleting: d.deleting.contains(task.id),
      leaving: d.leaving.containsKey(task.id),
      hidden: editing,
      link: editing ? widget.editLink : null,
      onRing: kind == CardKind.upcoming ? null : () => cb.onRing(task, kind),
      onTap: (c) => cb.onEdit(task, kind, c),
      onSwipe: kind == CardKind.todo ? (f) => cb.onSwipe(task, f) : null,
      onLeft: () => ref.read(appProvider.notifier).finishLeave(task.id),
    );
  }

  Widget _upcoming(AppData d, DateTime now, Tokens t) {
    if (d.upcoming.isEmpty) {
      return const SliverToBoxAdapter(
        child: _Hint(
          icon: PhosphorIconsBold.calendarDots,
          text:
              'Nothing planned.\nAdd “tomorrow” or a weekday to a to-do and it waits here.',
        ),
      );
    }
    return SliverList.builder(
      itemCount: d.upcoming.length,
      findChildIndexCallback: (key) {
        final i = d.upcoming.indexWhere(
          (x) => x.id == (key is ValueKey<String> ? key.value : ''),
        );
        return i < 0 ? null : i;
      },
      itemBuilder: (_, i) => KeyedSubtree(
        key: ValueKey(d.upcoming[i].id),
        child: _Rise(
          index: i,
          anim: _enter,
          child: _card(d, d.upcoming[i], CardKind.upcoming, now),
        ),
      ),
    );
  }

  Widget _done(AppData d, DateTime now, Tokens t) {
    if (d.done.isEmpty) {
      return SliverToBoxAdapter(
        child: _EmptyDone(
          onAccomplishments: widget.callbacks.onAccomplishments,
        ),
      );
    }
    return SliverReorderableList(
      itemCount: d.done.length,
      onReorderStart: (_) => Fx.play(Sfx.dragLift),
      onReorder: (a, b) {
        Fx.play(Sfx.dragDrop);
        ref.read(appProvider.notifier).reorderDone(a, b);
      },
      proxyDecorator: _proxy,
      itemBuilder: (_, i) {
        final task = d.done[i];
        return KeyedSubtree(
          key: ValueKey(task.id),
          child: _DelayedDrag(
            index: i,
            child: _Rise(
              index: i,
              anim: _enter,
              child: _card(d, task, CardKind.done, now),
            ),
          ),
        );
      },
    );
  }

  Widget _proxy(Widget child, int index, Animation<double> a) {
    return AnimatedBuilder(
      animation: a,
      builder: (_, c) {
        final v = Curves.easeOut.transform(a.value);
        return Transform.scale(
          scale: 1 + .03 * v,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, .12 * v),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: c,
          ),
        );
      },
      child: child,
    );
  }
}

/// Long-press 400 ms, then drag to reorder.
class _DelayedDrag extends ReorderableDragStartListener {
  const _DelayedDrag({
    required super.child,
    required super.index,
    super.enabled,
  });

  @override
  MultiDragGestureRecognizer createRecognizer() =>
      DelayedMultiDragGestureRecognizer(
        delay: const Duration(milliseconds: 400),
        debugOwner: this,
      );
}

class _EndLine extends StatelessWidget {
  const _EndLine({required this.active, required this.color});
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 12),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 238,
          height: 4,
          decoration: BoxDecoration(
            color: active ? Tokens.blue : color.withValues(alpha: .9),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 24, 96, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: Tokens.muted),
          const SizedBox(height: 10),
          Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: Tokens.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDone extends StatelessWidget {
  const _EmptyDone({required this.onAccomplishments});
  final VoidCallback onAccomplishments;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 12.5,
      height: 15 / 12.5,
      fontWeight: FontWeight.w600,
      color: Tokens.muted,
    );
    final t = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 19, 18, 10),
        decoration: BoxDecoration(
          color: t.dark ? t.card : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Wow, so productive!', style: style),
            const SizedBox(height: 14),
            const Text(
              "Just kidding...\nYou haven't finished anything yet",
              style: style,
            ),
            const SizedBox(height: 14),
            const Text(
              'Your completed to-dos are archived as accomplishments at the end of each day!',
              style: style,
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: onAccomplishments,
              child: Container(
                height: 30,
                padding: const EdgeInsets.only(left: 8, right: 10),
                decoration: BoxDecoration(
                  color: t.dark ? t.panel : const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      PhosphorIconsFill.sealCheck,
                      size: 15,
                      color: Tokens.pink,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Accomplishments',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: Fonts.text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Tokens.pink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotchClipper extends CustomClipper<Path> {
  _NotchClipper(this.depth);
  final double depth;

  @override
  Path getClip(Size size) => Notch.path(size, depth: depth);

  @override
  bool shouldReclip(_NotchClipper old) => true;
}

/// 1.5 pt inner line along the whole shape.
class _PanelLine extends CustomPainter {
  _PanelLine(this.size, this.depth, this.color);
  final Size size;
  final double depth;

  /// Follows the theme (card at 85 %, a faint white on dark themes).
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
      Notch.path(s, depth: depth),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_PanelLine old) =>
      old.size != size || old.depth != depth || old.color != color;
}

/// A row rising into place after a page flip (staggered by [index]).
class _Rise extends StatelessWidget {
  const _Rise({required this.index, required this.anim, required this.child});
  final int index;
  final Animation<double> anim;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = (index.clamp(0, 7)) * .06;
    final a = CurvedAnimation(
      parent: anim,
      curve: Interval(
        start,
        (start + .55).clamp(0.0, 1.0),
        curve: const Cubic(.2, 1.25, .4, 1),
      ),
    );
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (_, child) {
        final v = a.value;
        if (v >= 1) return child!;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - v)),
            child: child,
          ),
        );
      },
    );
  }
}
