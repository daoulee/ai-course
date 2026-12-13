import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class NotificationIdStore {
  final SharedPreferences _prefs;
  final String? accountUid;

  static const String _globalCounterKey = 'noti_global_max_id';
  static const String _accountPrefix = 'noti_map_';
  static const String _slotSuffix = '_slot_';

  static Future<void>? _lock;

  String get _mappingPrefix => '${_accountPrefix}${accountUid ?? 'default'}';

  NotificationIdStore(this._prefs, {this.accountUid});

  Future<T> _withLock<T>(Future<T> Function() action) async {
    while (_lock != null) {
      await _lock;
    }
    final completer = Completer<void>();
    _lock = completer.future;
    try {
      return await action();
    } finally {
      _lock = null;
      completer.complete();
    }
  }

  Future<int?> getAdditionalNotificationId(String lessonId, int slot) async {
    if (slot < 1 || slot > 3) return null;
    final key = '${lessonId}${_slotSuffix}$slot';
    return _withLock(() async => (await _getAllMappings())[key]);
  }

  Future<int?> getNotificationId(String lessonId) async => _withLock(() async => (await _getAllMappings())[lessonId]);

  Future<int> getOrCreateNotificationId(String lessonId) async {
    return _withLock(() async {
      final Map<String, int> myMapping = await _getAllMappings();

      if (myMapping.containsKey(lessonId)) {
        return myMapping[lessonId]!;
      }

      int currentGlobalMax = _prefs.getInt(_globalCounterKey) ?? 0;

      for (final key in _prefs.getKeys().where((k) => k.startsWith(_accountPrefix))) {
        final encoded = _prefs.getString(key);
        if (encoded == null) continue;
        final decoded = json.decode(encoded);
        if (decoded is! Map) throw const FormatException('Invalid notification mapping');
        for (final value in decoded.values) {
          if (value is! int || value < 1) throw const FormatException('Invalid notification ID');
          if (value > currentGlobalMax) currentGlobalMax = value;
        }
      }

      int maxInMyMapping = 0;
      if (myMapping.isNotEmpty) {
        maxInMyMapping = myMapping.values.reduce((a, b) => a > b ? a : b);
      }

      if (currentGlobalMax < maxInMyMapping) {
        currentGlobalMax = maxInMyMapping;
        await _prefs.setInt(_globalCounterKey, currentGlobalMax);
      }

      int newId = currentGlobalMax + 1;
      myMapping[lessonId] = newId;
      await _saveAllMappings(myMapping);
      await _prefs.setInt(_globalCounterKey, newId);

      return newId;
    });
  }

  Future<int> getOrCreateAdditionalNotificationId(String lessonId, int slot) async {
    if (slot < 1 || slot > 3) throw ArgumentError('Slot must be between 1 and 3');
    final key = '${lessonId}${_slotSuffix}$slot';

    return _withLock(() async {
      final Map<String, int> myMapping = await _getAllMappings();

      if (myMapping.containsKey(key)) {
        return myMapping[key]!;
      }

      int currentGlobalMax = _prefs.getInt(_globalCounterKey) ?? 0;
      for (final key_ in _prefs.getKeys().where((k) => k.startsWith(_accountPrefix))) {
        final encoded = _prefs.getString(key_);
        if (encoded == null) continue;
        final decoded = json.decode(encoded);
        if (decoded is! Map) throw const FormatException('Invalid notification mapping');
        for (final value in decoded.values) {
          if (value is! int || value < 1) throw const FormatException('Invalid notification ID');
          if (value > currentGlobalMax) currentGlobalMax = value;
        }
      }

      int newId = currentGlobalMax + 1;
      myMapping[key] = newId;
      await _saveAllMappings(myMapping);
      await _prefs.setInt(_globalCounterKey, newId);

      return newId;
    });
  }

  Future<void> removeNotificationIdMapping(String lessonId) async {
    await _withLock(() async {
      final Map<String, int> mapping = await _getAllMappings();
      bool changed = false;

      if (mapping.containsKey(lessonId)) {
        mapping.remove(lessonId);
        changed = true;
      }

      for (int i = 1; i <= 3; i++) {
        final slotKey = '${lessonId}${_slotSuffix}$i';
        if (mapping.containsKey(slotKey)) {
          mapping.remove(slotKey);
          changed = true;
        }
      }

      if (changed) {
        await _saveAllMappings(mapping);
      }
    });
  }

  Future<Map<String, int>> _getAllMappings() async {
    final String? encoded = _prefs.getString(_mappingPrefix);
    if (encoded == null) return {};
    try {
      final Map<String, dynamic> decoded = json.decode(encoded);
      return decoded.map((key, value) => MapEntry(key, value as int));
    } catch (e) {
      return {};
    }
  }

  Future<void> _saveAllMappings(Map<String, int> mapping) async {
    final String encoded = json.encode(mapping);
    await _prefs.setString(_mappingPrefix, encoded);
  }
}

