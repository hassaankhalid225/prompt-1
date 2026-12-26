import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/platform/app_version.dart';
import 'package:tapish/core/platform/platform_name.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/support/presentation/support_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// A message to support. Someone who is not signed in gives an address.
class ContactForm extends ConsumerStatefulWidget {
  const ContactForm({super.key, this.about});

  /// The title of an article that did not help.
  final String? about;

  @override
  ConsumerState<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends ConsumerState<ContactForm> {
  late final _words = TextEditingController(
    text: switch (widget.about) {
      final about? => '“$about”: ',
      _ => null,
    },
  );
  final _address = TextEditingController();
  late SupportTopic _topic = widget.about == null
      ? SupportTopic.problem
      : SupportTopic.howto;
  String? _wordsError;
  String? _addressError;
  String? _error;
  String? _sent;
  bool _busy = false;

  @override
  void dispose() {
    _words.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final s = Strings.of(context);
    final signedIn = ref.read(accountProvider) != null;
    final address = AuthRules.cleanEmail(_address.text);
    setState(() {
      _error = null;
      _wordsError = _words.text.trim().length < 10 ? s.helpTooShort : null;
      _addressError = signedIn || AuthRules.isEmail(address)
          ? null
          : s.helpAddressWrong;
    });
    if (_busy || _wordsError != null || _addressError != null) return;
    setState(() => _busy = true);
    try {
      final number = await ref
          .read(supportServerProvider)!
          .ask(
            _topic,
            _words.text,
            address: signedIn ? null : address,
            workspaceId: signedIn
                ? ref.read(myWorkspaceProvider).value?.id
                : null,
            about: {'version': appVersion, 'platform': platformName},
          );
      if (!mounted) return;
      _words.clear();
      setState(() => _sent = number);
      if (signedIn) ref.invalidate(ticketsProvider);
    } on SyncFailure catch (failure) {
      if (mounted) setState(() => _error = supportProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final account = ref.watch(accountProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s4,
      children: [
        if (_sent case final number?)
          TapishBanner(title: s.helpSent(number), text: s.helpSentText),
        if (_error case final error?)
          TapishBanner(title: error, kind: BannerKind.error),
        ChoiceField<SupportTopic>(
          label: s.helpTopic,
          value: _topic,
          options: {
            for (final topic in SupportTopic.values) topic: topicWord(s, topic),
          },
          onPicked: (topic) => setState(() => _topic = topic),
        ),
        if (account == null)
          TapishField(
            label: s.email,
            controller: _address,
            keyboard: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            error: _addressError,
          ),
        TapishField(
          label: s.helpWords,
          controller: _words,
          lines: 6,
          error: _wordsError,
        ),
        Text(
          account == null ? s.helpAlong : s.helpAlongSignedIn(account.email),
          style: TapishType.bodySm.copyWith(color: c.ink2),
        ),
        OnlineButton(label: s.helpSend, busy: _busy, onPressed: _send),
      ],
    );
  }
}

/// The form for someone who is not signed in.
class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return AuthPage(
      title: s.helpTitle,
      text: s.helpText,
      children: [
        const ContactForm(),
        const SizedBox(height: TapishSpace.s3),
        TapishButton(
          label: s.goBack,
          kind: ButtonKind.ghost,
          expand: true,
          onPressed: () => context.go(Routes.signIn),
        ),
      ],
    );
  }
}
