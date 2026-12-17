import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../services/notifications.dart';
import '../core/haptics.dart';
import '../state/app_controller.dart';
import 'home/home_screen.dart';
import 'theme/tokens.dart';

class TodoApp extends ConsumerStatefulWidget {
  const TodoApp({super.key});

  @override
  ConsumerState<TodoApp> createState() => _TodoAppState();
}

class _TodoAppState extends ConsumerState<TodoApp> {
  @override
  void initState() {
    super.initState();
    // Side effects of settings: sounds and the daily nudges.
    ref.listenManual(appProvider.select((d) => d.settings), (prev, next) {
      Haptics.enabled = next.haptics;
      if (prev == null ||
          prev.morning != next.morning ||
          prev.night != next.night ||
          prev.morningMinutes != next.morningMinutes ||
          prev.nightMinutes != next.nightMinutes) {
        Nudges.schedule(next);
      }
    }, fireImmediately: true);
    // Reminders for dated to-dos (debounced: lists change often).
    ref.listenManual(
      appProvider.select(
        (d) => (d.todo, d.upcoming, d.settings.morningMinutes),
      ),
      (_, next) {
        _remind?.cancel();
        _remind = Timer(const Duration(seconds: 2), () {
          final d = ref.read(appProvider);
          Nudges.syncTasks([...d.todo, ...d.upcoming], d.settings);
        });
      },
      fireImmediately: true,
    );
  }

  Timer? _remind;

  @override
  void dispose() {
    _remind?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = ref
        .watch(appProvider.select((d) => d.settings.theme))
        .clamp(0, themes.length - 1);
    final tokens = themes[index].tokens;

    return TweenAnimationBuilder<Tokens>(
      tween: _TokensTween(end: tokens),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, t, _) {
        return AppTheme(
          tokens: t,
          child: MaterialApp(
            title: appName,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: t.dark ? Brightness.dark : Brightness.light,
              fontFamily: Fonts.text,
              scaffoldBackgroundColor: t.bg,
              textSelectionTheme: TextSelectionThemeData(
                cursorColor: Tokens.blue,
                selectionColor: Tokens.blue.withValues(alpha: .25),
                selectionHandleColor: Tokens.blue,
              ),
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
            ),
            builder: (context, child) {
              // Dense, fixed layout: let text grow, but not past the point where rows overflow.
              return MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: BackdropGroup(
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: t.text),
                    child: child!,
                  ),
                ),
              );
            },
            home: const _Root(),
          ),
        );
      },
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Material(
      color: t.bg,
      child: LayoutBuilder(
        builder: (context, c) {
          // Phones use the full width. On tablets the app keeps a phone-sized column.
          const maxW = 500.0;
          if (c.maxWidth <= maxW) return const HomeScreen();
          return ColoredBox(
            color: const Color(0xFF000000),
            child: Center(
              child: SizedBox(
                width: maxW,
                child: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(size: Size(maxW, c.maxHeight)),
                  child: const HomeScreen(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TokensTween extends Tween<Tokens> {
  _TokensTween({super.end});

  @override
  Tokens lerp(double t) => Tokens.lerp(begin ?? end!, end!, t);
}
