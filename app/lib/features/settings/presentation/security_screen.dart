import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/settings/presentation/confirm_identity.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SET-04: the password and the devices that are signed in.
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final _password = TextEditingController();
  final _focus = FocusNode();
  String? _fieldError;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = Strings.of(context);
    final wrong = PasswordField.checkNew(s, _password.text);
    setState(() {
      _fieldError = wrong;
      _error = null;
    });
    if (wrong != null) return _focus.requestFocus();
    if (!await confirmIdentity(context, s.toChangePassword) || !mounted) return;
    setState(() => _busy = true);
    final auth = ref.read(authServiceProvider)!;
    try {
      await auth.setPassword(_password.text);
      await auth.signOutOthers();
      if (!mounted) return;
      _password.clear();
      showTapishSnack(context, s.passwordChanged);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        final text = problemText(s, failure.problem);
        if (isPasswordProblem(failure.problem)) {
          _fieldError = text;
        } else {
          _error = text;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOutOthers() async {
    final s = Strings.of(context);
    try {
      await ref.read(authServiceProvider)!.signOutOthers();
      if (mounted) showTapishSnack(context, s.othersSignedOut);
    } on AuthFailure catch (failure) {
      if (mounted) showTapishSnack(context, problemText(s, failure.problem));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return SettingsPage(
      title: s.security,
      children: [
        SettingsSection(
          title: s.password,
          text: s.passwordText,
          children: [
            if (_error != null)
              TapishBanner(title: _error!, kind: BannerKind.error),
            PasswordField(
              controller: _password,
              focusNode: _focus,
              isNew: true,
              label: s.newPassword,
              error: _fieldError,
              enabled: !_busy,
              onSubmitted: _save,
            ),
            OnlineButton(label: s.savePassword, busy: _busy, onPressed: _save),
          ],
        ),
        SettingsSection(
          title: s.devices,
          text: s.devicesText,
          children: [
            OnlineButton(
              label: s.signOutOthers,
              kind: ButtonKind.secondary,
              onPressed: _signOutOthers,
            ),
          ],
        ),
      ],
    );
  }
}
