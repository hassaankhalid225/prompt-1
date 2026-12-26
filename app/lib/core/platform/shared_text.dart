import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _channel = MethodChannel('tapish/share');

/// Texts that other apps share with this one. Android hands them over here; an
/// installed web app gets them in the address of the page for a pasted lead.
/// iOS needs an extension of its own, which this project does not have yet.
final sharedTextProvider = StreamProvider<String>((ref) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return const Stream.empty();
  }
  final texts = StreamController<String>();
  Future<void> take() async {
    try {
      final text = await _channel.invokeMethod<String>('take');
      if (text != null && !texts.isClosed) texts.add(text);
    } on MissingPluginException {
      // A test has no phone behind it.
    }
  }

  _channel.setMethodCallHandler((_) => take());
  ref.onDispose(() {
    _channel.setMethodCallHandler(null);
    unawaited(texts.close());
  });
  unawaited(take());
  return texts.stream;
});

/// The words in the address that a shared text opens. Apps put a link in any
/// of the three, and some twice.
String? sharedWords(Map<String, String> query) {
  final parts = <String>[];
  for (final name in ['title', 'text', 'url']) {
    final part = query[name]?.trim() ?? '';
    if (part.isNotEmpty && !parts.any((p) => p.contains(part))) parts.add(part);
  }
  return parts.isEmpty ? null : parts.join('\n');
}
