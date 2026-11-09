import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app_data_paths.dart';
import 'preferences_store.dart';

/// SQLite is read only here, solely for upgrading existing installations.
class LegacyDataMigration {
  static Future<void> removeFiles({List<Directory>? locations}) async {
    final directories =
        locations ??
        [
          await AppDataPaths.directory,
          await getApplicationDocumentsDirectory(),
        ];
    for (final directory in directories) {
      // Exact legacy filenames only; never delete directories recursively.
      for (final suffix in ['', '-wal', '-shm', '-journal', '.migrating']) {
        final file = File(p.join(directory.path, 'learnloop.db$suffix'));
        if (await file.exists()) await file.delete();
      }
    }
  }

  static Future<Map<String, List<Map<String, Object?>>>> read({
    List<Directory>? locations,
  }) async {
    final directories =
        locations ??
        [
          await AppDataPaths.directory,
          await getApplicationDocumentsDirectory(),
        ];
    for (final directory in directories) {
      final path = p.join(directory.path, 'learnloop.db');
      if (!await File(path).exists()) continue;
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      }
      final database = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(readOnly: true),
      );
      try {
        final tables = (await database.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        )).map((r) => r['name']).toSet();
        return {
          for (final table in PreferencesStore.schema.keys)
            if (tables.contains(table)) table: await database.query(table),
        };
      } finally {
        await database.close();
      }
    }
    return {};
  }
}
