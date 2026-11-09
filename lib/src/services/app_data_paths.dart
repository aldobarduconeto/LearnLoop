import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Platform-owned application support folder; never the working directory.
class AppDataPaths {
  static Future<Directory>? _directory;
  static Future<Directory> get directory => _directory ??= _createDirectory();
  static Future<Directory> _createDirectory() async {
    try {
      return await (await getApplicationSupportDirectory()).create(
        recursive: true,
      );
    } catch (_) {
      _directory = null;
      rethrow;
    }
  }
}
