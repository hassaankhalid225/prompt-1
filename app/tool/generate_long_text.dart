// Writes the "long text" test language (L10N-03) from the English file. Every
// string becomes 40% longer, accented and bracketed: a clipped string loses its
// closing bracket, and a string that is not in the translation file has none.
//
// Run from /app: dart run tool/generate_long_text.dart
import 'dart:convert';
import 'dart:io';

void main() {
  final arb = jsonDecode(
    File('lib/l10n/app_en.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  final out = StringBuffer('''
// Made by tool/generate_long_text.dart. Do not edit.
import 'package:tapish/features/gallery/presentation/lengthen.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

class LongStrings extends StringsEn {
''');
  for (final key in arb.keys.where((k) => !k.startsWith('@'))) {
    final about = arb['@$key'] as Map<String, dynamic>;
    final holders = about['placeholders'] as Map<String, dynamic>?;
    if (holders == null) {
      out.writeln('@override String get $key => lengthen(super.$key);');
      continue;
    }
    final params = [
      for (final e in holders.entries)
        '${(e.value as Map<String, dynamic>)['type']} ${e.key}',
    ].join(', ');
    out.writeln(
      '@override String $key($params) => '
      'lengthen(super.$key(${holders.keys.join(', ')}));',
    );
  }
  out.writeln('}');
  const path = 'lib/features/gallery/presentation/long_strings.g.dart';
  File(path).writeAsStringSync(out.toString());
  final done = Process.runSync('dart', ['format', path]);
  if (done.exitCode != 0) throw StateError('${done.stderr}');
}
