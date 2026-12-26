import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// AUTH-05.
class SecondStepScreen extends ConsumerStatefulWidget {
  const SecondStepScreen({super.key, this.next});

  final String? next;

  @override
  ConsumerState<SecondStepScreen> createState() => _SecondStepScreenState();
}

class _SecondStepScreenState extends ConsumerState<SecondStepScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  String? _codeError;
  String? _error;
  bool _busy = false;
  int _wrong = 0;
  Timer? _closed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _closed?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    if (_busy || _closed != null || _code.text.length != AuthRules.codeLength) {
      return;
    }
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _codeError = null;
      _error = null;
    });
    try {
      final cancelled = await ref
          .read(authServiceProvider)!
          .enterAppCode(_code.text);
      if (!mounted) return;
      if (cancelled) showTapishSnack(context, s.resetCancelled);
      context.go(widget.next ?? Routes.home);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      if (failure.problem == AuthProblem.codeRefused) {
        _refused(s);
      } else {
        setState(() => _error = problemText(s, failure.problem));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refused(Strings s) {
    _wrong++;
    setState(() {
      _code.clear();
      if (_wrong >= AuthRules.wrongCodes) {
        _codeError = s.stepClosed;
        _closed = Timer(AuthRules.closed, () {
          setState(() {
            _closed = null;
            _codeError = null;
            _wrong = 0;
          });
        });
      } else {
        _codeError = _wrong >= 3
            ? '${s.stepWrong} ${s.stepClock}'
            : s.stepWrong;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final sample = ref.watch(authServiceProvider)?.sampleCode;
    final online = ref.watch(onlineProvider).value ?? true;
    return AuthPage(
      title: s.stepTitle,
      text: s.stepText,
      children: [
        if (sample != null)
          Padding(
            padding: const EdgeInsets.only(bottom: TapishSpace.s4),
            child: TapishBanner(title: s.sampleMail(sample)),
          ),
        AuthError(_error),
        CodeField(
          label: s.code,
          controller: _code,
          focusNode: _focus,
          error: _codeError,
          enabled: online && !_busy && _closed == null,
          onDone: _enter,
        ),
        const SizedBox(height: TapishSpace.s6),
        OnlineButton(
          label: s.continueLabel,
          busy: _busy,
          onPressed: _closed == null ? _enter : null,
        ),
        AuthLinks({
          s.stepRecovery: () =>
              context.go(Routes.withNext(Routes.recovery, widget.next)),
          s.signOut: () => unawaited(_leave(context, ref)),
        }),
      ],
    );
  }
}

Future<void> _leave(BuildContext context, WidgetRef ref) async {
  await ref.read(authServiceProvider)!.signOut();
  if (context.mounted) context.go(Routes.signIn);
}

/// AUTH-06.
class RecoveryScreen extends ConsumerStatefulWidget {
  const RecoveryScreen({super.key, this.next});

  final String? next;

  @override
  ConsumerState<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends ConsumerState<RecoveryScreen> {
  final _code = TextEditingController();
  String? _codeError;
  String? _error;
  bool _busy = false;

  /// Set when the person has no codes either.
  LostAccess? _lost;

  AuthService get _auth => ref.read(authServiceProvider)!;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _codeError = null;
      _error = null;
    });
    try {
      await work();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      final text = problemText(Strings.of(context), failure.problem);
      setState(() {
        switch (failure.problem) {
          case AuthProblem.recoveryRefused || AuthProblem.recoveryClosed:
            _codeError = text;
          case _:
            _error = text;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enter() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _codeError = Strings.of(context).recoveryWrong);
      return;
    }
    await _run(() async {
      await _auth.recover(_code.text);
      if (mounted) context.go(Routes.recovered);
    });
  }

  Future<void> _show(Future<LostAccess> Function() ask) => _run(() async {
    final lost = await ask();
    if (mounted) setState(() => _lost = lost);
  });

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    void back() => context.go(Routes.withNext(Routes.secondStep, widget.next));
    final lost = _lost;
    if (lost != null) {
      final until = lost.resetAt;
      final f = Formats.of(context);
      return AuthPage(
        title: s.noCodeTitle,
        text: until == null
            ? s.lostText(lost.email)
            : s.lostRuns('${f.day(until)}, ${f.time(until)}'),
        children: [
          AuthError(_error),
          if (until == null)
            OnlineButton(
              label: s.lostStart,
              busy: _busy,
              onPressed: () => _show(_auth.startReset),
            )
          else
            OnlineButton(
              label: s.lostCancel,
              kind: ButtonKind.secondary,
              busy: _busy,
              onPressed: () async {
                await _show(_auth.cancelReset);
                if (context.mounted && _error == null) {
                  showTapishSnack(context, s.resetStopped);
                }
              },
            ),
          AuthLinks({
            s.back: () => setState(() => _lost = null),
            s.signOut: () => unawaited(_leave(context, ref)),
          }),
        ],
      );
    }
    return AuthPage(
      title: s.stepRecovery,
      text: s.recoveryText,
      children: [
        AuthError(_error),
        TapishField(
          label: s.recoveryCode,
          controller: _code,
          hint: 'ABCDE-FGHIJ',
          error: _codeError,
          enabled: !_busy,
          onSubmitted: (_) => _enter(),
        ),
        const SizedBox(height: TapishSpace.s6),
        OnlineButton(label: s.continueLabel, busy: _busy, onPressed: _enter),
        AuthLinks({
          s.recoveryNone: () => unawaited(_show(_auth.lostAccess)),
          s.back: back,
        }),
      ],
    );
  }
}

/// Where the page of Google or Apple sends the person back to.
class ReturnScreen extends ConsumerStatefulWidget {
  const ReturnScreen({required this.code, super.key});

  /// Null when the person said no there.
  final String? code;

  @override
  ConsumerState<ReturnScreen> createState() => _ReturnScreenState();
}

class _ReturnScreenState extends ConsumerState<ReturnScreen> {
  late String? _error = widget.code == null ? '' : null;

  @override
  void initState() {
    super.initState();
    if (widget.code != null) unawaited(_finish(widget.code!));
  }

  Future<void> _finish(String code) async {
    try {
      await ref.read(signInFlowProvider.notifier).returnFromProvider(code);
      if (mounted) context.go(Routes.home);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _error = failure.problem == AuthProblem.noConnection
            ? problemText(Strings.of(context), failure.problem)
            : '',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final error = _error;
    if (error == null) {
      return AuthPage(
        title: s.returnWait,
        children: [ListSkeleton(label: s.startLoading)],
      );
    }
    return AuthPage(
      title: s.signIn,
      children: [
        AuthError(error.isEmpty ? s.returnFailed : error),
        AuthLinks({s.backToSignIn: () => context.go(Routes.signIn)}),
      ],
    );
  }
}
