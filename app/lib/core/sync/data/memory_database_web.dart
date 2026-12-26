import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

/// Reads the same file of the app as the browser's stored database does.
QueryExecutor memoryDatabase() => LazyDatabase(() async {
  final sqlite = await WasmSqlite3.loadFromUrl(Uri.parse('/sqlite3.wasm'));
  sqlite.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
  return WasmDatabase.inMemory(sqlite);
});
