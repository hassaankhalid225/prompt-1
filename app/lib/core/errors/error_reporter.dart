import 'dart:async';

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

/// Sends the kind and the place of an error to our own server. Each error goes
/// once in a run of the app, and at most [_most] do.
class RemoteErrorReporter implements ErrorReporter {
  RemoteErrorReporter({required this.send, required this.quiet});

  final Future<void> Function(Map<String, String> report) send;

  /// Whether nothing may be sent now.
  final bool Function() quiet;

  static const _most = 20;
  final Set<String> _sent = {};

  /// The screen that is open, without the numbers of records.
  static String screen = '';

  static void at(String path) => screen = path
      .split('/')
      .map((part) => RegExp(r'^[a-z_-]*$').hasMatch(part) ? part : ':id')
      .join('/');

  /// The first place of our own code, or else the first place at all.
  static String? placeIn(StackTrace? stack) {
    final lines = '$stack'.split('\n');
    final own = RegExp(r'(package:tapish/|lib/)([\w/]+\.dart)[: ](\d+)');
    final built = RegExp(r'(main\.dart\.\w+):(\d+):(\d+)');
    for (final line in lines) {
      if (own.firstMatch(line) case final found?) {
        return '${found[2]}:${found[3]}';
      }
    }
    for (final line in lines) {
      if (built.firstMatch(line) case final found?) {
        return '${found[1]}:${found[2]}:${found[3]}';
      }
    }
    return null;
  }

  @override
  void report(Object error, StackTrace? stack, {String? place}) {
    const LocalErrorReporter().report(error, stack, place: place);
    final kind = '${error.runtimeType}';
    final where = placeIn(stack) ?? place ?? 'unknown';
    if (quiet() || _sent.length >= _most || !_sent.add('$kind $where')) return;
    unawaited(
      Future(
        () => send({'kind': kind, 'place': where, 'screen': screen}),
        // A report that does not get through is no error of its own.
      ).then((_) {}, onError: (Object _) {}),
    );
  }
}
