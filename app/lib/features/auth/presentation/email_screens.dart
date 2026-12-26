import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/auth/presentation/elsewhere.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/presentation/legal_links.dart';
import 'package:tapish/features/sync/data/device_holder.dart';
import 'package:tapish/features/sync/presentation/left_behind.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum EmailTask { createAccount, signIn, resetPassword }

/// Why the person was sent to the sign-in screen.
enum SignInNotice { page, signedOut, deleting }

/// AUTH-01, AUTH-02 and AUTH-07: the screens that begin with an email address.
class EmailScreen extends ConsumerStatefulWidget {
  const EmailScreen({required this.task, super.key, this.next, this.notice});

  final EmailTask task;

  /// The address to open afterwards. Already checked by the router.
  final String? next;
  final SignInNotice? notice;

  @override
  ConsumerState<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends ConsumerState<EmailScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  String? _emailError;
  String? _passwordError;
  String? _error;
  String? _resetSentTo;
  bool _busy = false;

  /// Changes that wait on this device for their owner to sign in again.
  LeftBehind? get _left {
    final left = ref.read(leftBehindProvider);
    return left == null || left.changes == 0 || left.tooOld ? null : left;
  }

  bool get _creating => widget.task == EmailTask.createAccount;
  bool get _resetting => widget.task == EmailTask.resetPassword;

  @override
  void initState() {
    super.initState();
    if (widget.task == EmailTask.signIn) {
      _email.text = _left?.email ?? '';
    }
    _emailFocus.addListener(_leftEmail);
    _passwordFocus.addListener(_leftPassword);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _leftEmail() {
    if (_emailFocus.hasFocus || _email.text.isEmpty) return;
    setState(
      () => _emailError = EmailField.check(Strings.of(context), _email.text),
    );
  }

  void _leftPassword() {
    if (_passwordFocus.hasFocus || _password.text.isEmpty || !_creating) return;
    setState(
      () => _passwordError = PasswordField.checkNew(
        Strings.of(context),
        _password.text,
      ),
    );
  }

  /// Checks the fields and moves to the first one with a message.
  bool _check({required bool password}) {
    final s = Strings.of(context);
    setState(() {
      _error = null;
      _emailError = EmailField.check(s, _email.text);
      _passwordError = !password
          ? null
          : _creating
          ? PasswordField.checkNew(s, _password.text)
          : _password.text.isEmpty
          ? s.passwordEmpty
          : null;
    });
    if (_emailError != null) {
      _emailFocus.requestFocus();
    } else if (_passwordError != null) {
      _passwordFocus.requestFocus();
    }
    return _emailError == null && _passwordError == null;
  }

  Future<void> _run(Future<void> Function(String email) work) async {
    setState(() => _busy = true);
    try {
      await work(AuthRules.cleanEmail(_email.text));
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _error = problemText(Strings.of(context), failure.problem),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode({required bool password}) async {
    if (_busy || !_check(password: password)) return;
    await _run((email) async {
      try {
        await ref
            .read(signInFlowProvider.notifier)
            .sendCode(email, password: password ? _password.text : null);
      } on AuthFailure catch (failure) {
        // An email went out a moment ago; the person can use that one.
        final waiting = ref.read(signInFlowProvider)?.email == email;
        if (failure.problem != AuthProblem.waitToSend || !waiting) rethrow;
      }
      if (mounted) context.go(Routes.withNext(Routes.checkEmail, widget.next));
    });
  }

  Future<void> _signIn() async {
    if (_busy || !_check(password: true)) return;
    await _run((email) async {
      await ref
          .read(signInFlowProvider.notifier)
          .signInWithPassword(email, _password.text);
      TextInput.finishAutofillContext();
      if (mounted) context.go(widget.next ?? Routes.home);
    });
  }

  Future<void> _reset() async {
    if (_busy || !_check(password: false)) return;
    await _run((email) async {
      await ref.read(authServiceProvider)!.sendReset(email);
      if (mounted) setState(() => _resetSentTo = email);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final next = widget.next;
    final sentTo = _resetSentTo;
    if (sentTo != null) {
      return AuthPage(
        title: s.checkEmail,
        text: s.resetSent(sentTo),
        children: [
          AuthLinks({s.backToSignIn: () => context.go(Routes.signIn)}),
        ],
      );
    }
    final submit = switch (widget.task) {
      EmailTask.createAccount => () => _sendCode(password: true),
      EmailTask.signIn => _signIn,
      EmailTask.resetPassword => _reset,
    };
    final left = widget.task == EmailTask.signIn ? _left : null;
    final notice = switch (widget.notice) {
      _ when left != null => s.noticeUnsent(left.email!, left.changes),
      SignInNotice.page => s.noticePage,
      SignInNotice.signedOut => s.noticeSignedOut,
      SignInNotice.deleting => s.noticeDeleting,
      null => null,
    };
    return AuthPage(
      title: switch (widget.task) {
        EmailTask.createAccount => s.createTitle,
        EmailTask.signIn => s.signIn,
        EmailTask.resetPassword => s.resetTitle,
      },
      children: [
        if (notice != null && _error == null)
          Padding(
            padding: const EdgeInsets.only(bottom: TapishSpace.s4),
            child: TapishBanner(title: notice),
          ),
        AuthError(_error),
        if (!_resetting) const ElsewhereButtons(),
        EmailField(
          controller: _email,
          focusNode: _emailFocus,
          error: _emailError,
          enabled: !_busy,
          last: _resetting,
          onSubmitted: _resetting ? submit : _passwordFocus.requestFocus,
        ),
        if (!_resetting) ...[
          const SizedBox(height: TapishSpace.s4),
          PasswordField(
            controller: _password,
            focusNode: _passwordFocus,
            isNew: _creating,
            error: _passwordError,
            enabled: !_busy,
            onSubmitted: submit,
          ),
        ],
        const SizedBox(height: TapishSpace.s6),
        OnlineButton(
          label: switch (widget.task) {
            EmailTask.createAccount => s.createAccount,
            EmailTask.signIn => s.signIn,
            EmailTask.resetPassword => s.sendReset,
          },
          busy: _busy,
          onPressed: submit,
        ),
        if (_creating)
          Padding(
            padding: const EdgeInsets.only(top: TapishSpace.s4),
            child: LegalLinks(note: s.legalAgree),
          ),
        AuthLinks(switch (widget.task) {
          EmailTask.createAccount => {
            s.emailLinkInstead: () => _sendCode(password: false),
            s.haveAccount: () =>
                context.go(Routes.withNext(Routes.signIn, next)),
          },
          EmailTask.signIn => {
            s.emailLink: () => _sendCode(password: false),
            s.forgotPassword: () => context.go(Routes.forgotPassword),
            s.newHere: () =>
                context.go(Routes.withNext(Routes.createAccount, next)),
            s.trySample: () => context.go(Routes.today),
            if (ref.watch(supportServerProvider) != null)
              s.helpAsk: () => context.go(Routes.contact),
          },
          EmailTask.resetPassword => {
            s.backToSignIn: () => context.go(Routes.signIn),
          },
        }),
      ],
    );
  }
}
