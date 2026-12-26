import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:paper/paper.dart';

@JS('printPaper')
external set _printPaper(JSFunction function);

PaperPrinter? _printer;

/// For the server: `printPaper(json, regularFont, boldFont)` answers with the
/// bytes of the PDF. Built with tool/build_server.sh.
void main() =>
    _printPaper = ((String json, JSUint8Array regular, JSUint8Array bold) {
      ByteData data(JSUint8Array bytes) => ByteData.sublistView(bytes.toDart);
      final printer = _printer ??= PaperPrinter(
        regular: data(regular),
        bold: data(bold),
      );
      final job = jsonDecode(json) as Map<String, Object?>;
      return printer
          .print(
            job['paper']! as Map<String, Object?>,
            record: job['record'] as Map<String, Object?>?,
          )
          .then((bytes) => bytes.toJS)
          .toJS;
    }).toJS;
