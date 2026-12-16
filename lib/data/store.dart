import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Tiny key → JSON store. All data stays on the device.
abstract class AppStore {
  Object? read(String key);
  void write(String key, Object? value);
  Future<void> clear();
}

class HiveStore implements AppStore {
  HiveStore._(this._box);
  final Box<String> _box;

  static Future<HiveStore> open() async {
    await Hive.initFlutter();
    return HiveStore._(await Hive.openBox<String>('app'));
  }

  @override
  Object? read(String key) {
    final raw = _box.get(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  void write(String key, Object? value) => _box.put(key, jsonEncode(value));

  @override
  Future<void> clear() => _box.clear();
}

class MemoryStore implements AppStore {
  final Map<String, String> _data = {};

  @override
  Object? read(String key) =>
      _data[key] == null ? null : jsonDecode(_data[key]!);

  @override
  void write(String key, Object? value) => _data[key] = jsonEncode(value);

  @override
  Future<void> clear() async => _data.clear();
}
