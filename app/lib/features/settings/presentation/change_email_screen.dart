import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/settings/presentation/confirm_identity.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SET-02, "Change email".
class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen> {
  final _email = TextEditingController();
  final _oldCode = TextEditingController();
  final _newCode = TextEditingController();

  /// The address that the codes were asked for.
  String? _sentTo;
  String? _emailError;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _oldCode.dispose();
    _newCode.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(AuthService auth) work) async {
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _emailError = null;
    });
    try {
      await work(ref.read(authServiceProvider)!);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        switch (failure.problem) {
          case AuthProblem.emailTaken:
            _emailError = problemText(s, failure.problem);
          case AuthProblem.codeRefused:
            _error = s.emailCodesWrong;
          case _:
            _error = problemText(s, failure.problem);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    if (_busy) return;
    final s = Strings.of(context);
    final email = AuthRules.cleanEmail(_email.text);
    final wrong =
        EmailField.check(s, _email.text) ??
        (email == ref.read(accountProvider)!.email ? s.emailSame : null);
    setState(() => _emailError = wrong);
    if (wrong != null) return;
    if (!await confirmIdentity(context, s.toChangeEmail) || !mounted) return;
    await _run((auth) async {
      await auth.startEmailChange(email);
      if (mounted) setState(() => _sentTo = email);
    });
  }

  Future<void> _confirm() async {
    if (_busy ||
        _oldCode.text.length != AuthRules.codeLength ||
        _newCode.text.length != AuthRules.codeLength) {
      return;
    }
    final s = Strings.of(context);
    await _run((auth) async {
      await auth.confirmEmailChange(
        email: _sentTo!,
        oldCode: _oldCode.text,
        newCode: _newCode.text,
      );
      if (!mounted) return;
      showTapishSnack(context, s.emailChanged(_sentTo!));
      context.go(Routes.account);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final sentTo = _sentTo;
    final sample = ref.watch(authServiceProvider)?.sampleCode;
    final now = ref.watch(accountProvider)?.email ?? '';
    return SettingsPage(
      title: s.changeEmail,
      text: s.changeEmailText,
      backTo: Routes.account,
      backLabel: s.account,
      children: [
        if (_error != null)
          TapishBanner(title: _error!, kind: BannerKind.error),
        if (sentTo == null) ...[
          TapishField(
            label: s.newEmail,
            controller: _email,
            error: _emailError,
            enabled: !_busy,
            keyboard: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            onSubmitted: (_) => _send(),
          ),
          OnlineButton(label: s.sendCodes, busy: _busy, onPressed: _send),
        ] else ...[
          if (sample != null) TapishBanner(title: s.sampleMail(sample)),
          CodeField(
            label: s.codeFrom(now),
            controller: _oldCode,
            enabled: !_busy,
            onDone: _confirm,
          ),
          CodeField(
            label: s.codeFrom(sentTo),
            controller: _newCode,
            enabled: !_busy,
            onDone: _confirm,
          ),
          OnlineButton(label: s.changeEmail, busy: _busy, onPressed: _confirm),
          TapishButton(
            label: s.differentEmail,
            kind: ButtonKind.ghost,
            onPressed: _busy
                ? null
                : () => setState(() {
                    _sentTo = null;
                    _oldCode.clear();
                    _newCode.clear();
                    _error = null;
                  }),
          ),
        ],
      ],
    );
  }
}
