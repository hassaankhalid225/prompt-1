import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/platform/shared_text.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/alerts/data/my_alerts.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/shell/presentation/focus_in_view.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Goes where a pressed notification points to.
final pressedPushProvider = StreamProvider<String>(
  (ref) => ref.watch(devicePushProvider).opened,
);

class TapishApp extends ConsumerWidget {
  const TapishApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(pressedPushProvider, (_, pressed) {
      if (pressed.value case final path?) ref.read(routerProvider).go(path);
    });
    ref.listen(sharedTextProvider, (_, shared) {
      if (shared.value case final text?) {
        ref
            .read(routerProvider)
            .go(
              '${Uri(path: Routes.pasteLead, queryParameters: {'text': text})}',
            );
      }
    });
    return MaterialApp.router(
      onGenerateTitle: (context) => Strings.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: TapishTheme.paper,
      darkTheme: TapishTheme.coal,
      themeMode: ref.watch(demoSettingsProvider.select((s) => s.theme)),
      builder: (context, child) => FocusInView(
        child: FormatsScope(
          formats: ref.watch(myFormatsProvider),
          child: child!,
        ),
      ),
      routerConfig: ref.watch(routerProvider),
      localizationsDelegates: Strings.localizationsDelegates,
      supportedLocales: Strings.supportedLocales,
    );
  }
}
