import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

class TapishApp extends ConsumerWidget {
  const TapishApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    onGenerateTitle: (context) => Strings.of(context).appName,
    debugShowCheckedModeBanner: false,
    theme: TapishTheme.paper,
    darkTheme: TapishTheme.coal,
    themeMode: ref.watch(demoSettingsProvider.select((s) => s.theme)),
    builder: (context, child) =>
        FormatsScope(formats: ref.watch(myFormatsProvider), child: child!),
    routerConfig: ref.watch(routerProvider),
    localizationsDelegates: Strings.localizationsDelegates,
    supportedLocales: Strings.supportedLocales,
  );
}
