import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/brand.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The first screen. Creating an account and signing in join it in Phase 2.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(TapishSpace.s6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The symbol has empty space at its side; this puts its ink
                  // on the same edge as the words.
                  Transform.translate(
                    offset: const Offset(-TapishSpace.s16 / 8, 0),
                    child: const BrandSymbol(size: TapishSpace.s16),
                  ),
                  const SizedBox(height: TapishSpace.s4),
                  Semantics(
                    header: true,
                    child: Text(
                      s.appName,
                      style: TapishType.display.copyWith(color: c.ink),
                    ),
                  ),
                  Text(
                    s.tagline,
                    style: TapishType.titleSm.copyWith(color: c.ink2),
                  ),
                  const SizedBox(height: TapishSpace.s10),
                  TapishButton(
                    label: s.tryDemo,
                    large: true,
                    expand: true,
                    onPressed: () => context.go(Routes.today),
                  ),
                  const SizedBox(height: TapishSpace.s2),
                  Text(
                    s.tryDemoLine,
                    style: TapishType.bodySm.copyWith(color: c.ink3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
