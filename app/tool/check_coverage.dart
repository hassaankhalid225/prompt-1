// Fails when tests run less than 80% of the lines of the domain, data and
// format code, without generated files. Run after: flutter test --coverage
import 'dart:io';

void main() {
  var found = 0;
  var hit = 0;
  var counted = false;
  for (final line in File('coverage/lcov.info').readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      counted =
          RegExp('/(domain|data|format)/').hasMatch(line) &&
          !line.endsWith('.g.dart');
    } else if (counted && line.startsWith('DA:')) {
      found++;
      if (!line.endsWith(',0')) hit++;
    }
  }
  final percent = found == 0 ? 0 : hit * 100 / found;
  stdout.writeln('$hit of $found lines, ${percent.round()}%');
  if (percent < 80) exitCode = 1;
}
