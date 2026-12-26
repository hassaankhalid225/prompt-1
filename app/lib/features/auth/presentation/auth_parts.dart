import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/brand.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The page of every sign-in screen: the mark, a title, and one column.
class AuthPage extends StatelessWidget {
  const AuthPage({
    required this.title,
    required this.children,
    super.key,
    this.text,
  });

  final String title;
  final String? text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Title(
      color: c.ink,
      title: '$title · ${Strings.of(context).appName}',
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(TapishSpace.s6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Transform.translate(
                          offset: const Offset(-TapishSpace.s10 / 8, 0),
                          child: const BrandSymbol(size: TapishSpace.s10),
                        ),
                      ),
                      const SizedBox(height: TapishSpace.s4),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: TapishType.titleLg.copyWith(color: c.ink),
                        ),
                      ),
                      if (text != null) ...[
                        const SizedBox(height: TapishSpace.s2),
                        Text(
                          text!,
                          style: TapishType.body.copyWith(color: c.ink2),
                        ),
                      ],
                      const SizedBox(height: TapishSpace.s6),
                      ...children,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A button that is off without a connection and says so.
class OnlineButton extends ConsumerWidget {
  const OnlineButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.busy = false,
    this.kind = ButtonKind.primary,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final ButtonKind kind;

  /// As wide as its words, for a place among other things.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final online = ref.watch(onlineProvider).value ?? true;
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      spacing: TapishSpace.s1,
      children: [
        TapishButton(
          label: label,
          large: !compact,
          expand: !compact,
          kind: kind,
          loading: busy,
          loadingLabel: s.working,
          onPressed: online ? onPressed : null,
        ),
        if (!online)
          Text(
            s.needsConnection,
            style: TapishType.caption.copyWith(color: context.colors.ink3),
          ),
      ],
    );
  }
}

/// Quiet choices under the main button.
class AuthLinks extends StatelessWidget {
  const AuthLinks(this.links, {super.key});

  final Map<String, VoidCallback?> links;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: TapishSpace.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: label, value: open) in links.entries)
          TapishButton(
            label: label,
            kind: ButtonKind.ghost,
            large: true,
            expand: true,
            onPressed: open,
          ),
      ],
    ),
  );
}

/// An error that is not about one field.
class AuthError extends StatelessWidget {
  const AuthError(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: TapishSpace.s4),
          child: TapishBanner(title: message!, kind: BannerKind.error),
        );
}

class EmailField extends StatelessWidget {
  const EmailField({
    required this.controller,
    required this.focusNode,
    super.key,
    this.error,
    this.enabled = true,
    this.last = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String? error;
  final bool enabled;
  final bool last;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TapishField(
    label: Strings.of(context).email,
    controller: controller,
    focusNode: focusNode,
    error: error,
    enabled: enabled,
    keyboard: TextInputType.emailAddress,
    autofill: const [AutofillHints.username, AutofillHints.email],
    textInputAction: last ? TextInputAction.done : TextInputAction.next,
    onSubmitted: (_) => onSubmitted?.call(),
  );

  static String? check(Strings s, String typed) {
    final email = AuthRules.cleanEmail(typed);
    if (email.isEmpty) return s.emailEmpty;
    return AuthRules.isEmail(email) ? null : s.emailInvalid;
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
    super.key,
    this.isNew = false,
    this.label,
    this.error,
    this.enabled = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmitted;

  /// A password being chosen, not one being entered.
  final bool isNew;
  final String? label;
  final String? error;
  final bool enabled;

  static String? checkNew(Strings s, String typed) {
    // Counted as a person counts them, so one emoji is one character.
    final length = typed.characters.length;
    if (length < AuthRules.passwordMin) return s.passwordShort;
    if (length > AuthRules.passwordMax) return s.passwordLong;
    return null;
  }

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _shown = false;
  bool _caps = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_readCaps);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_readCaps);
    super.dispose();
  }

  bool _readCaps(KeyEvent event) {
    final caps = HardwareKeyboard.instance.lockModesEnabled.contains(
      KeyboardLockMode.capsLock,
    );
    if (caps != _caps && mounted) setState(() => _caps = caps);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishField(
      label: widget.label ?? s.password,
      controller: widget.controller,
      focusNode: widget.focusNode,
      error: widget.error,
      help: _caps
          ? s.capsLock
          : widget.isNew
          ? s.passwordHelp
          : null,
      enabled: widget.enabled,
      obscured: !_shown,
      autofill: [
        if (widget.isNew) AutofillHints.newPassword else AutofillHints.password,
      ],
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => widget.onSubmitted(),
      trailing: Padding(
        padding: const EdgeInsetsDirectional.only(end: TapishSpace.half),
        child: TapishButton(
          label: _shown ? s.hide : s.show,
          kind: ButtonKind.ghost,
          onPressed: widget.enabled
              ? () => setState(() => _shown = !_shown)
              : null,
        ),
      ),
    );
  }
}

/// The words for a failure that is not about one field.
String problemText(Strings s, AuthProblem problem) => switch (problem) {
  AuthProblem.noConnection => s.noServer,
  AuthProblem.serverTrouble => s.somethingWrong,
  AuthProblem.tooManyTries || AuthProblem.waitToSend => s.tooMany,
  AuthProblem.emailLimit => s.emailLimit,
  AuthProblem.wrongPassword => s.wrongPassword,
  AuthProblem.codeRefused => s.codeWrong,
  AuthProblem.linkRefused => s.linkExpired,
  AuthProblem.passwordShort => s.passwordShort,
  AuthProblem.passwordLeaked => s.passwordLeaked,
  AuthProblem.secondStepNeeded => s.stepNeeded,
  AuthProblem.recoveryRefused => s.recoveryWrong,
  AuthProblem.recoveryClosed => s.recoveryClosed,
  AuthProblem.confirmAgain => s.confirmAgain,
  AuthProblem.emailTaken => s.accountEmailTaken,
  AuthProblem.emailSame => s.emailSame,
};

bool isPasswordProblem(AuthProblem problem) =>
    problem == AuthProblem.passwordShort ||
    problem == AuthProblem.passwordLeaked;

/// The field for a code of six digits.
class CodeField extends StatelessWidget {
  const CodeField({
    required this.label,
    required this.controller,
    required this.onDone,
    super.key,
    this.error,
    this.focusNode,
    this.enabled = true,
    this.help,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onDone;
  final String? error;
  final String? help;
  final FocusNode? focusNode;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TapishField(
    label: label,
    controller: controller,
    focusNode: focusNode,
    error: error,
    help: help,
    enabled: enabled,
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
    onSubmitted: (_) => onDone(),
  );
}
