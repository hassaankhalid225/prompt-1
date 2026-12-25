import 'package:flutter/foundation.dart';

/// Where a crash or an unexpected error goes.
///
/// Privacy rule: a report carries the kind of error and the place in the code,
/// never the error's own text, because that text can hold a client's words.
abstract interface class ErrorReporter {
  void report(Object error, StackTrace? stack, {String? place});
}

/// Writes to the debug console and keeps nothing. Demo Mode always uses it.
class LocalErrorReporter implements ErrorReporter {
  const LocalErrorReporter();

  @override
  void report(Object error, StackTrace? stack, {String? place}) {
    if (kDebugMode) {
      debugPrint('Error ${error.runtimeType} at ${place ?? 'unknown'}\n$stack');
    }
  }
}
