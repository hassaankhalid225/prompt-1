import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/support/presentation/contact_form.dart';
import 'package:tapish/features/support/presentation/support_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Help from a person: a new message and the earlier ones.
class HelpWriteScreen extends ConsumerWidget {
  const HelpWriteScreen({super.key, this.about});

  /// The article that did not help.
  final String? about;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final now = DateTime.now();
    final found = ref.watch(ticketsProvider);
    final all = found.value;
    return SettingsPage(
      title: s.messagePerson,
      text: s.helpText,
      backTo: Routes.help,
      backLabel: s.helpTitle,
      children: [
        ContactForm(about: about),
        if (all == null || all.isNotEmpty)
          SettingsSection(
            title: s.helpMine,
            children: [
              if (all == null)
                if (found.hasError)
                  StateMessage(
                    title: s.couldNotLoad,
                    action: s.tryAgain,
                    onAction: () => ref.invalidate(ticketsProvider),
                  )
                else
                  ListSkeleton(label: s.startLoading)
              else
                Column(
                  children: [
                    for (final t in all)
                      MenuRow(
                        icon: TapishIcons.help,
                        label: s.auditNamed(t.ref, topicWord(s, t.topic)),
                        detail: [
                          if (t.closed)
                            s.helpClosed
                          else if (t.answered)
                            s.helpAnswered
                          else
                            s.helpWaiting,
                          momentWords(
                            s,
                            f,
                            t.replies.lastOrNull?.at ?? t.at,
                            now,
                          ),
                        ].join(' · '),
                        onPressed: () => context.go(Routes.helpMessage(t.id)),
                      ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

/// One conversation with support.
class HelpMessageScreen extends ConsumerStatefulWidget {
  const HelpMessageScreen(this.id, {super.key});

  final String id;

  @override
  ConsumerState<HelpMessageScreen> createState() => _HelpMessageScreenState();
}

class _HelpMessageScreenState extends ConsumerState<HelpMessageScreen> {
  final _words = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final s = Strings.of(context);
    if (_busy) return;
    if (_words.text.trim().isEmpty) {
      return setState(() => _error = s.helpEmpty);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(supportServerProvider)!.answer(widget.id, _words.text);
      if (!mounted) return;
      _words.clear();
      ref.invalidate(ticketsProvider);
      showTapishSnack(context, s.helpAnswerSent);
    } on SyncFailure catch (failure) {
      if (mounted) setState(() => _error = supportProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final found = ref.watch(ticketsProvider);
    final ticket = found.value?.where((t) => t.id == widget.id).firstOrNull;
    Widget said(String who, String words, DateTime at) => TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s1,
        children: [
          Text(
            [who, momentWords(s, f, at, now)].join(' · '),
            style: TapishType.caption.copyWith(color: c.ink2),
          ),
          SelectableText(words, style: TapishType.body.copyWith(color: c.ink)),
        ],
      ),
    );
    return SettingsPage(
      title: ticket?.ref ?? s.helpTitle,
      text: ticket == null ? null : topicWord(s, ticket.topic),
      backTo: Routes.helpWrite,
      backLabel: s.messagePerson,
      children: [
        if (ticket == null)
          if (found.isLoading)
            ListSkeleton(label: s.startLoading)
          else if (found.hasError)
            StateMessage(
              title: s.couldNotLoad,
              action: s.tryAgain,
              onAction: () => ref.invalidate(ticketsProvider),
            )
          else
            StateMessage(title: s.helpGone)
        else ...[
          said(s.helpYou, ticket.words, ticket.at),
          for (final SupportReply(:staff, :words, :at) in ticket.replies)
            said(staff == null ? s.helpYou : s.helpFrom(staff), words, at),
          TapishField(
            label: s.helpAnswer,
            controller: _words,
            lines: 4,
            error: _error,
          ),
          OnlineButton(label: s.helpSend, busy: _busy, onPressed: _send),
        ],
      ],
    );
  }
}
