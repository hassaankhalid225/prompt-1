import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart';

/// Hands a file to the person: a browser downloads it.
Future<void> saveFile(String name, Uint8List bytes, String type) async {
  final url = URL.createObjectURL(
    Blob([bytes.toJS].toJS, BlobPropertyBag(type: type)),
  );
  HTMLAnchorElement()
    ..href = url
    ..download = name
    ..click();
  URL.revokeObjectURL(url);
}
