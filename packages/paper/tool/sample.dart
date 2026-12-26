import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:paper/paper.dart';

/// `dart run tool/sample.dart paper.json out.pdf`, to look at a paper.
Future<void> main(List<String> args) async {
  ByteData font(String name) => ByteData.sublistView(
    File('../../app/assets/fonts/NotoSans-$name.ttf').readAsBytesSync(),
  );
  final job = jsonDecode(File(args[0]).readAsStringSync()) as Json;
  final printer = PaperPrinter(regular: font('Regular'), bold: font('Bold'));
  File(args[1]).writeAsBytesSync(
    await printer.print(job['paper']! as Json, record: job['record'] as Json?),
  );
}
