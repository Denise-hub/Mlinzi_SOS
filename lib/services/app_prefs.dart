import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Small key-value file for UI preferences and in-flight emergency state.
/// It is separate from SQLite so it can be read before the database opens.
class AppPrefs {
  AppPrefs._();

  static Map<String, Object?> _cache = {};
  static bool _loaded = false;

  static Future<File?> _file() async {
    try {
      final dir = await getApplicationSupportDirectory();
      return File('${dir.path}${Platform.pathSeparator}mlinzi_prefs.json');
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, Object?>> load() async {
    if (_loaded) return _cache;
    _loaded = true;
    try {
      final file = await _file();
      if (file != null && await file.exists()) {
        final raw = jsonDecode(await file.readAsString());
        if (raw is Map) _cache = raw.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (error) {
      debugPrint('Prefs unreadable: $error');
    }
    return _cache;
  }

  /// Re-reads the file (another engine, such as the background SOS worker,
  /// may have written it while the app was closed).
  static Future<Map<String, Object?>> reload() {
    _loaded = false;
    return load();
  }

  static Object? get(String key) => _cache[key];

  static Future<void> set(String key, Object? value) async {
    if (value == null) {
      _cache.remove(key);
    } else {
      _cache[key] = value;
    }
    try {
      final file = await _file();
      if (file == null) return;
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(_cache));
    } catch (error) {
      debugPrint('Prefs not saved: $error');
    }
  }

  /// For tests: start from an empty store without touching disk.
  @visibleForTesting
  static void resetForTest([Map<String, Object?> values = const {}]) {
    _cache = Map.of(values);
    _loaded = true;
  }
}
