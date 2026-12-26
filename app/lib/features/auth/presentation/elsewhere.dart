import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Buttons for the accounts elsewhere that this project accepts, or nothing.
class ElsewhereButtons extends ConsumerWidget {
  const ElsewhereButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offered = ref.watch(elsewhereProvider).value ?? const {};
    if (offered.isEmpty) return const SizedBox.shrink();
    final s = Strings.of(context);
    final c = context.colors;
    final online = ref.watch(onlineProvider).value ?? true;
    return Padding(
      padding: const EdgeInsets.only(bottom: TapishSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          for (final one in Elsewhere.values.where(offered.contains))
            TapishButton(
              label: switch (one) {
                Elsewhere.google => s.withGoogle,
                Elsewhere.apple => s.withApple,
              },
              mark: switch (one) {
                Elsewhere.google => const _GoogleMark(),
                Elsewhere.apple => TapishIcon(_apple, color: c.ink),
              },
              kind: ButtonKind.secondary,
              large: true,
              expand: true,
              onPressed: online
                  ? () async {
                      try {
                        await ref.read(authServiceProvider)!.openProvider(one);
                      } on AuthFailure catch (failure) {
                        if (context.mounted) {
                          showTapishSnack(
                            context,
                            problemText(s, failure.problem),
                          );
                        }
                      }
                    }
                  : null,
            ),
          Text(
            s.orEmail,
            textAlign: TextAlign.center,
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
        ],
      ),
    );
  }
}

/// Google asks for its own sign in its own four colours on this button.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  static const _parts = [
    (
      Color(0xFF4285F4),
      'M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.920c-.26 1.37-1.04 2.53-2.21 3.31v2.770h3.570c2.080-1.920 3.280-4.740 3.280-8.090z',
    ),
    (
      Color(0xFF34A853),
      'M12 23c2.970 0 5.460-.98 7.280-2.660l-3.570-2.770c-.98.66-2.230 1.060-3.710 1.060-2.860 0-5.290-1.930-6.160-4.530H2.180v2.840C3.990 20.530 7.700 23 12 23z',
    ),
    (
      Color(0xFFFBBC05),
      'M5.840 14.090c-.22-.66-.35-1.360-.35-2.090s.13-1.430.35-2.090V7.070H2.180C1.430 8.550 1 10.220 1 12s.43 3.450 1.180 4.930l2.850-2.220.81-.62z',
    ),
    (
      Color(0xFFEA4335),
      'M12 5.380c1.620 0 3.060.56 4.210 1.640l3.150-3.150C17.450 2.090 14.970 1 12 1 7.700 1 3.990 3.470 2.180 7.070l3.660 2.840c.87-2.600 3.300-4.530 6.160-4.530z',
    ),
  ];

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      for (final (color, path) in _parts)
        TapishIcon(
          TapishIconData('google', 24, [
            TapishIconPath(path, stroke: 0, fill: true),
          ]),
          color: color,
        ),
    ],
  );
}

const _apple = TapishIconData('apple', 24, [
  TapishIconPath(
    'M12.152 6.896c-.948 0-2.415-1.078-3.960-1.040-2.040.027-3.910 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.090 1.013 1.454 2.208 3.090 3.792 3.039 1.520-.065 2.090-.987 3.935-.987 1.831 0 2.350.987 3.960.948 1.637-.026 2.676-1.480 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.220-4.857-.026-3.040 2.480-4.494 2.597-4.559-1.429-2.090-3.623-2.324-4.390-2.376-2-.156-3.675 1.090-4.610 1.090zM15.530 3.830c.843-1.012 1.400-2.427 1.245-3.830-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701z',
    stroke: 0,
    fill: true,
  ),
]);
