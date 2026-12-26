import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// AUTH-09: asks for a code from the authenticator app, or from the person's
/// email when there is none, before a sensitive action. The code starts a new sign-in, whose time the server checks.
Future<bool> confirmIdentity(BuildContext context, String action) async =>
    await showTapishDialog<bool>(context, (_) => _ConfirmDialog(action)) ??
    false;

class _ConfirmDialog extends ConsumerStatefulWidget {
  const _ConfirmDialog(this.action);

  /// What is needed the code for, as the end of a sentence.
  final String action;

  @override
  ConsumerState<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends ConsumerState<_ConfirmDialog> {
  final _code = TextEditingController();
  String? _codeError;
  String? _error;
  bool _busy = false;
  bool _sent = false;

  /// The code comes from the authenticator app, not from an email.
  bool _app = false;
  int _wrong = 0;

  // Kept, because the dialog may still fade out when the account is gone.
  late final AuthService _auth = ref.read(authServiceProvider)!;
  late final String _email = ref.read(accountProvider)!.email;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final app = await _auth.hasTwoStep();
      if (!mounted) return;
      if (!app) return await _send();
      setState(() {
        _app = true;
        _sent = true;
      });
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _error = problemText(Strings.of(context), failure.problem),
      );
    }
  }

  Future<void> _send() async {
    try {
      await _auth.sendCode(_email);
      if (!mounted) return;
      setState(() {
        _sent = true;
        _error = null;
        _codeError = null;
        _wrong = 0;
        _code.clear();
      });
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _error = problemText(Strings.of(context), failure.problem),
      );
    }
  }

  Future<void> _enter() async {
    final code = AuthRules.cleanCode(_code.text);
    if (_busy || code.length != AuthRules.codeLength) return;
    setState(() {
      _busy = true;
      _codeError = null;
      _error = null;
    });
    try {
      if (_app) {
        await _auth.enterAppCode(code);
      } else {
        await _auth.signInWithCode(_email, code);
      }
      if (mounted) Navigator.pop(context, true);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      final s = Strings.of(context);
      setState(() {
        if (failure.problem == AuthProblem.codeRefused) {
          _wrong++;
          _codeError = _app
              ? (_spent ? s.stepClosed : s.stepWrong)
              : _spent
              ? s.codeCancelled
              : s.codeWrong;
        } else {
          _error = problemText(s, failure.problem);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _spent => _wrong >= AuthRules.wrongCodes;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final sample = _auth.sampleCode;
    return TapishDialog(
      title: s.confirmTitle,
      text:
          '${_app
              ? '${s.confirmApp} '
              : _sent
              ? '${s.confirmSent(_email)} '
              : ''}'
          '${s.confirmWhy(widget.action)}',
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context, false),
        ),
        TapishButton(
          label: s.continueLabel,
          loading: _busy,
          loadingLabel: s.working,
          onPressed: _sent && !_spent ? _enter : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          if (sample != null) TapishBanner(title: s.sampleMail(sample)),
          if (_error != null)
            TapishBanner(title: _error!, kind: BannerKind.error),
          CodeField(
            label: s.code,
            controller: _code,
            error: _codeError,
            enabled: _sent && !_busy && !_spent,
            onDone: _enter,
          ),
          if (!_app)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.sendAgain,
                kind: ButtonKind.ghost,
                onPressed: _busy ? null : _send,
              ),
            ),
        ],
      ),
    );
  }
}
