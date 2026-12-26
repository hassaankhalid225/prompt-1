import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/settings/data/export.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart'
    show saveFileProvider;
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/support/presentation/support_words.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// ADM-17: who changed what. The server keeps it and filters it.
class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  static const _page = 50;

  final _words = TextEditingController();
  AuditAsk _ask = const AuditAsk();
  List<AuditRow>? _rows;
  bool _more = false;
  bool _failed = false;
  bool _saving = false;
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    if (_open) unawaited(_load());
  }

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  bool get _open =>
      ref.read(supportServerProvider) != null &&
      (ref.read(teamProvider).value?.onTeam ?? false);

  Future<void> _load({bool next = false}) async {
    final turn = ++_turn;
    final before = next ? _rows : null;
    setState(() {
      _failed = false;
      _rows = before;
      _more = false;
    });
    try {
      final found = await ref
          .read(supportServerProvider)!
          .audit(
            ref.read(myWorkspaceProvider).requireValue.id,
            _ask.json(DateTime.now(), before: before?.lastOrNull?.id),
          );
      if (!mounted || turn != _turn) return;
      setState(() {
        _rows = [...?before, ...found];
        _more = found.length == _page;
      });
    } on SyncFailure {
      if (mounted && turn == _turn) setState(() => _failed = true);
    }
  }

  void _find(AuditAsk ask) {
    if (ask == _ask) return;
    _ask = ask;
    unawaited(_load());
  }

  AuditAsk _but({int? days, String? person}) => AuditAsk(
    days: days ?? _ask.days,
    person: person ?? _ask.person,
    words: _words.text,
  );

  Future<void> _save() async {
    if (_saving) return;
    final s = Strings.of(context);
    setState(() => _saving = true);
    try {
      final rows = await ref
          .read(supportServerProvider)!
          .audit(
            ref.read(myWorkspaceProvider).requireValue.id,
            _ask.json(DateTime.now(), whole: true),
          );
      final text = Export.csv([
        for (final row in rows)
          {
            'time_utc': row.at.toUtc().toIso8601String(),
            'who': row.who,
            'what': row.what,
            'kind': row.kind,
            'title': row.title,
            'changes': row.changes,
          },
      ]);
      await ref.read(saveFileProvider)(
        'tapish-audit-log.csv',
        utf8.encode(text),
        'text/csv',
      );
    } on SyncFailure catch (failure) {
      if (mounted) showTapishSnack(context, supportProblem(s, failure));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final team = ref.watch(teamProvider);
    // The plan can arrive after the page.
    ref.listen(teamProvider.select((t) => t.value?.onTeam ?? false), (_, on) {
      if (on && _rows == null) unawaited(_load());
    });
    final now = team.value;
    final rows = _rows;
    return SettingsPage(
      title: s.auditLog,
      text: s.auditText,
      maxWidth: 720,
      children: [
        if (now == null)
          if (team.hasError)
            StateMessage(
              title: s.couldNotLoad,
              action: s.tryAgain,
              onAction: () => ref.invalidate(teamProvider),
            )
          else
            ListSkeleton(label: s.startLoading)
        else if (!now.onTeam)
          StateMessage(
            icon: TapishIcons.lock,
            title: s.auditTeamOnly,
            action: s.planSee,
            onAction: () => context.go(Routes.plans),
          )
        else ...[
          TapishField(
            label: s.auditSearch,
            controller: _words,
            icon: TapishIcons.search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _find(_but()),
          ),
          ChoiceField<int>(
            label: s.auditPeriod,
            value: _ask.days,
            options: {
              for (final days in [7, 30, 90, 366])
                days: days == 366 ? s.auditYear : s.auditDays(days),
            },
            onPicked: (days) => _find(_but(days: days)),
          ),
          ChoiceField<String>(
            label: s.filterMember,
            value: _ask.person,
            options: {
              '': s.filterAll,
              for (final p in now.people) p.id: personName(s, p),
            },
            onPicked: (person) => _find(_but(person: person)),
          ),
          OnlineButton(
            label: s.auditSave,
            kind: ButtonKind.secondary,
            busy: _saving,
            onPressed: _save,
          ),
          if (rows != null && rows.isEmpty)
            StateMessage(title: s.auditNone)
          else if (rows != null)
            Column(children: [for (final row in rows) _Line(row)]),
          if (_failed)
            StateMessage(
              title: s.auditFailed,
              action: s.tryAgain,
              onAction: () => _load(next: rows != null),
            )
          else if (rows == null)
            ListSkeleton(label: s.startLoading)
          else if (_more)
            TapishButton(
              label: s.auditMore,
              kind: ButtonKind.secondary,
              expand: true,
              onPressed: () => _load(next: true),
            ),
        ],
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.row);

  final AuditRow row;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    String value(Object? v) => switch (v) {
      null || '' => s.auditNothing,
      true => s.rowYes,
      false => s.rowNo,
      _ => '$v',
    };
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s1,
          children: [
            Text(
              auditWords(s, row),
              style: TapishType.body.copyWith(color: c.ink),
            ),
            for (final MapEntry(:key, value: change) in row.changes.entries)
              Text(switch (change) {
                [final was, final becomes] => s.auditChange(
                  key.replaceAll('_', ' '),
                  value(was),
                  value(becomes),
                ),
                _ => s.auditChangeLong(key.replaceAll('_', ' ')),
              }, style: TapishType.bodySm.copyWith(color: c.ink2)),
            Text(
              [
                if (row.byKind == 'support') s.helpFrom(row.who) else row.who,
                momentWords(s, f, row.at.toLocal(), DateTime.now()),
              ].join(' · '),
              style: TapishType.caption.copyWith(color: c.ink2),
            ),
          ],
        ),
      ),
    );
  }
}
