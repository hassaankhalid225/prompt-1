/// A database that is gone when the app closes.
library;

export 'memory_database_native.dart'
    if (dart.library.js_interop) 'memory_database_web.dart';
