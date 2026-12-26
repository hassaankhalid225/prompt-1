import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/assistant/presentation/assistant_words.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Opens a record that an answer names.
void openAbout(BuildContext context, About about, Desk? desk) {
  final place = desk == null ? null : placeOf(about, desk);
  if (place == null) {
    showTapishSnack(context, Strings.of(context).astGone);
  } else {
    context.go(place);
  }
}

/// AST-05.
Future<void> showUsed(BuildContext context, List<About> used, Desk? desk) {
  final groups = <String, List<About>>{};
  for (final about in used) {
    groups
        .putIfAbsent(groupName(Strings.of(context), about.kind), () => [])
        .add(about);
  }
  return showTapishDialog<void>(context, (dialog) {
    final s = Strings.of(dialog);
    return TapishDialog(
      title: s.astUsedTitle,
      actions: [
        TapishButton(
          label: s.close,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(dialog),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: name, value: all) in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: TapishSpace.s3),
              child: Overline(name),
            ),
            for (final about in all)
              MenuRow(
                label: about.title,
                icon: kindIcon(about.kind),
                detail: desk != null && placeOf(about, desk) == null
                    ? s.astDeleted
                    : null,
                onPressed: () {
                  Navigator.pop(dialog);
                  openAbout(context, about, desk);
                },
              ),
          ],
        ],
      ),
    );
  });
}

/// AST-06, for an answer that was not good.
class RateAnswer extends ConsumerStatefulWidget {
  const RateAnswer(this.message, {super.key});

  final ChatMessage message;

  @override
  ConsumerState<RateAnswer> createState() => _RateAnswerState();
}

class _RateAnswerState extends ConsumerState<RateAnswer> {
  late final Set<String> _reasons = {
    for (final r
        in widget.message.fields['rating_reasons'] as List? ?? const [])
      '$r',
  };
  late final _words = TextEditingController(
    text: widget.message.fields['rating_words'] as String? ?? '',
  );
  late bool _shared = widget.message.fields['shared'] == true;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.rateTitle,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.sendIt,
          onPressed: () async {
            await ref
                .read(chatChangesProvider)
                ?.rate(
                  widget.message.id,
                  -1,
                  reasons: [..._reasons],
                  words: _words.text.trim(),
                  shared: _shared,
                );
            if (context.mounted) Navigator.pop(context, true);
          },
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          for (final (key, words) in [
            ('facts', s.rateFacts),
            ('records', s.rateRecords),
            ('misunderstood', s.rateMisunderstood),
            ('long', s.rateLong),
            ('untrue', s.rateUntrue),
            ('unasked', s.rateUnasked),
            ('other', s.rateOther),
          ])
            TapishCheck(
              label: words,
              value: _reasons.contains(key),
              onChanged: (on) =>
                  setState(() => on ? _reasons.add(key) : _reasons.remove(key)),
            ),
          TapishField(
            label: s.rateMore,
            controller: _words,
            lines: 3,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
          ),
          TapishCheck(
            label: s.rateShare,
            value: _shared,
            onChanged: (on) => setState(() => _shared = on),
          ),
          Text(
            s.rateShareText,
            style: TapishType.caption.copyWith(color: context.colors.ink2),
          ),
        ],
      ),
    );
  }
}

/// AST-08.
class AboutAssistant extends ConsumerWidget {
  const AboutAssistant({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final ai = ref.watch(aiStateProvider).value;
    final most = ai?.limits['messages'];
    return TapishDialog(
      title: s.astAbout,
      actions: [
        TapishButton(
          label: s.aiSettings,
          kind: ButtonKind.ghost,
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.pop(context);
            router.go(Routes.ai);
          },
        ),
        TapishButton(
          label: s.close,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          for (final (title, text) in [
            (s.astCanLook, s.astCanLookText),
            (s.astCanPrepare, s.astCanPrepareText),
            (s.astNever, s.astNeverText),
            (s.astSent, s.astSentText),
            if (most != null && !(ai?.sample ?? false))
              (s.astMonth, s.astMonthText(f.integer(most))),
            (s.astWrong, s.astWrongText),
          ])
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s1,
              children: [
                Text(title, style: TapishType.label.copyWith(color: c.ink)),
                Text(text, style: TapishType.bodySm.copyWith(color: c.ink2)),
              ],
            ),
        ],
      ),
    );
  }
}
