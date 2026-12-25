import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

void main() {
  for (final (name, c) in [
    ('Paper', TapishColors.paper),
    ('Coal', TapishColors.coal),
  ]) {
    test('$name: text reaches 4.5 to 1 and lines 3 to 1', () {
      for (final ground in [c.bg, c.bg2, c.surfaceRaised]) {
        for (final text in [
          c.ink, c.ink2, c.ink3, c.crimson, //
          for (final b in HeatBand.values) b.text(c),
        ]) {
          expect(_contrast(text, ground), greaterThanOrEqualTo(4.5));
        }
        for (final line in [
          c.ruleStrong, c.focus, //
          for (final b in HeatBand.values) b.line(c),
        ]) {
          expect(_contrast(line, ground), greaterThanOrEqualTo(3));
        }
      }
      for (final (text, fill) in [
        (c.onAction, c.action),
        (c.onAction, c.actionHover),
        (c.onAction, c.actionPressed),
        (c.onCrimson, c.crimsonFill),
        (c.onCrimson, c.crimsonFillHover),
        (c.onCrimson, c.crimsonFillPressed),
        (c.onInk, c.ink),
        (c.onInverse, c.inverse),
        (c.crimson, c.crimsonWash),
      ]) {
        expect(_contrast(text, fill), greaterThanOrEqualTo(4.5));
      }
    });
  }

  test('only the shared formats write dates and numbers', () {
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.contains('/l10n/gen/')) continue;
      final text = f.readAsStringSync();
      expect(
        RegExp('NumberFormat|DateFormat|toStringAsFixed').hasMatch(text),
        isFalse,
        reason: f.path,
      );
    }
  });

  test('every string in the translation file is used', () {
    final keys = (jsonDecode(
      File('lib/l10n/app_en.arb').readAsStringSync(),
    ) as Map<String, dynamic>).keys.where((k) => !k.startsWith('@'));
    final code = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.contains('/l10n/') &&
            !f.path.endsWith('.g.dart'))
          f.readAsStringSync(),
    ].join();
    for (final key in keys) {
      expect(code, contains('.$key'), reason: key);
    }
  });

  test('screens take their words from the translation file', () {
    final literal = RegExp(r'''\bText\(\s*['"][A-Za-z]''');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.contains('/gallery/')) continue;
      expect(literal.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });
}
