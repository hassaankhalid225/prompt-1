import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Hands a file to the person: a phone asks where it should go.
Future<void> saveFile(String name, Uint8List bytes, String type) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: type)],
      fileNameOverrides: [name],
    ),
  );
}
