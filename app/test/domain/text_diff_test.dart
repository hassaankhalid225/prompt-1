import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/text_diff.dart';

void main() {
  String marked(List<TextPart> parts) =>
      parts.map((part) => part.changed ? '[${part.text}]' : part.text).join();

  (String, String) compare(String a, String b) {
    final (before, after) = compareTexts(a, b);
    return (marked(before), marked(after));
  }

  test('marks what each text has alone', () {
    expect(
      compare('Call Rosa on Monday at ten', 'Call Rosa on Friday at ten'),
      ('Call Rosa on [Monday ]at ten', 'Call Rosa on [Friday ]at ten'),
    );
    expect(compare('one two three', 'one three'), (
      'one [two ]three',
      'one three',
    ));
    expect(compare('', 'new'), ('', '[new]'));
    expect(compare('same', 'same'), ('same', 'same'));
    expect(compare('a b c d', 'x b y d'), ('[a ]b [c ]d', '[x ]b [y ]d'));
  });

  test('a very long change is marked as a whole and quickly', () {
    final a = 'start ${List.generate(5000, (i) => 'a$i').join(' ')} end';
    final b = 'start ${List.generate(5000, (i) => 'b$i').join(' ')} end';
    final (before, after) = compareTexts(a, b);
    expect(before, hasLength(3));
    expect(after.map((part) => part.changed), [false, true, false]);
  });
}
