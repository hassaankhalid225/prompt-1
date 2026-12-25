import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/app.dart';
import 'package:tapish/core/errors/error_reporter.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  const ErrorReporter reporter = LocalErrorReporter();
  final flutterHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    if (kDebugMode) flutterHandler?.call(details);
    reporter.report(details.exception, details.stack, place: details.library);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    reporter.report(error, stack);
    return true;
  };
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Fraunces', 'SchibstedGrotesk']) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$font-OFL.txt'));
    }
  });
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      // A failed read is shown with a "Try again" button, not retried in the
      // background.
      retry: (_, _) => null,
      overrides: [preferencesProvider.overrideWithValue(preferences)],
      child: const TapishApp(),
    ),
  );
}
