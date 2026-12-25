import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/sync/presentation/sign_out.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SET-11: stands before everything else while an account waits to be deleted.
class KeepAccount extends ConsumerStatefulWidget {
  const KeepAccount(this.on, {super.key});

  /// When it is final.
  final DateTime on;

  @override
  ConsumerState<KeepAccount> createState() => _KeepAccountState();
}

class _KeepAccountState extends ConsumerState<KeepAccount> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _keep() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final router = GoRouter.of(context);
    try {
      await ref.read(rowServerProvider)!.keepAccount();
      ref.invalidate(myWorkspaceProvider);
      router.go(Routes.home);
    } on SyncFailure {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    final router = GoRouter.of(context);
    await clearAndSignOut(ProviderScope.containerOf(context, listen: false));
    router.go(Routes.signedOut);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return AuthPage(
      title: s.keepTitle,
      text: s.keepText(Formats.of(context).day(widget.on.toLocal())),
      children: [
        if (_failed) AuthError(s.somethingWrong),
        OnlineButton(label: s.keepAccount, busy: _busy, onPressed: _keep),
        TapishButton(
          label: s.signOut,
          kind: ButtonKind.ghost,
          large: true,
          expand: true,
          onPressed: _busy ? null : _leave,
        ),
      ],
    );
  }
}
