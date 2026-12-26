import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/presentation/billing_words.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/team/presentation/invitation_screen.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// WS-01.
Future<void> showWorkspaces(BuildContext context) =>
    showTapishDialog<void>(context, (_) => const _WorkspacesDialog());

class _WorkspacesDialog extends ConsumerStatefulWidget {
  const _WorkspacesDialog();

  @override
  ConsumerState<_WorkspacesDialog> createState() => _WorkspacesDialogState();
}

class _WorkspacesDialogState extends ConsumerState<_WorkspacesDialog> {
  bool _busy = false;
  String? _problem;

  Future<void> _run(Future<void> Function() work) async {
    if (_busy) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await work();
    } on SyncFailure catch (failure) {
      if (mounted) setState(() => _problem = teamProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _opened(String name) {
    if (!mounted) return;
    final router = GoRouter.of(context);
    showTapishSnack(context, Strings.of(context).workspaceSwitched(name));
    Navigator.pop(context);
    // A record belongs to the workspace that was open before.
    router.go(Routes.home);
  }

  Future<void> _pick(WorkspaceLine line) => _run(() async {
    if (line.paused) {
      setState(
        () =>
            _problem = Strings.of(context)
                .workspacePausedText(line.name, line.owner),
      );
      return;
    }
    await ref.read(myWorkspaceProvider.notifier).switchTo(line.id);
    _opened(line.name);
  });

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final now = ref.watch(myWorkspaceProvider).value;
    final all = ref.watch(workspacesProvider).value;
    final invitations =
        ref.watch(myInvitationsProvider).value ?? const <InvitationView>[];
    String plan(WorkspaceLine w) =>
        w.trial ? s.planTrialName : planWord(s, w.plan);
    String detail(WorkspaceLine w) {
      final twin = all!.where((x) => x.name == w.name).length > 1;
      return [
        if (twin)
          s.workspaceOwnerLine(w.role.word(s), plan(w), w.owner)
        else
          s.workspaceLine(w.role.word(s), plan(w)),
        if (w.id == now?.id) s.workspaceNow,
        if (w.paused) s.workspacePaused,
        if (w.id != now?.id && w.unread > 0) s.workspaceUnread(w.unread),
      ].join(' · ');
    }

    return TapishDialog(
      title: s.workspaces,
      actions: [
        TapishButton(
          label: s.close,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          if (_problem != null)
            TapishBanner(title: _problem!, kind: BannerKind.error),
          if (all == null && now != null)
            MenuRow(
              label: now.name,
              icon: TapishIcons.briefcase,
              detail: s.workspaceNow,
              onPressed: null,
            ),
          for (final w in all ?? const <WorkspaceLine>[])
            MenuRow(
              label: w.name,
              icon: w.id == now?.id ? TapishIcons.check : TapishIcons.briefcase,
              detail: detail(w),
              onPressed: _busy || w.id == now?.id ? null : () => _pick(w),
            ),
          for (final i in invitations)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TapishSpace.s3,
                  ),
                  child: Text(
                    s.workspaceInvites(i.workspace, i.role.word(s)),
                    style: TapishType.body.copyWith(color: context.colors.ink),
                  ),
                ),
                Wrap(
                  spacing: TapishSpace.s2,
                  children: [
                    TapishButton(
                      label: s.invitationJoin(i.workspace),
                      kind: ButtonKind.secondary,
                      loading: _busy,
                      loadingLabel: s.working,
                      onPressed: () => _run(() async {
                        await joinInvitation(
                          ProviderScope.containerOf(context, listen: false),
                          i,
                        );
                        _opened(i.workspace);
                      }),
                    ),
                    TapishButton(
                      label: s.teamDecline,
                      kind: ButtonKind.ghost,
                      onPressed: () => _run(() async {
                        await ref
                            .read(teamServerProvider)!
                            .answer(i.id, join: false);
                        ref.invalidate(myInvitationsProvider);
                      }),
                    ),
                  ],
                ),
              ],
            ),
          MenuRow(
            label: s.workspaceNew,
            icon: TapishIcons.plus,
            onPressed: () {
              final navigator = Navigator.of(context);
              final below = navigator.context;
              final owned = (all ?? const <WorkspaceLine>[])
                  .where((w) => w.role == MemberRole.owner)
                  .length;
              navigator.pop();
              unawaited(
                showTapishDialog<void>(below, (_) => _NewWorkspace(owned)),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// WS-02.
class _NewWorkspace extends ConsumerStatefulWidget {
  const _NewWorkspace(this.owned);

  /// How many the person has already.
  final int owned;

  @override
  ConsumerState<_NewWorkspace> createState() => _NewWorkspaceState();
}

class _NewWorkspaceState extends ConsumerState<_NewWorkspace> {
  final _name = TextEditingController();
  bool _team = false;
  String _currency = 'USD';
  bool _busy = false;
  String? _wrong;
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _make() async {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final name = _name.text.trim();
    if (!WorkspaceName.isAllowed(name)) {
      return setState(() => _wrong = s.nameRules);
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(myWorkspaceProvider.notifier)
          .create(name, currency: _currency, team: _team);
      if (!mounted) return;
      showTapishSnack(context, s.workspaceSwitched(name));
      Navigator.pop(context);
      router.go(Routes.home);
    } on SyncFailure catch (failure) {
      if (mounted) {
        setState(() {
          _busy = false;
          _problem = teamProblem(s, failure);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final online = ref.watch(onlineProvider).value ?? true;
    final full = widget.owned >= 3;
    return TapishDialog(
      title: s.workspaceNew,
      text: full ? s.workspaceMost : s.workspaceNewText,
      actions: [
        TapishButton(
          label: full ? s.close : s.cancel,
          kind: ButtonKind.ghost,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        if (!full)
          TapishButton(
            label: s.workspaceMake,
            loading: _busy,
            loadingLabel: s.working,
            onPressed: online ? _make : null,
          ),
      ],
      child: full
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s4,
              children: [
                if (_problem != null)
                  TapishBanner(title: _problem!, kind: BannerKind.error),
                TapishField(
                  label: s.workspaceName,
                  controller: _name,
                  error: _wrong,
                  inputFormatters: [LengthLimitingTextInputFormatter(80)],
                  onChanged: (_) => setState(() => _wrong = null),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TapishSpace.s1h,
                  children: [
                    Text(
                      s.iWork,
                      style: TapishType.label.copyWith(
                        color: context.colors.ink,
                      ),
                    ),
                    TapishSegmented<bool>(
                      options: {false: s.onMyOwn, true: s.withTeam},
                      value: _team,
                      onChanged: (team) => setState(() => _team = team),
                    ),
                  ],
                ),
                ChoiceField<String>(
                  label: s.defaultCurrency,
                  value: _currency,
                  options: CurrencyDialog.options(s),
                  searchLabel: s.searchCurrencies,
                  nothing: s.noCurrency,
                  onPicked: (currency) => setState(() => _currency = currency),
                ),
                if (!online)
                  TapishBanner(
                    title: s.needsConnection,
                    kind: BannerKind.offline,
                  ),
              ],
            ),
    );
  }
}
