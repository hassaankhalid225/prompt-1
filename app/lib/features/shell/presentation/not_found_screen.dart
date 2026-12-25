import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SHELL-04.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return StateMessage(
      title: s.notFoundTitle,
      text: s.notFoundText,
      action: s.goToToday,
      onAction: () => context.go(Routes.today),
    );
  }
}
