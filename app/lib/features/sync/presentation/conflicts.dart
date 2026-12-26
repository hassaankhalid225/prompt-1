import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lead_engine/lead_engine.dart' show Relationship;
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/format/text_diff.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/my_leads/presentation/lead_words.dart';
import 'package:tapish/features/sync/domain/conflict.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The conflict notices of the last 30 days, newest first.
final StreamProvider<List<Conflict>> conflictsProvider =
    StreamProvider.autoDispose<List<Conflict>>((ref) {
      final device = ref.watch(deviceProvider);
      if (device == null) return const Stream.empty();
      final me = ref.watch(accountProvider.select((a) => a?.id));
      return device.store
          .watchConflicts(device.workspaceId)
          .map(
            (all) => [
              for (final conflict in all.map((c) => Conflict.of(c, me: me)))
                if (conflict.onDevice &&
                    DateTime.now().difference(conflict.keptAt) < Conflict.kept)
                  conflict,
            ],
          );
    });

extension ConflictWords on Conflict {
  String sentence(Strings s) {
    final what = table == SyncTable.notes
        ? s.conflictNote(title)
        : s.conflictField(_fieldName(s), title);
    return switch (side) {
      ConflictSide.bothMine => s.conflictTwoDevices(what),
      ConflictSide.mineLost => s.conflictLost(keptName ?? s.someone, what),
      ConflictSide.mineKept => s.conflictWon(lostName ?? s.someoneElse, what),
    };
  }

  String restoreWords(Strings s) => switch (side) {
    ConflictSide.bothMine => s.restoreEarlier,
    ConflictSide.mineLost => s.restoreMine,
    ConflictSide.mineKept => s.restoreTheirs(lostName ?? s.someoneElse),
  };

  String _fieldName(Strings s) => switch (field) {
    'title' => s.fieldTitle,
    'description' => s.fieldAbout,
    'stage' => s.fieldStage,
    'link' => s.fieldLink,
    'client_name' => s.fieldClient,
    'client_company' => s.fieldCompany,
    'client_email' => s.fieldEmail,
    'client_phone' => s.fieldPhone,
    'value' => s.fieldBudget,
    'deadline' => s.fieldDeadline,
    'skills' => s.fieldSkills,
    'tags' => s.fieldTags,
    'relationship' => s.fieldRelationship,
    'client_country' => s.fieldCountry,
    _ => s.fieldOther,
  };

  bool get isLongText => field == 'description' || field == 'body';

  /// A value as the lead shows it.
  String words(BuildContext context, Object? value) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    return switch (value) {
      null || '' || {'minor': null} => s.emptyValue,
      {'minor': final int minor, 'currency': final String currency} => f.money(
        Money(minor, currency),
      ),
      final String stage when field == 'stage' =>
        LeadStage.values.asNameMap()[stage]?.word(s) ?? stage,
      final String day when field == 'deadline' => f.day(DateTime.parse(day)),
      final String known when field == 'relationship' =>
        Relationship.values.asNameMap()[known]?.word(s) ?? known,
      final String code when field == 'client_country' =>
        regions[code]?.$1 ?? code,
      final List<Object?> items => items.join(', '),
      _ => '$value',
    };
  }
}

Future<void> _close(Device device, Conflict conflict) async {
  if (!conflict.open) return;
  await device.change(
    (store) => store.updateRecord(SyncTable.conflicts, conflict.id, {
      'closed_at': DateTime.now().toUtc().toIso8601String(),
    }),
  );
}

/// Gives the field another value again. That is a new change like any other.
Future<void> _restore(
  BuildContext context,
  Device device,
  Conflict conflict,
  Object? value,
) async {
  final s = Strings.of(context);
  final before = conflict.current;
  Future<void> write(Object? value) => device.change(
    (store) => store.updateRecord(
      conflict.table,
      conflict.recordId,
      conflict.asChange(value),
    ),
  );
  await write(value);
  await _close(device, conflict);
  if (!context.mounted) return;
  showTapishSnack(
    context,
    s.restored,
    action: s.undo,
    onAction: () => write(before),
  );
}

/// SYNC-04 on the lead it is about: the newest open notice.
class ConflictBanner extends ConsumerWidget {
  const ConflictBanner({required this.leadId, super.key});

  final String leadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final device = ref.watch(deviceProvider);
    final conflict = (ref.watch(conflictsProvider).value ?? const <Conflict>[])
        .where((c) => c.open && c.leadId == leadId)
        .firstOrNull;
    if (conflict == null || device == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: TapishSpace.s5),
      child: TapishBanner(
        title: conflict.sentence(s),
        action: Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: s.conflictView,
              kind: ButtonKind.secondary,
              onPressed: () => showConflict(context, device, conflict),
            ),
            if (!conflict.isCurrent(conflict.lostValue) &&
                !conflict.recordDeleted)
              TapishButton(
                label: conflict.restoreWords(s),
                kind: ButtonKind.secondary,
                onPressed: () =>
                    _restore(context, device, conflict, conflict.lostValue),
              ),
            TapishButton(
              label: s.closeWord,
              kind: ButtonKind.ghost,
              onPressed: () => _close(device, conflict),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line above the leads while notices are open, except for the lead that
/// is open beside them with its own notice.
class ConflictsLine extends ConsumerWidget {
  const ConflictsLine({super.key, this.besides});

  final String? besides;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final device = ref.watch(deviceProvider);
    final open = [
      for (final conflict
          in ref.watch(conflictsProvider).value ?? const <Conflict>[])
        if (conflict.open && conflict.leadId != besides) conflict,
    ];
    if (open.isEmpty || device == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: TapishSpace.s3),
      child: TapishBanner(
        title: s.conflictsOpen(open.length),
        action: TapishButton(
          label: s.conflictView,
          kind: ButtonKind.secondary,
          onPressed: () => open.length == 1
              ? showConflict(context, device, open.single)
              : context.go(Routes.sync),
        ),
      ),
    );
  }
}

/// The conflicts of the last 30 days, in the sync details.
class RecentConflicts extends ConsumerWidget {
  const RecentConflicts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final f = Formats.of(context);
    final device = ref.watch(deviceProvider);
    final all = ref.watch(conflictsProvider).value ?? const <Conflict>[];
    if (all.isEmpty || device == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: TapishSpace.s8),
        Semantics(
          header: true,
          child: Overline(s.recentConflicts, color: c.ink),
        ),
        for (final conflict in all)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.rule)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TapishSpace.s1,
              children: [
                Text(
                  conflict.sentence(s),
                  style: TapishType.body.copyWith(color: c.ink),
                ),
                Text(
                  f.age(s, DateTime.now().difference(conflict.keptAt)),
                  style: TapishType.bodySm.copyWith(color: c.ink2),
                ),
                TapishButton(
                  label: s.conflictView,
                  kind: ButtonKind.secondary,
                  onPressed: () => showConflict(context, device, conflict),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Both values, who made them and when. Having seen them closes the notice.
Future<void> showConflict(
  BuildContext context,
  Device device,
  Conflict conflict,
) async {
  final chosen = await showTapishDialog<(Object?,)>(
    context,
    (_) => ConflictDialog(conflict),
  );
  if (!context.mounted) return;
  switch (chosen) {
    case null:
      await _close(device, conflict);
    case (final Object? value,) when conflict.recordDeleted && value == null:
      await device.change(
        (store) => store.updateRecord(conflict.table, conflict.recordId, {
          'deleted_at': null,
        }),
      );
      if (context.mounted) context.go(Routes.myLead(conflict.leadId!));
    case (final Object? value,):
      await _restore(context, device, conflict, value);
  }
}

class ConflictDialog extends StatelessWidget {
  const ConflictDialog(this.conflict, {super.key});

  final Conflict conflict;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final (:lost, :kept) = _texts(context);
    final deleted = conflict.recordDeleted;
    final changedAgain =
        !conflict.isCurrent(conflict.lostValue) &&
        !conflict.isCurrent(conflict.keptValue);
    final mine = conflict.side;
    return TapishDialog(
      title: conflict.sentence(s),
      text: deleted ? s.leadSinceDeleted : null,
      actions: [
        if (deleted && conflict.table == SyncTable.leads)
          TapishButton(
            label: s.restoreLead,
            kind: ButtonKind.secondary,
            onPressed: () => Navigator.pop(context, (null,)),
          ),
        TapishButton(
          label: s.closeWord,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          _Version(
            heading: s.conflictReplaced,
            by: mine == ConflictSide.mineKept ? conflict.lostName : s.you,
            at: conflict.lostAt,
            text: lost,
            current: conflict.isCurrent(conflict.lostValue),
            onRestore: deleted
                ? null
                : () => Navigator.pop(context, (conflict.lostValue,)),
          ),
          _Version(
            heading: s.conflictKept,
            by: mine == ConflictSide.mineLost ? conflict.keptName : s.you,
            at: conflict.keptAt,
            text: kept,
            current: conflict.isCurrent(conflict.keptValue),
            onRestore: deleted
                ? null
                : () => Navigator.pop(context, (conflict.keptValue,)),
          ),
          if (changedAgain)
            _Version(
              heading: s.conflictCurrent,
              text: TextSpan(text: conflict.words(context, conflict.current)),
              current: true,
            ),
          if (conflict.isLongText)
            Text(
              '${s.removedWords} ${s.addedWords}',
              style: TapishType.caption.copyWith(color: c.ink2),
            ),
        ],
      ),
    );
  }

  /// For long text, what the later version lacks is struck and what it adds is
  /// underlined.
  ({TextSpan lost, TextSpan kept}) _texts(BuildContext context) {
    final c = context.colors;
    final before = conflict.words(context, conflict.lostValue);
    final after = conflict.words(context, conflict.keptValue);
    if (!conflict.isLongText) {
      return (lost: TextSpan(text: before), kept: TextSpan(text: after));
    }
    final (lost, kept) = compareTexts(before, after);
    TextSpan mark(List<TextPart> parts, TextStyle style) => TextSpan(
      children: [
        for (final part in parts)
          TextSpan(text: part.text, style: part.changed ? style : null),
      ],
    );
    return (
      lost: mark(
        lost,
        TextStyle(color: c.crimson, decoration: TextDecoration.lineThrough),
      ),
      kept: mark(
        kept,
        TextStyle(
          fontVariations: const [FontVariation('wght', 600)],
          decoration: TextDecoration.underline,
          decorationColor: c.ink,
        ),
      ),
    );
  }
}

class _Version extends StatelessWidget {
  const _Version({
    required this.heading,
    required this.text,
    required this.current,
    this.by,
    this.at,
    this.onRestore,
  });

  final String heading;
  final String? by;
  final DateTime? at;
  final TextSpan text;
  final bool current;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final f = Formats.of(context);
    final time = switch (at?.toLocal()) {
      final at? => '${f.day(at)}, ${f.time(at)}',
      null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1,
      children: [
        Overline(heading, color: c.ink),
        if (time != null)
          Text(
            s.conflictBy(by ?? s.someone, time),
            style: TapishType.caption.copyWith(color: c.ink2),
          ),
        Text.rich(text, style: TapishType.bodyLg.copyWith(color: c.ink)),
        if (current && heading != s.conflictCurrent)
          Row(
            spacing: TapishSpace.s1,
            children: [
              TapishIcon(
                TapishIcons.check,
                size: TapishSize.iconSm,
                color: c.ink2,
              ),
              Text(
                s.conflictCurrent,
                style: TapishType.caption.copyWith(color: c.ink2),
              ),
            ],
          )
        else if (!current && onRestore != null)
          TapishButton(
            label: s.restoreThis,
            kind: ButtonKind.secondary,
            onPressed: onRestore,
          ),
      ],
    );
  }
}
