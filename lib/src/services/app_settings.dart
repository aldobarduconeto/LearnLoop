import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart' as legacy;
import 'preferences_store.dart';
import 'app_store.dart';

/// Preferences and progress share the SharedPreferencesAsync repository.
class AppSettings {
  AppSettings._(this._store, this._values);
  final PreferencesStore _store;
  Map<String, Object?> _values;
  Future<void> _writes = Future.value();
  static Future<AppSettings>? _instance;
  static Future<void> initialize(
    PreferencesStore db, {
    bool migrateLegacy = false,
  }) async {
    _instance = open(db, migrateLegacy: migrateLegacy);
    await _instance;
  }

  static Future<AppSettings> getInstance() => _instance ??= _load();
  static Future<AppSettings> _load() async {
    try {
      return await open(await AppStore.instance.records, migrateLegacy: true);
    } catch (_) {
      _instance = null;
      rethrow;
    }
  }

  static Future<AppSettings> open(
    PreferencesStore db, {
    bool migrateLegacy = false,
  }) async {
    if (migrateLegacy) {
      final migrated = await db.query(
        'settings',
        where: 'key = ?',
        whereArgs: ['preferences-migrated-v1'],
      );
      if (migrated.isEmpty) {
        final old = await legacy.SharedPreferences.getInstance();
        final keys = old.getKeys().where(
          (key) =>
              key.startsWith('appearance_') ||
              key.startsWith('lan_sync_') ||
              const {
                'default_language',
                'learning_progress_v1',
                'study_category_catalog_v1',
                'study_reminder_v1',
              }.contains(key),
        );
        await db.transaction((tx) async {
          for (final key in keys) {
            await tx.insert('settings', {
              'key': 'preference:$key',
              'value': jsonEncode(old.get(key)),
            }, conflictAlgorithm: 'ignore');
          }
          await tx.insert('settings', {
            'key': 'preferences-migrated-v1',
            'value': 'true',
          });
        });
      }
    }
    final rows = await db.query(
      'settings',
      where: 'key LIKE ?',
      whereArgs: ['preference:%'],
    );
    const obsoleteKey = 'preference:youtube_api_key';
    if (rows.any((row) => row['key'] == obsoleteKey)) {
      await db.delete('settings', where: 'key = ?', whereArgs: [obsoleteKey]);
    }
    return AppSettings._(db, {
      for (final row in rows)
        if (row['key'] != obsoleteKey)
          (row['key'] as String).substring('preference:'.length): jsonDecode(
            row['value'] as String,
          ),
    });
  }

  static Future<String?> getDefaultLanguage() async =>
      (await getInstance()).getString('default_language') ?? 'Português';
  static Future<void> setDefaultLanguage(String language) async {
    await (await getInstance()).setString('default_language', language);
  }

  String? getString(String key) => _values[key] as String?;
  bool? getBool(String key) => _values[key] as bool?;
  double? getDouble(String key) => (_values[key] as num?)?.toDouble();
  Future<bool> setString(String key, String value) => _set(key, value);
  Future<bool> setBool(String key, bool value) => _set(key, value);
  Future<bool> setDouble(String key, double value) => _set(key, value);
  Future<bool> remove(String key) => _set(key, null);
  Future<bool> _set(String key, Object? value) {
    final result = _writes.then((_) async {
      if (_values[key] == value) return true;
      if (value == null) {
        await _store.delete(
          'settings',
          where: 'key = ?',
          whereArgs: ['preference:$key'],
        );
      } else {
        await _store.insert('settings', {
          'key': 'preference:$key',
          'value': jsonEncode(value),
        }, conflictAlgorithm: 'replace');
      }
      if (value == null) {
        _values.remove(key);
      } else {
        _values[key] = value;
      }
      return true;
    });
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }
}
