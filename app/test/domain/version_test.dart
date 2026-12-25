import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/platform/app_version.dart';

void main() {
  test('the version on screen is the one of the app', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('\nversion: $appVersion+'),
    );
  });
}
