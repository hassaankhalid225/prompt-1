import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/data/session.dart';
import 'package:tapish/features/assistant/domain/answer_text.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/assistant/presentation/answer_sheets.dart';
import 'package:tapish/features/assistant/presentation/answer_view.dart';
import 'package:tapish/features/assistant/presentation/assistant_words.dart';
import 'package:tapish/features/assistant/presentation/card_view.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/presentation/ai_help.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';
import 'package:uuid/uuid.dart';

/// AST-01.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key, this.chatId, this.aboutKind, this.aboutId});

  /// Null for a new conversation.
  final String? chatId;

  /// The record it was opened from.
  final String? aboutKind;
  final String? aboutId;

  static const mostMessages = 40;
  static const mostCharacters = 2000;

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  late final String _chat = widget.chatId ?? const Uuid().v4();
  final _words = TextEditingController();
  final _focus = FocusNode();
  bool _aboutGone = false;
  bool _refusedAi = false;

  @override
  void dispose() {
    _words.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _withoutAi() =>
      ref.read(assistantServerProvider) == null ||
      (ref.read(aiStateProvider).value?.sample ?? false);

  Future<void> _send(String words, About? about) async {
    if (words.trim().isEmpty ||
        words.trim().length > AssistantScreen.mostCharacters) {
      return;
    }
    // What answers from fixed rules sends nothing to an AI.
    if (!_withoutAi() && !await askForAi(context, ref)) {
      if (mounted) setState(() => _refusedAi = true);
      return;
    }
    if (!mounted) return;
    _words.clear();
    final session = ref.read(assistantSessionProvider(_chat).notifier);
    unawaited(session.ask(words, about: about));
    // From here on the conversation has an address of its own.
    if (widget.chatId == null) context.go(Routes.chat(_chat));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final all = ref.watch(chatMessagesProvider);
    final cards = ref.watch(chatCardsProvider).value ?? const <ChatCard>[];
    final turn = ref.watch(assistantSessionProvider(_chat));
    final desk = ref.watch(deskProvider);
    final workspace = ref.watch(myWorkspaceProvider).value;
    final ai = ref.watch(aiStateProvider).value;
    final demo = ref.watch(demoProvider);
    final sample =
        ref.watch(assistantServerProvider) == null || (ai?.sample ?? false);
    final online = demo || (ref.watch(onlineProvider).value ?? true);
    final messages = [
      for (final m in all.value ?? const <ChatMessage>[])
        if (m.chatId == _chat) m,
    ]..sort((a, b) => a.at.compareTo(b.at));
    ref.listen(assistantSessionProvider(_chat), (before, now) {
      if ((before?.busy ?? false) && !now.busy) _focus.requestFocus();
    });

    final asked = turn.asked;
    final waits =
        asked != null && !messages.any((m) => m.id == asked.id && m.isMine);
    final about = _aboutGone
        ? null
        : messages.isEmpty && !waits
        ? (desk == null
              ? null
              : aboutFrom(widget.aboutKind, widget.aboutId, desk))
        : waits
        ? asked.about
        : messages
              .lastWhere((m) => m.isMine, orElse: () => messages.last)
              .about;
    final most = sample ? null : ai?.limits['messages'];
    final used = ai?.used['messages'] ?? 0;

    Widget note(String text, {Widget? action, bool live = false}) => Semantics(
      liveRegion: live,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s2,
          children: [
            Text(text, style: TapishType.body.copyWith(color: c.ink2)),
            ?action,
          ],
        ),
      ),
    );

    Widget foot() {
      final stops = sample || ai == null ? null : askingStops(s, f, ai);
      if (!sample && !(workspace?.aiHelp ?? true) && _refusedAi) {
        return note(
          s.astNeedsAi,
          action: TapishButton(
            label: s.aiTurnOn,
            onPressed: () async {
              if (await askForAi(context, ref) && mounted) {
                setState(() => _refusedAi = false);
              }
            },
          ),
        );
      }
      if (stops != null) return note(stops);
      if (most != null && used >= most) {
        final team = PlanName.parse(ai!.plan) == PlanName.team;
        return note(
          limitCard(s, f, ai, most, manages: workspace?.manages ?? false),
          action: team
              ? null
              : TapishButton(
                  label: s.astSeePlans,
                  onPressed: () => context.go(Routes.plans),
                ),
        );
      }
      if (messages.length >= AssistantScreen.mostMessages && !turn.busy) {
        return note(
          s.astFull,
          action: TapishButton(
            label: s.astNew,
            onPressed: () => context.go(Routes.assistant),
          ),
        );
      }
      return _Input(
        controller: _words,
        focus: _focus,
        busy: turn.busy,
        enabled: online && desk != null,
        onSend: () => _send(_words.text, about),
        onStop: ref.read(assistantSessionProvider(_chat).notifier).stop,
        lines: [
          if (!online)
            s.astOffline
          else ...[
            if (sample) s.astSampleLine else s.astMistakes,
            if (most != null && most - used <= most * 0.2)
              s.astLeft(f.integer(most - used), f.integer(most)),
          ],
        ],
      );
    }

    // The newest stands at the foot, and the list keeps it in view.
    final rows = <Widget>[
      for (final m in messages)
        if (m.isMine)
          _Question(m.body)
        else
          _Answer(
            key: ValueKey(m.id),
            message: m,
            cards: [
              for (final card in cards)
                if (card.messageId == m.id) card,
            ],
            desk: desk,
          ),
      if (waits) _Question(asked.words),
      if (turn.busy)
        _Working(turn)
      else if (turn.problem case final problem?
          when waits || (messages.lastOrNull?.isMine ?? true))
        if (noAnswer(s, problem) case (final words, final again))
          note(
            words,
            live: true,
            action: again
                ? TapishButton(
                    label: s.tryAgain,
                    kind: ButtonKind.secondary,
                    onPressed: online
                        ? ref
                              .read(assistantSessionProvider(_chat).notifier)
                              .again
                        : null,
                  )
                : null,
          ),
    ];
    final empty = all.hasValue && rows.isEmpty;
    // With large text or little height the tools scroll away with the rest.
    final tight =
        MediaQuery.textScalerOf(context).scale(10) > 13 ||
        MediaQuery.sizeOf(context).height < 560;
    final header = ScreenHeader(
      title: sample ? s.astSampleName : s.assistant,
      backLabel: WindowSize.of(context).hasSidebar ? null : s.more,
      onBack: WindowSize.of(context).hasSidebar
          ? null
          : () => context.go(Routes.more),
    );
    Widget tools(double sides) => Padding(
      padding: EdgeInsets.symmetric(horizontal: sides),
      child: Wrap(
        spacing: TapishSpace.s2,
        children: [
          WordChip(
            text: s.astNew,
            icon: TapishIcons.plus,
            onPressed: rows.isEmpty ? null : () => context.go(Routes.assistant),
          ),
          WordChip(
            text: s.history,
            icon: TapishIcons.time,
            onPressed: () => context.go(Routes.chats),
          ),
          WordChip(
            text: s.astAboutWord,
            icon: TapishIcons.info,
            onPressed: () =>
                showTapishDialog<void>(context, (_) => const AboutAssistant()),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!tight) header,
        if (!tight) tools(TapishSpace.s4),
        Expanded(
          child: !all.hasValue
              ? SingleChildScrollView(
                  child: ListSkeleton(label: s.startLoading, rows: 3),
                )
              : _Column(
                  child: empty
                      ? ListView(
                          padding: const EdgeInsets.all(TapishSpace.s4),
                          children: [
                            if (tight) ...[
                              header,
                              tools(0),
                              const SizedBox(height: TapishSpace.s3),
                            ],
                            Text(
                              s.astEmpty,
                              style: TapishType.bodyLg.copyWith(color: c.ink),
                            ),
                            const SizedBox(height: TapishSpace.s3),
                            for (final prompt in firstPrompts(s, about))
                              MenuRow(
                                label: prompt,
                                icon: TapishIcons.chevronEnd,
                                onPressed: online && desk != null
                                    ? () => _send(prompt, about)
                                    : null,
                              ),
                          ],
                        )
                      : ListView(
                          reverse: true,
                          padding: const EdgeInsets.all(TapishSpace.s4),
                          children: [
                            ...rows.reversed,
                            if (tight) ...[tools(0), header],
                          ],
                        ),
                ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height / 2,
          ),
          child: SingleChildScrollView(
            child: _Column(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  TapishSpace.s4,
                  TapishSpace.s2,
                  TapishSpace.s4,
                  TapishSpace.s3 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: TapishSpace.s2,
                  children: [
                    if (about != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: PickChip(
                          text: s.astAboutRecord(about.title),
                          removes: true,
                          spoken: s.astAboutRemove(about.title),
                          onPressed: () => setState(() => _aboutGone = true),
                        ),
                      ),
                    foot(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Keeps lines short enough to read.
class _Column extends StatelessWidget {
  const _Column({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.topStart,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: child,
    ),
  );
}

class _Input extends StatelessWidget {
  const _Input({
    required this.controller,
    required this.focus,
    required this.busy,
    required this.enabled,
    required this.onSend,
    required this.onStop,
    required this.lines,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final bool busy;
  final bool enabled;
  final VoidCallback onSend;
  final VoidCallback onStop;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    const most = AssistantScreen.mostCharacters;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final length = controller.text.trim().length;
        final ready = enabled && !busy && length > 0 && length <= most;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s2,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: TapishSpace.s2,
              children: [
                Expanded(
                  child: Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    onKeyEvent: (_, event) {
                      final enter =
                          event.logicalKey == LogicalKeyboardKey.enter &&
                          !HardwareKeyboard.instance.isShiftPressed &&
                          !controller.value.isComposingRangeValid;
                      if (!enter) return KeyEventResult.ignored;
                      if (event is KeyDownEvent && ready) onSend();
                      return KeyEventResult.handled;
                    },
                    child: TapishField(
                      label: s.astMessage,
                      showLabel: false,
                      hint: s.astHint,
                      controller: controller,
                      focusNode: focus,
                      enabled: enabled,
                      lines: 2,
                      error: length > most
                          ? s.astTooLong(f.integer(length), f.integer(most))
                          : null,
                    ),
                  ),
                ),
                if (busy)
                  TapishButton(
                    label: s.astStop,
                    icon: TapishIcons.stop,
                    kind: ButtonKind.secondary,
                    onPressed: onStop,
                  )
                else
                  TapishButton(
                    label: s.sendIt,
                    icon: TapishIcons.send,
                    onPressed: ready ? onSend : null,
                  ),
              ],
            ),
            for (final line in lines)
              Text(line, style: TapishType.caption.copyWith(color: c.ink2)),
          ],
        );
      },
    );
  }
}

class _Question extends StatelessWidget {
  const _Question(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          margin: const EdgeInsetsDirectional.only(start: TapishSpace.s8),
          padding: const EdgeInsets.symmetric(
            horizontal: TapishSpace.s4,
            vertical: TapishSpace.s3,
          ),
          decoration: BoxDecoration(
            color: c.surfacePressed,
            borderRadius: BorderRadius.circular(TapishRadius.lg),
          ),
          child: SelectableText(
            words,
            style: TapishType.bodyLg.copyWith(color: c.ink),
          ),
        ),
      ),
    );
  }
}

class _Answer extends ConsumerWidget {
  const _Answer({
    required this.message,
    required this.cards,
    required this.desk,
    super.key,
  });

  final ChatMessage message;
  final List<ChatCard> cards;
  final Desk? desk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final changes = ref.watch(chatChangesProvider);
    final small = TapishType.caption.copyWith(color: c.ink2);

    Future<void> copy() async {
      try {
        await Clipboard.setData(ClipboardData(text: plainAnswer(message.body)));
        if (context.mounted) showTapishSnack(context, s.copied);
      } on PlatformException {
        if (context.mounted) showTapishSnack(context, s.copyFailed);
      }
    }

    Future<void> rate(int to) async {
      if (message.rating == to) {
        await changes?.rate(message.id, null);
        return;
      }
      if (to == 1) {
        await changes?.rate(message.id, 1);
      } else {
        final sent = await showTapishDialog<bool>(
          context,
          (_) => RateAnswer(message),
        );
        if (!(sent ?? false)) return;
      }
      if (context.mounted) showTapishSnack(context, s.rateThanks);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OriginMark(
              message.sample ? s.astSampleAnswer : s.astAnswer,
              ai: !message.sample,
            ),
          ),
          AnswerView(
            message.body,
            onOpen: (about) => openAbout(context, about, desk),
          ),
          if (message.stopped) Text(s.astStopped, style: small),
          for (final card in cards) CardView(card, key: ValueKey(card.id)),
          Wrap(
            spacing: TapishSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (message.used.isNotEmpty)
                WordChip(
                  text: usedWords(s, message.used),
                  icon: TapishIcons.search,
                  onPressed: () => showUsed(context, message.used, desk),
                ),
              WordChip(
                text: s.astCopy,
                icon: TapishIcons.copy,
                onPressed: copy,
              ),
              PickChip(
                text: s.rateGood,
                selected: message.rating == 1,
                onPressed: changes == null ? null : () => rate(1),
              ),
              PickChip(
                text: s.rateBad,
                selected: message.rating == -1,
                onPressed: changes == null ? null : () => rate(-1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The line that says what happens now, and the text as it arrives.
class _Working extends StatefulWidget {
  const _Working(this.turn);

  final Turn turn;

  @override
  State<_Working> createState() => _WorkingState();
}

class _WorkingState extends State<_Working> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final turn = widget.turn;
    final now = DateTime.now();
    final passed = now.difference(turn.startedAt ?? now).inSeconds;
    final still = now.difference(turn.movedAt ?? now).inSeconds;
    final words = switch (turn.phase) {
      Phase.sending => s.sendingWord,
      Phase.looking => lookingWords(s, turn.lookup),
      Phase.writing => s.astWriting,
      Phase.checking => s.astChecking,
      _ => s.astThinking,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          if (turn.text.isNotEmpty)
            ExcludeSemantics(child: AnswerView(turn.text)),
          Row(
            spacing: TapishSpace.s2,
            children: [
              const TapishSpinner(),
              Expanded(
                // The seconds are not read out.
                child: Semantics(
                  liveRegion: true,
                  label: words,
                  excludeSemantics: true,
                  child: Text(
                    passed >= 5 && turn.phase != Phase.checking
                        ? s.astSeconds(words, '$passed')
                        : words,
                    style: TapishType.body.copyWith(color: c.ink2),
                  ),
                ),
              ),
            ],
          ),
          if (still >= 30 && turn.phase != Phase.checking)
            Text(s.astSlow, style: TapishType.bodySm.copyWith(color: c.ink2)),
        ],
      ),
    );
  }
}
