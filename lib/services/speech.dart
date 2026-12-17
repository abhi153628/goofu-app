import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum VoiceStart { listening, denied, unavailable }

const _phrases = [
  'today',
  'tonight',
  'tomorrow',
  'day after tomorrow',
  'next week',
  'this weekend',
  'a.m.',
  'p.m.',
  'noon',
  'midnight',
  'remind me to',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Wraps speech_to_text: start, live level (0..1), stop → final text.
class Voice {
  final _stt = SpeechToText();
  bool _init = false;
  String _text = '';
  bool _error = false;
  Completer<String>? _final;
  double _lo = double.infinity, _hi = -double.infinity;

  /// Live input level, 0..1, for the waveform.
  final level = ValueNotifier<double>(0.12);

  /// Fires when recognition stops on its own (long pause, time limit).
  VoidCallback? onAutoStop;

  bool get isListening => _stt.isListening;

  Future<VoiceStart> start(String localeId) async {
    _text = '';
    _error = false;
    _lo = double.infinity;
    _hi = -double.infinity;
    try {
      if (!_init) {
        _init = await _stt.initialize(onError: _onError, onStatus: _onStatus);
        if (!_init) {
          final allowed = await _stt.hasPermission;
          return allowed ? VoiceStart.unavailable : VoiceStart.denied;
        }
      }
      if (!_stt.isAvailable) return VoiceStart.unavailable;
      final locales = await _stt.locales();
      final wanted = localeId.replaceAll('-', '_').toLowerCase();
      final match =
          locales
              .where(
                (l) => l.localeId.replaceAll('-', '_').toLowerCase() == wanted,
              )
              .firstOrNull ??
          locales
              .where(
                (l) => l.localeId.toLowerCase().startsWith(
                  wanted.split('_').first,
                ),
              )
              .firstOrNull;
      await _stt.listen(
        onResult: _onResult,
        onSoundLevelChange: _onLevel,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          // Punctuation gives the parser sentence breaks between to-dos;
          // the phrases bias recognition toward date and time words.
          autoPunctuation: true,
          contextualPhrases: _phrases,
          listenFor: const Duration(seconds: 90),
          pauseFor: const Duration(seconds: 8),
          localeId: match?.localeId,
        ),
      );
      return VoiceStart.listening;
    } catch (e) {
      debugPrint('speech start failed: $e');
      return VoiceStart.unavailable;
    }
  }

  /// Stops listening and returns the recognised text ('' if nothing).
  Future<String> stop() async {
    final c = _final = Completer<String>();
    try {
      await _stt.stop();
    } catch (_) {}
    // The final result arrives shortly after stop.
    return c.future.timeout(
      const Duration(milliseconds: 1600),
      onTimeout: () => _text,
    );
  }

  Future<void> cancel() async {
    try {
      await _stt.cancel();
    } catch (_) {}
  }

  bool get hadError => _error;

  void _onResult(SpeechRecognitionResult r) {
    _text = r.recognizedWords;
    if (r.finalResult) {
      final c = _final;
      if (c != null && !c.isCompleted) c.complete(_text);
    }
  }

  void _onError(SpeechRecognitionError e) {
    if (e.errorMsg != 'error_no_match' &&
        e.errorMsg != 'error_speech_timeout') {
      _error = true;
    }
    final c = _final;
    if (c != null && !c.isCompleted) c.complete(_text);
    if (_final == null) onAutoStop?.call();
  }

  void _onStatus(String s) {
    if ((s == SpeechToText.doneStatus ||
            s == SpeechToText.notListeningStatus) &&
        _final == null) {
      onAutoStop?.call();
    }
  }

  void _onLevel(double db) {
    // iOS reports dB, Android an rms value; normalise to what we have seen.
    _lo = math.min(_lo, db);
    _hi = math.max(_hi, db);
    final span = math.max(8.0, _hi - _lo);
    level.value = (0.1 + 0.9 * ((db - _lo) / span)).clamp(0.1, 1.0);
  }

  /// Ready for the next recording.
  void reset() {
    _final = null;
  }
}
