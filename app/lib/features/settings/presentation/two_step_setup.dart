import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SET-05: an app is added in three steps.
class TwoStepSetup extends ConsumerStatefulWidget {
  const TwoStepSetup({super.key});

  @override
  ConsumerState<TwoStepSetup> createState() => _TwoStepSetupState();
}

class _TwoStepSetupState extends ConsumerState<TwoStepSetup> {
  final _code = TextEditingController();
  NewApp? _app;
  List<String>? _codes;
  String? _codeError;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(AuthService auth) work) async {
    if (_busy) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _codeError = null;
    });
    try {
      await work(ref.read(authServiceProvider)!);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        if (failure.problem == AuthProblem.codeRefused) {
          _codeError = s.stepWrong;
        } else {
          _error = problemText(s, failure.problem);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() => _run((auth) async {
    final app = await auth.startTwoStep();
    if (mounted) setState(() => _app = app);
  });

  Future<void> _finish() async {
    if (_code.text.length != AuthRules.codeLength) return;
    await _run((auth) async {
      final codes = await auth.finishTwoStep(_app!, _code.text);
      ref.invalidate(securityProvider);
      if (mounted) setState(() => _codes = codes);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final app = _app;
    final codes = _codes;
    final phone =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final sample = ref.watch(authServiceProvider)?.sampleCode;
    return SettingsPage(
      title: s.twoStep,
      backTo: Routes.security,
      backLabel: s.security,
      children: [
        if (_error != null)
          TapishBanner(title: _error!, kind: BannerKind.error),
        if (codes != null)
          SettingsSection(
            title: s.setSaveTitle,
            text: s.setSaveText,
            children: [
              RecoveryCodes(
                codes,
                onDone: () {
                  showTapishSnack(context, s.twoStepIsOn);
                  context.go(Routes.security);
                },
              ),
            ],
          )
        else if (app != null)
          SettingsSection(
            title: s.setAddTitle,
            text: s.setAddText,
            children: [
              if (sample != null) TapishBanner(title: s.sampleMail(sample)),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: QrPicture(app.address),
              ),
              if (phone)
                TapishButton(
                  label: s.setOpenApp,
                  kind: ButtonKind.secondary,
                  onPressed: () => unawaited(
                    ref.read(openLinkProvider)(Uri.parse(app.address)),
                  ),
                ),
              CopyLine(label: s.setKey, text: AuthRules.inGroups(app.key)),
              CodeField(
                label: s.setCode,
                controller: _code,
                error: _codeError,
                enabled: !_busy,
                onDone: _finish,
              ),
              OnlineButton(
                label: s.twoStepTurnOn,
                busy: _busy,
                onPressed: _finish,
              ),
            ],
          )
        else
          SettingsSection(
            title: s.setAppTitle,
            text: s.setAppText,
            children: [
              OnlineButton(label: s.goNext, busy: _busy, onPressed: _start),
            ],
          ),
      ],
    );
  }
}

/// Codes that are shown once, with ways to keep them.
class RecoveryCodes extends ConsumerStatefulWidget {
  const RecoveryCodes(this.codes, {required this.onDone, super.key});

  final List<String> codes;
  final VoidCallback onDone;

  @override
  ConsumerState<RecoveryCodes> createState() => _RecoveryCodesState();
}

class _RecoveryCodesState extends ConsumerState<RecoveryCodes> {
  bool _saved = false;
  bool _busy = false;

  Future<void> _done() async {
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider)!.keepRecoveryCodes();
      if (!mounted) return;
      ref.invalidate(securityProvider);
      widget.onDone();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      showTapishSnack(
        context,
        problemText(Strings.of(context), failure.problem),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final all = widget.codes.join('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s3,
      children: [
        Container(
          padding: const EdgeInsets.all(TapishSpace.s4),
          decoration: BoxDecoration(
            color: c.bg2,
            borderRadius: BorderRadius.circular(TapishRadius.md),
          ),
          child: Wrap(
            spacing: TapishSpace.s6,
            runSpacing: TapishSpace.s2,
            children: [
              for (final code in widget.codes)
                ConstrainedBox(
                  // Two even columns.
                  constraints: const BoxConstraints(minWidth: 180),
                  child: SelectableText(
                    code,
                    style: TapishType.numeralMd.copyWith(color: c.ink),
                  ),
                ),
            ],
          ),
        ),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: s.setCopyAll,
              kind: ButtonKind.secondary,
              onPressed: () => unawaited(copyText(context, all)),
            ),
            TapishButton(
              label: s.setDownload,
              kind: ButtonKind.secondary,
              onPressed: () => unawaited(
                ref.read(saveFileProvider)(
                  'tapish-recovery-codes.txt',
                  utf8.encode('${s.setFile}\n\n$all\n'),
                  'text/plain',
                ),
              ),
            ),
          ],
        ),
        TapishCheck(
          label: s.setSaved,
          value: _saved,
          onChanged: (on) => setState(() => _saved = on),
        ),
        OnlineButton(
          label: s.setDone,
          busy: _busy,
          onPressed: _saved ? _done : null,
        ),
      ],
    );
  }
}

/// Always dark on light, also at night: some cameras read nothing else.
class QrPicture extends StatelessWidget {
  const QrPicture(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    label: Strings.of(context).setQr,
    image: true,
    child: CustomPaint(size: const Size.square(208), painter: _QrPainter(text)),
  );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.text)
    : _image = QrImage(
        QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.M),
      );

  final String text;
  final QrImage _image;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    // The standard asks for a rim of four squares.
    final count = _image.moduleCount;
    final side = size.width / (count + 8);
    final dark = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var x = 0; x < count; x++) {
      for (var y = 0; y < count; y++) {
        if (_image.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH((x + 4) * side, (y + 4) * side, side, side),
            dark,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.text != text;
}
