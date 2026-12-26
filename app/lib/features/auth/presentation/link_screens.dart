import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// AUTH-04, for a sign-in link. It asks first, because mail scanners open
/// links and must not use them up.
class LinkScreen extends ConsumerStatefulWidget {
  const LinkScreen({required this.token, required this.email, super.key});

  final String token;
  final String email;

  @override
  ConsumerState<LinkScreen> createState() => _LinkScreenState();
}

class _LinkScreenState extends ConsumerState<LinkScreen> {
  late bool _expired = widget.token.isEmpty || !AuthRules.isEmail(widget.email);
  String? _error;
  bool _busy = false;

  Future<void> _run(Future<void> Function(SignInFlow flow) work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work(ref.read(signInFlowProvider.notifier));
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        if (failure.problem == AuthProblem.linkRefused) {
          _expired = true;
        } else {
          _error = problemText(Strings.of(context), failure.problem);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    if (_expired) {
      final known = AuthRules.isEmail(widget.email);
      return AuthPage(
        title: s.signIn,
        children: [
          AuthError(_error ?? s.linkExpired),
          if (known)
            OnlineButton(
              label: s.sendNewLink,
              busy: _busy,
              onPressed: () => _run((flow) async {
                await flow.sendCode(widget.email);
                if (context.mounted) context.go(Routes.checkEmail);
              }),
            ),
          AuthLinks({s.backToSignIn: () => context.go(Routes.signIn)}),
        ],
      );
    }
    return AuthPage(
      title: s.signIn,
      text: s.signInAs(widget.email),
      children: [
        AuthError(_error),
        OnlineButton(
          label: s.continueLabel,
          busy: _busy,
          onPressed: () => _run((flow) async {
            final after = await flow.openLink(widget.token, widget.email);
            if (context.mounted) context.go(Routes.after(after, null));
          }),
        ),
      ],
    );
  }
}

/// AUTH-08, and choosing the first password of a new account.
class PasswordScreen extends ConsumerStatefulWidget {
  const PasswordScreen({super.key, this.token, this.next});

  /// From a reset email. Null for a person who has just made their account.
  final String? token;
  final String? next;

  @override
  ConsumerState<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends ConsumerState<PasswordScreen> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _focus = FocusNode();
  String? _codeError;

  /// The account has two-step verification, so its code is needed too.
  bool _needsCode = false;
  String? _passwordError;
  String? _error;
  bool _expired = false;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final s = Strings.of(context);
    setState(() {
      _error = null;
      _codeError = null;
      _passwordError = PasswordField.checkNew(s, _password.text);
      _busy = _passwordError == null;
    });
    if (!_busy) return _focus.requestFocus();
    try {
      final token = widget.token;
      if (token == null) {
        await ref.read(authServiceProvider)!.setPassword(_password.text);
      } else {
        if (_needsCode) {
          await ref.read(authServiceProvider)!.enterAppCode(_code.text);
          _needsCode = false;
        }
        await ref
            .read(signInFlowProvider.notifier)
            .resetPassword(token, _password.text);
      }
      TextInput.finishAutofillContext();
      if (mounted) context.go(widget.next ?? Routes.home);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        if (isPasswordProblem(failure.problem)) {
          _passwordError = problemText(s, failure.problem);
        } else if (failure.problem == AuthProblem.linkRefused) {
          _expired = true;
        } else if (failure.problem == AuthProblem.secondStepNeeded) {
          _needsCode = true;
        } else if (failure.problem == AuthProblem.codeRefused) {
          _codeError = s.stepWrong;
        } else {
          _error = problemText(s, failure.problem);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final first = widget.token == null;
    if (_expired) {
      return AuthPage(
        title: s.setPasswordTitle,
        children: [
          AuthError(s.linkExpired),
          OnlineButton(
            label: s.sendNewReset,
            onPressed: () => context.go(Routes.forgotPassword),
          ),
        ],
      );
    }
    return AuthPage(
      title: first ? s.choosePasswordTitle : s.setPasswordTitle,
      text: first ? s.choosePasswordText : null,
      children: [
        AuthError(_error),
        PasswordField(
          controller: _password,
          focusNode: _focus,
          isNew: true,
          label: s.newPassword,
          error: _passwordError,
          enabled: !_busy,
          onSubmitted: _save,
        ),
        if (_needsCode) ...[
          const SizedBox(height: TapishSpace.s4),
          CodeField(
            label: s.setCode,
            controller: _code,
            help: s.stepNeeded,
            error: _codeError,
            enabled: !_busy,
            onDone: _save,
          ),
        ],
        const SizedBox(height: TapishSpace.s6),
        OnlineButton(
          label: first ? s.savePassword : s.saveAndSignIn,
          busy: _busy,
          onPressed: _save,
        ),
        if (first)
          AuthLinks({s.skip: () => context.go(widget.next ?? Routes.home)}),
      ],
    );
  }
}
