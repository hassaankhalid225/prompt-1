import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/settings/presentation/confirm_identity.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/settings/presentation/two_step_setup.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SET-04: the password, two-step verification and the devices that are
/// signed in.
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
      ref.invalidate(securityProvider);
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

  /// Runs a change, says so when it failed, and reads everything again.
  Future<void> _change(
    Future<void> Function(AuthService auth) change,
    String done,
  ) async {
    final s = Strings.of(context);
    try {
      await change(ref.read(authServiceProvider)!);
      if (mounted) showTapishSnack(context, done);
    } on AuthFailure catch (failure) {
      if (mounted) showTapishSnack(context, problemText(s, failure.problem));
    }
    if (mounted) ref.invalidate(securityProvider);
  }

  Future<void> _turnOn() async {
    if (!await confirmIdentity(context, Strings.of(context).toTwoStepOn)) {
      return;
    }
    if (mounted) context.go(Routes.setTwoStep);
  }

  Future<void> _turnOff() async {
    final s = Strings.of(context);
    final sure = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.twoStepOffAsk,
        text: s.twoStepOffText,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
          TapishButton(
            label: s.twoStepTurnOff,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!(sure ?? false) || !mounted) return;
    if (!await confirmIdentity(context, s.toTwoStepOff) || !mounted) return;
    await _change((auth) => auth.stopTwoStep(), s.twoStepIsOff);
  }

  Future<void> _newCodes() async {
    final s = Strings.of(context);
    if (!await confirmIdentity(context, s.toNewCodes) || !mounted) return;
    try {
      final codes = await ref.read(authServiceProvider)!.makeRecoveryCodes();
      if (!mounted) return;
      await showTapishDialog<void>(
        context,
        (context) => TapishDialog(
          title: s.setSaveTitle,
          text: s.setSaveText,
          actions: const [],
          child: RecoveryCodes(codes, onDone: () => Navigator.pop(context)),
        ),
      );
    } on AuthFailure catch (failure) {
      if (mounted) showTapishSnack(context, problemText(s, failure.problem));
    }
    if (mounted) ref.invalidate(securityProvider);
  }

  List<Widget> _twoStep(Strings s, Security security) {
    final f = Formats.of(context);
    final recovered = GoRouterState.of(context).uri.queryParameters
        .containsKey('recovered');
    final style = TapishType.body.copyWith(color: context.colors.ink);
    if (!security.twoStep) {
      return [
        if (security.wasResetAt case final at?)
          TapishBanner(
            title: s.twoStepWasReset(f.day(at)),
            kind: BannerKind.warning,
          )
        else if (recovered)
          TapishBanner(title: s.recoveryUsed, kind: BannerKind.warning),
        OnlineButton(label: s.twoStepTurnOn, onPressed: _turnOn),
      ];
    }
    return [
      Text(
        [
          if (security.since case final since?)
            s.twoStepSince(f.day(since))
          else
            s.twoStepIsOn,
          s.twoStepCodesLeft(security.codesLeft),
        ].join(' · '),
        style: style,
      ),
      if (!security.codesSaved)
        TapishBanner(title: s.twoStepNotSaved, kind: BannerKind.warning),
      Wrap(
        spacing: TapishSpace.s2,
        runSpacing: TapishSpace.s2,
        children: [
          OnlineButton(
            label: s.twoStepNewCodes,
            kind: ButtonKind.secondary,
            compact: true,
            onPressed: _newCodes,
          ),
          OnlineButton(
            label: s.twoStepTurnOff,
            kind: ButtonKind.ghost,
            compact: true,
            onPressed: _turnOff,
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final security = ref.watch(securityProvider);
    final state = security.value;
    final waiting = security.hasError
        ? StateMessage(
            title: s.somethingWrong,
            action: s.tryAgain,
            onAction: () => ref.invalidate(securityProvider),
          )
        : ListSkeleton(label: s.startLoading);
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
          title: s.twoStep,
          text: s.twoStepText,
          children: state == null ? [waiting] : _twoStep(s, state),
        ),
        SettingsSection(
          title: s.devices,
          text: s.devicesText,
          children: [
            if (state != null)
              for (final visit in state.visits)
                _VisitRow(
                  visit,
                  onEnd: () => unawaited(
                    _change((auth) => auth.endVisit(visit.id), s.visitEnded),
                  ),
                ),
            if (state == null || state.visits.length > 1)
              OnlineButton(
                label: s.signOutOthers,
                kind: ButtonKind.secondary,
                onPressed: () => unawaited(
                  _change((auth) => auth.signOutOthers(), s.othersSignedOut),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _VisitRow extends StatelessWidget {
  const _VisitRow(this.visit, {required this.onEnd});

  final Visit visit;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final f = Formats.of(context);
    final name = switch (AuthRules.device(visit.agent)) {
      null => s.visitUnknown,
      (final program, final system) => s.visitOn(program, system),
    };
    return Row(
      spacing: TapishSpace.s2,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: TapishType.body.copyWith(color: c.ink)),
              Text(
                visit.here
                    ? s.visitHere
                    : s.visitSeen(
                        f.day(visit.at),
                        '${f.day(visit.seen)}, ${f.time(visit.seen)}',
                      ),
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
            ],
          ),
        ),
        if (!visit.here)
          Semantics(
            container: true,
            label: '${s.visitEnd}: $name',
            button: true,
            excludeSemantics: true,
            onTap: onEnd,
            child: TapishButton(
              label: s.signOut,
              kind: ButtonKind.ghost,
              onPressed: onEnd,
            ),
          ),
      ],
    );
  }
}
