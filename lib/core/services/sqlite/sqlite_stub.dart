void initDesktopSqlite() {}

Future<dynamic> openSqliteDatabase(
  String path, {
  bool readOnly = false,
}) async {
  throw UnsupportedError('SQLite database access is not available on Web.');
}
