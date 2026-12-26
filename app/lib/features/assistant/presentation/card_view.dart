import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/assistant/presentation/assistant_words.dart';
import 'package:tapish/features/assistant/presentation/card_actions.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart' show dayText;
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// AST-03 and AST-10: one prepared change. Nothing happens before the person
/// presses its button.
class CardView extends ConsumerStatefulWidget {
  const CardView(this.card, {super.key});

  final ChatCard card;

  @override
  ConsumerState<CardView> createState() => _CardViewState();
}

class _CardViewState extends ConsumerState<CardView> {
  bool _saving = false;
  bool _failed = false;

  ChatCard get _card => widget.card;

  Future<void> _confirm(Desk desk) async {
    setState(() {
      _saving = true;
      _failed = false;
    });
    var worked = false;
    try {
      worked = await confirmCard(context, ref, _card, desk);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = !worked;
        });
      }
    }
  }

  Future<void> _edit() async {
    final values = await showTapishDialog<Json>(
      context,
      (_) => EditCard(_card),
    );
    if (values == null) return;
    await ref.read(chatChangesProvider)?.editCard(_card.id, values);
  }

  /// What came of it, and where to see it.
  (String, String?)? _end(Strings s, CardKind kind, Desk? desk) {
    if (_card.state == CardState.waiting) {
      return _card.isOld(DateTime.now()) ? (s.cardExpired, null) : null;
    }
    if (_card.state == CardState.cancelled) return (s.cardCancelled, null);
    if (_card.state == CardState.outdated) return (s.cardOutdated, null);
    final id = _card.resultId;
    final about = _card.about;
    return (
      cardDone(s, kind),
      switch (kind) {
        CardKind.automation when id != null => Routes.automation(id),
        CardKind.invoice when id != null && desk?.paper(id) != null =>
          Routes.paper(desk!.paper(id)!),
        CardKind.proposal => Routes.proposal(about!.id),
        CardKind.copy => null,
        _ when about != null && desk != null => placeOf(about, desk),
        CardKind.task => Routes.tasks,
        _ => null,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final desk = ref.watch(deskProvider);
    final kind = _card.kind;
    if (kind == null) return const SizedBox.shrink();
    final online =
        ref.watch(demoProvider) || (ref.watch(onlineProvider).value ?? true);
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? false;
    final allowed = kind != CardKind.automation || manages;
    final end = _end(s, kind, desk);
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    final body = TapishType.body.copyWith(color: c.ink);
    final links = linksIn(cardText(_card));
    final about = _card.about;
    final place = about == null || desk == null ? null : placeOf(about, desk);
    return Semantics(
      container: true,
      child: TapishCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s3,
          children: [
            Semantics(
              header: true,
              child: Text(
                cardTitle(s, f, _card),
                style: TapishType.heading.copyWith(color: c.ink),
              ),
            ),
            if (about != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: WordChip(
                  text: about.title,
                  icon: kindIcon(about.kind),
                  onPressed: place == null ? null : () => context.go(place),
                ),
              ),
            for (final line in cardLines(s, f, _card, desk)) _Line(line),
            if (_card.edited) Overline(s.cardEdited),
            if (end == null) ...[
              for (final also in cardAlso(s, _card, desk))
                Text(also, style: small),
              if (links.isNotEmpty)
                Text(s.cardLinks(links.join('\n')), style: small),
              if (_card.linksRemoved > 0)
                Text(s.cardLinksOut(_card.linksRemoved), style: small),
              if (_card.readFrom case final source?)
                TapishBanner(
                  kind: BannerKind.warning,
                  title: s.cardReadFrom(source),
                ),
              if (_failed)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    s.cardFailed,
                    style: TapishType.bodySm.copyWith(color: c.crimson),
                  ),
                ),
              if (!allowed)
                Text(s.cardNotAllowed, style: small)
              else if (!online)
                Text(s.cardOffline, style: small),
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  TapishButton(
                    label: cardButton(s, kind),
                    loading: _saving,
                    loadingLabel: s.astSaving,
                    onPressed: desk == null || !online || !allowed
                        ? null
                        : () => _confirm(desk),
                  ),
                  if (kind.canEdit)
                    TapishButton(
                      label: s.cardEdit,
                      kind: ButtonKind.secondary,
                      onPressed: _saving ? null : _edit,
                    ),
                  TapishButton(
                    label: s.cancel,
                    kind: ButtonKind.ghost,
                    onPressed: _saving
                        ? null
                        : () => ref
                              .read(chatChangesProvider)
                              ?.decide(_card.id, CardState.cancelled),
                  ),
                ],
              ),
            ] else
              Row(
                spacing: TapishSpace.s2,
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        end.$1,
                        style: body.copyWith(
                          fontVariations: const [FontVariation('wght', 600)],
                        ),
                      ),
                    ),
                  ),
                  if (end.$2 case final path?)
                    TapishButton(
                      label: s.open,
                      kind: ButtonKind.ghost,
                      onPressed: () => context.go(path),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatefulWidget {
  const _Line(this.line);

  final CardLine line;

  @override
  State<_Line> createState() => _LineState();
}

class _LineState extends State<_Line> {
  bool _all = false;

  static bool _isLong(String text) =>
      text.length > 360 || '\n'.allMatches(text).length > 5;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final (:name, :before, :now) = widget.line;
    final body = TapishType.body.copyWith(color: c.ink);
    final folds = _isLong(now) && !_all;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(name, style: TapishType.caption.copyWith(color: c.ink2)),
        if (before != null)
          Text(s.cardFromTo(before, now), style: body)
        else
          Text(
            now,
            style: body,
            maxLines: folds ? 6 : null,
            overflow: folds ? TextOverflow.ellipsis : null,
          ),
        if (folds)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.showAll,
              kind: ButtonKind.ghost,
              onPressed: () => setState(() => _all = true),
            ),
          ),
      ],
    );
  }
}

/// AST-04. Gives back the changed values; the card still needs its button.
class EditCard extends StatefulWidget {
  const EditCard(this.card, {super.key});

  final ChatCard card;

  @override
  State<EditCard> createState() => _EditCardState();
}

class _EditCardState extends State<EditCard> {
  late final Json _values = {...widget.card.values};
  late final Map<String, TextEditingController> _texts = {
    for (final key in const ['title', 'notes', 'subject', 'body'])
      if (_values.containsKey(key))
        key: TextEditingController(text: '${_values[key] ?? ''}'),
    if (widget.card.kind == CardKind.proposal)
      'points': TextEditingController(
        text: (_values['points'] as List? ?? const []).join('\n'),
      ),
  };
  String? _missing;
  bool _badDay = false;

  @override
  void dispose() {
    for (final text in _texts.values) {
      text.dispose();
    }
    super.dispose();
  }

  DateTime? _day(String key) => DateTime.tryParse('${_values[key]}');

  void _use() {
    final empty = _texts.entries
        .where(
          (e) =>
              e.key != 'notes' &&
              e.key != 'points' &&
              e.value.text.trim().isEmpty,
        )
        .firstOrNull;
    final until = _day('until');
    setState(() {
      _missing = empty?.key;
      _badDay = until != null && !until.isAfter(DateTime.now());
    });
    if (empty != null || _badDay) return;
    Navigator.pop(context, {
      ..._values,
      for (final MapEntry(:key, :value) in _texts.entries)
        key: key == 'points'
            ? [
                for (final line in value.text.split('\n'))
                  if (line.trim().isNotEmpty) line.trim(),
              ]
            : value.text.trim(),
    });
  }

  Widget _field(String key, String label, {int lines = 1, int most = 200}) =>
      TapishField(
        label: label,
        controller: _texts[key],
        lines: lines,
        error: _missing == key ? Strings.of(context).cardMissing : null,
        inputFormatters: [LengthLimitingTextInputFormatter(most)],
      );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    void day(String key, DateTime? to) => setState(() {
      _values[key] = to == null ? null : dayText(to);
    });
    return TapishDialog(
      title: s.cardEditTitle,
      actions: [
        TapishButton(
          label: s.cardBackToIt,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(label: s.cardUse, onPressed: _use),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          if (_texts.containsKey('title')) _field('title', s.cardTaskField),
          if (_values.containsKey('due_on'))
            DateField(
              label: s.dueDate,
              value: _day('due_on'),
              onChanged: (to) => day('due_on', to),
            ),
          if (_texts.containsKey('notes'))
            _field('notes', s.notes, lines: 3, most: 2000),
          if (_values['done'] case final bool done)
            TapishCheck(
              label: s.cardDoneField,
              value: done,
              onChanged: (to) => setState(() => _values['done'] = to),
            ),
          if (_values['stage'] case final String stage)
            ChoiceField<LeadStage>(
              label: s.cardStageField,
              value: LeadStage.values.asNameMap()[stage],
              options: {
                for (final to in LeadStage.values)
                  if (to.isOpen || to == LeadStage.fresh) to: to.word(s),
              },
              onPicked: (to) => setState(() => _values['stage'] = to.name),
            ),
          if (_values.containsKey('until')) ...[
            DateField(
              label: s.cardBack,
              value: _day('until'),
              needed: true,
              onChanged: (to) => day('until', to),
            ),
            if (_badDay)
              Text(
                s.cardFuture,
                style: TapishType.caption.copyWith(
                  color: context.colors.crimson,
                ),
              ),
          ],
          if (_texts.containsKey('subject'))
            _field('subject', s.cardSubjectField),
          if (_texts.containsKey('body'))
            _field('body', s.cardText, lines: 8, most: 10000),
          if (_texts.containsKey('points'))
            TapishField(
              label: s.cardPoints,
              help: s.cardPointsHelp(Brief.mostPoints),
              controller: _texts['points'],
              lines: 5,
            ),
        ],
      ),
    );
  }
}
