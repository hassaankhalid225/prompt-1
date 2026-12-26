import 'dart:async';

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
import 'package:tapish/features/settings/presentation/confirm_identity.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/team/presentation/invite_people.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// TEAM-04 and the way to TEAM-05.
Future<void> showPerson(BuildContext context, TeamPerson person) =>
    showTapishDialog<void>(context, (_) => _PersonDialog(person));

/// TEAM-06.
Future<void> showTransfer(BuildContext context) =>
    showTapishDialog<void>(context, (_) => const _TransferDialog());

/// What the dialogs about a person have in common: one piece of work at a
/// time, and its problem in words.
mixin _TeamWork<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;
  String? problem;

  late final TeamServer server = ref.read(teamServerProvider)!;
  late final String workspaceId = ref.read(myWorkspaceProvider).requireValue.id;

  Future<void> run(Future<String> Function() work) async {
    if (busy) return;
    final s = Strings.of(context);
    setState(() {
      busy = true;
      problem = null;
    });
    try {
      final said = await work();
      if (!mounted) return;
      showTapishSnack(context, said);
      Navigator.pop(context);
    } on SyncFailure catch (failure) {
      if (mounted) {
        setState(() {
          busy = false;
          problem = teamProblem(s, failure);
        });
      }
    }
  }

  Widget cancel(Strings s) => TapishButton(
    label: s.cancel,
    kind: ButtonKind.ghost,
    onPressed: busy ? null : () => Navigator.pop(context),
  );

  Widget column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: TapishSpace.s4,
    children: [
      if (problem != null)
        TapishBanner(title: problem!, kind: BannerKind.error),
      ...children,
    ],
  );

  Text line(String text) =>
      Text(text, style: TapishType.body.copyWith(color: context.colors.ink2));
}

class _PersonDialog extends ConsumerStatefulWidget {
  const _PersonDialog(this.person);

  final TeamPerson person;

  @override
  ConsumerState<_PersonDialog> createState() => _PersonDialogState();
}

class _PersonDialogState extends ConsumerState<_PersonDialog> with _TeamWork {
  late MemberRole _role = widget.person.role;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final person = widget.person;
    final name = personName(s, person);
    final team = ref.watch(teamProvider).value ?? TeamState.empty;
    final me = person.id == ref.watch(meProvider);
    final manages = team.role.manages;

    // The next question takes the place of this one.
    void then(Widget dialog) {
      final navigator = Navigator.of(context);
      final below = navigator.context;
      navigator.pop();
      unawaited(showTapishDialog<void>(below, (_) => dialog));
    }

    return TapishDialog(
      title: name,
      actions: [
        cancel(s),
        if (manages)
          TapishButton(
            label: s.teamChangeRole,
            loading: busy,
            loadingLabel: s.working,
            onPressed: _role == person.role
                ? null
                : () async {
                    if (_role == MemberRole.admin &&
                        !await confirmIdentity(context, s.teamInviteAdminWhy)) {
                      return;
                    }
                    await run(() async {
                      await server.changeRole(workspaceId, person.id, _role);
                      await ref.read(teamProvider.notifier).refresh();
                      if (me) {
                        await ref.read(myWorkspaceProvider.notifier).again();
                      }
                      return s.teamRoleChanged(name, _role.word(s));
                    });
                  },
          ),
      ],
      child: column([
        if (manages)
          RoleChoice(
            value: _role,
            onChanged: busy ? null : (role) => setState(() => _role = role),
          )
        else
          line(person.role.line(s)),
        if (me && _role != person.role) line(s.teamLowerOwn),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: me ? s.teamLeave : s.teamRemove,
            kind: ButtonKind.secondary,
            onPressed: busy
                ? null
                : () => then(me ? const _LeaveDialog() : _RemoveDialog(person)),
          ),
        ),
      ]),
    );
  }
}

class _RemoveDialog extends ConsumerStatefulWidget {
  const _RemoveDialog(this.person);

  final TeamPerson person;

  @override
  ConsumerState<_RemoveDialog> createState() => _RemoveDialogState();
}

class _RemoveDialogState extends ConsumerState<_RemoveDialog> with _TeamWork {
  late final List<TeamPerson> _others = [
    for (final p in ref.read(teamProvider).requireValue.active)
      if (p.id != widget.person.id) p,
  ];

  /// Empty is nobody.
  late String _heir = _others.firstWhere((p) => p.role == MemberRole.owner).id;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final person = widget.person;
    final name = personName(s, person);
    return TapishDialog(
      title: s.teamRemoveTitle(name),
      actions: [
        cancel(s),
        TapishButton(
          label: s.teamRemoveGo,
          loading: busy,
          loadingLabel: s.working,
          onPressed: () => run(() async {
            await server.remove(
              workspaceId,
              person.id,
              heir: _heir.isEmpty ? null : _heir,
            );
            await ref.read(teamProvider.notifier).refresh();
            return s.teamRemoved(name);
          }),
        ),
      ],
      child: column([
        line(s.teamRemoveLine(name)),
        line(
          s.teamRemoveOpen(
            f.integer(person.openLeads),
            f.integer(person.openTasks),
          ),
        ),
        ChoiceField<String>(
          label: s.teamHeir,
          value: _heir,
          options: {
            for (final p in _others) p.id: personName(s, p),
            '': s.teamNobody,
          },
          onPicked: busy ? null : (id) => setState(() => _heir = id),
        ),
        if (person.sequences > 0) line(s.teamRemoveRunning),
      ]),
    );
  }
}

class _LeaveDialog extends ConsumerStatefulWidget {
  const _LeaveDialog();

  @override
  ConsumerState<_LeaveDialog> createState() => _LeaveDialogState();
}

class _LeaveDialogState extends ConsumerState<_LeaveDialog> with _TeamWork {
  late final String _name = ref.read(myWorkspaceProvider).requireValue.name;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final team = ref.watch(teamProvider).value ?? TeamState.empty;
    final owner = team.people
        .where((p) => p.role == MemberRole.owner)
        .firstOrNull;
    return TapishDialog(
      title: s.teamLeaveTitle(_name),
      text: s.teamLeaveText(owner == null ? '' : personName(s, owner)),
      actions: [
        cancel(s),
        TapishButton(
          label: s.teamLeave,
          loading: busy,
          loadingLabel: s.working,
          onPressed: () => run(() async {
            final again = ref.read(myWorkspaceProvider.notifier).again;
            await server.leave(workspaceId);
            await again();
            router.go(Routes.home);
            return s.teamLeft(_name);
          }),
        ),
      ],
      child: problem == null
          ? null
          : TapishBanner(title: problem!, kind: BannerKind.error),
    );
  }
}

class _TransferDialog extends ConsumerStatefulWidget {
  const _TransferDialog();

  @override
  ConsumerState<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends ConsumerState<_TransferDialog>
    with _TeamWork {
  late final List<TeamPerson> _others = [
    for (final p in ref.read(teamProvider).requireValue.active)
      if (p.role != MemberRole.owner) p,
  ];
  late String _chosen = _others.first.id;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.teamTransfer,
      text: s.teamTransferText,
      actions: [
        cancel(s),
        TapishButton(
          label: s.teamAskOwner,
          loading: busy,
          loadingLabel: s.working,
          onPressed: () async {
            if (!await confirmIdentity(context, s.teamTransferWhy)) return;
            await run(() async {
              await server.askOwner(workspaceId, _chosen);
              await ref.read(teamProvider.notifier).refresh();
              return s.teamOwnerAsked;
            });
          },
        ),
      ],
      child: column([
        ChoiceField<String>(
          label: s.teamNewOwner,
          value: _chosen,
          options: {for (final p in _others) p.id: personName(s, p)},
          onPicked: busy ? null : (id) => setState(() => _chosen = id),
        ),
      ]),
    );
  }
}
