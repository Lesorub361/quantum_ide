import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as sqflite_ffi;

void initDesktopSqlite() {
  sqflite_ffi.sqfliteFfiInit();
  sqflite_ffi.databaseFactory = sqflite_ffi.databaseFactoryFfi;
}

/// Opens a SQLite database at [path] using the active platform databaseFactory
/// (Android native sqflite or desktop FFI).
Future<sqflite.Database> openSqliteDatabase(
  String path, {
  bool readOnly = false,
}) {
  return sqflite.databaseFactory.openDatabase(
    path,
    options: sqflite.OpenDatabaseOptions(readOnly: readOnly),
  );
}
