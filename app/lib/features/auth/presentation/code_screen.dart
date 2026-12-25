import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// AUTH-03.
class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({super.key, this.next});

  final String? next;

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  late final Timer _clock;
  String? _codeError;
  String? _error;
  bool _busy = false;
  int _wrong = 0;

  /// The code cannot be used any more; only a new one helps.
  bool _spent = false;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    final code = AuthRules.cleanCode(_code.text);
    if (_busy || _spent || code.length != AuthRules.codeLength) return;
    setState(() {
      _busy = true;
      _codeError = null;
      _error = null;
    });
    try {
      final after = await ref.read(signInFlowProvider.notifier).enterCode(code);
      if (mounted) context.go(Routes.after(after, widget.next));
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _refused(failure.problem);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refused(AuthProblem problem) {
    final s = Strings.of(context);
    setState(() {
      if (problem != AuthProblem.codeRefused) {
        _error = problemText(s, problem);
        return;
      }
      final sent = ref.read(signInFlowProvider)!;
      _wrong++;
      final old = DateTime.now().difference(sent.sentAt) >= AuthRules.codeLife;
      _spent = old || _wrong >= AuthRules.wrongCodes;
      _codeError = old
          ? s.codeExpired
          : _spent
          ? s.codeCancelled
          : s.codeWrong;
    });
    if (!_spent) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focus.requestFocus(),
      );
    }
  }

  Future<void> _sendAgain() async {
    final s = Strings.of(context);
    setState(() => _error = null);
    try {
      await ref.read(signInFlowProvider.notifier).sendAgain();
      if (!mounted) return;
      setState(() {
        _code.clear();
        _codeError = null;
        _spent = false;
        _wrong = 0;
      });
      showTapishSnack(context, s.sentAgain);
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = problemText(s, failure.problem));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final sent = ref.watch(signInFlowProvider);
    // For a moment between signing in and the next screen.
    if (sent == null) return const Scaffold();
    final online = ref.watch(onlineProvider).value ?? true;
    final wait = AuthRules.sendWait - DateTime.now().difference(sent.sentAt);
    final seconds = (wait.inMilliseconds / 1000).ceil();
    final canSend = seconds <= 0;
    final sample = ref.watch(authServiceProvider)?.sampleCode;
    return AuthPage(
      title: s.checkEmail,
      text: s.checkEmailText(sent.email),
      children: [
        if (sample != null)
          Padding(
            padding: const EdgeInsets.only(bottom: TapishSpace.s4),
            child: TapishBanner(title: s.sampleMail(sample)),
          ),
        AuthError(_error),
        TapishField(
          label: s.code,
          controller: _code,
          focusNode: _focus,
          error: _codeError,
          help: online ? null : s.needsConnection,
          enabled: online && !_busy && !_spent,
          keyboard: TextInputType.number,
          autofill: const [AutofillHints.oneTimeCode],
          style: TapishType.numeralMd,
          inputFormatters: [
            TextInputFormatter.withFunction((_, typed) {
              final digits = AuthRules.cleanCode(typed.text);
              final code = digits.length > AuthRules.codeLength
                  ? digits.substring(0, AuthRules.codeLength)
                  : digits;
              return TextEditingValue(
                text: code,
                selection: TextSelection.collapsed(offset: code.length),
              );
            }),
          ],
          onChanged: (typed) {
            if (typed.length == AuthRules.codeLength) unawaited(_enter());
          },
          onSubmitted: (_) => _enter(),
        ),
        const SizedBox(height: TapishSpace.s6),
        if (_spent)
          OnlineButton(
            label: canSend ? s.sendNewCode : s.sendAgainIn(_minutes(seconds)),
            onPressed: canSend ? _sendAgain : null,
          )
        else
          OnlineButton(label: s.continueLabel, busy: _busy, onPressed: _enter),
        AuthLinks({
          if (!_spent)
            canSend ? s.sendAgain : s.sendAgainIn(_minutes(seconds)): canSend
                ? _sendAgain
                : null,
          s.differentEmail: () =>
              context.go(Routes.withNext(Routes.signIn, widget.next)),
        }),
      ],
    );
  }

  static String _minutes(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
