import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/brand.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// WEL-01.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final withAccounts = ref.watch(authServiceProvider) != null;
    final online = ref.watch(onlineProvider).value ?? true;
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
                  const SizedBox(height: TapishSpace.s2),
                  Text(
                    s.welcomeHeading,
                    style: TapishType.titleSm.copyWith(color: c.ink),
                  ),
                  const SizedBox(height: TapishSpace.s2),
                  for (final line in [s.welcomeLine1, s.welcomeLine2])
                    Text(line, style: TapishType.body.copyWith(color: c.ink2)),
                  const SizedBox(height: TapishSpace.s8),
                  if (withAccounts && !online) ...[
                    TapishBanner(
                      title: s.welcomeOffline,
                      kind: BannerKind.offline,
                    ),
                    const SizedBox(height: TapishSpace.s4),
                  ],
                  TapishButton(
                    label: s.trySample,
                    large: true,
                    expand: true,
                    onPressed: () => context.go(Routes.today),
                  ),
                  const SizedBox(height: TapishSpace.s2),
                  Text(
                    s.tryDemoLine,
                    style: TapishType.bodySm.copyWith(color: c.ink3),
                  ),
                  const SizedBox(height: TapishSpace.s5),
                  if (withAccounts) ...[
                    OnlineButton(
                      label: s.createFree,
                      kind: ButtonKind.secondary,
                      onPressed: () => context.go(Routes.createAccount),
                    ),
                    const SizedBox(height: TapishSpace.s2),
                    Text(
                      s.createFreeLine,
                      style: TapishType.bodySm.copyWith(color: c.ink3),
                    ),
                    AuthLinks({
                      s.signIn: online ? () => context.go(Routes.signIn) : null,
                    }),
                  ] else
                    Text(
                      s.welcomeNoBackend,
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
