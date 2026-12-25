import 'dart:js_interop';

import 'package:web/web.dart';

/// A mark of the program that the web server gives out now. It changes with
/// each deployment. Null when the server gives none or cannot be reached.
Future<String?> servedVersion() async {
  try {
    final answer = await window
        .fetch(
          'main.dart.js'.toJS,
          RequestInit(method: 'HEAD', cache: 'no-store'),
        )
        .toDart;
    if (!answer.ok) return null;
    return answer.headers.get('etag') ?? answer.headers.get('last-modified');
  } on Object {
    return null;
  }
}

void reloadPage() => window.location.reload();
