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
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/team/presentation/invite_people.dart';
import 'package:tapish/features/team/presentation/person_dialogs.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// TEAM-01.
class TeamScreen extends ConsumerStatefulWidget {
  const TeamScreen({super.key});

  @override
  ConsumerState<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends ConsumerState<TeamScreen> {
  String? _busy;

  Future<void> _run(String what, Future<String> Function() work) async {
    if (_busy != null) return;
    setState(() => _busy = what);
    final s = Strings.of(context);
    try {
      final said = await work();
      await ref.read(teamProvider.notifier).refresh();
      if (mounted) showTapishSnack(context, said);
    } on SyncFailure catch (failure) {
      if (mounted) showTapishSnack(context, teamProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final found = ref.watch(teamProvider);
    final team = found.value;
    if (team == null) {
      return SettingsPage(
        title: s.team,
        children: [
          if (found.hasError)
            StateMessage(
              title: s.couldNotLoad,
              action: s.tryAgain,
              onAction: () => ref.invalidate(teamProvider),
            )
          else
            ListSkeleton(label: s.startLoading),
        ],
      );
    }
    final server = ref.watch(teamServerProvider);
    final me = ref.watch(meProvider);
    final id = ref.watch(myWorkspaceProvider).value?.id;
    final manages = team.role.manages;
    final canBuy = manages && ref.watch(shopProvider).value != null;
    final ask = team.ownerAsk;
    final people = team.people;
    final paused = people.where((p) => p.paused).length;
    Text quiet(String text) =>
        Text(text, style: TapishType.bodySm.copyWith(color: c.ink2));

    return SettingsPage(
      title: s.team,
      children: [
        if (ask != null && server != null && id != null)
          TapishCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s3,
              children: [
                Text(
                  ask.to == me
                      ? s.teamOwnerYou(assignedName(s, team, ask.by) ?? '')
                      : s.teamOwnerWaits(assignedName(s, team, ask.to) ?? ''),
                  style: TapishType.headingSm.copyWith(color: c.ink),
                ),
                if (ask.to == me) ...[
                  quiet(s.teamOwnerYouText),
                  OnlineButton(
                    label: s.teamAccept,
                    busy: _busy == 'accept',
                    onPressed: () => _run('accept', () async {
                      await server.answerOwner(id, accept: true);
                      await ref.read(myWorkspaceProvider.notifier).again();
                      return s.teamOwnerNow;
                    }),
                  ),
                  OnlineButton(
                    label: s.teamDecline,
                    kind: ButtonKind.secondary,
                    busy: _busy == 'decline',
                    onPressed: () => _run('decline', () async {
                      await server.answerOwner(id, accept: false);
                      return s.invitationDeclined;
                    }),
                  ),
                ] else if (team.role == MemberRole.owner)
                  OnlineButton(
                    label: s.teamOwnerCancel,
                    kind: ButtonKind.secondary,
                    busy: _busy == 'back',
                    onPressed: () => _run('back', () async {
                      await server.askOwner(id, null);
                      return s.teamCancelled;
                    }),
                  ),
              ],
            ),
          ),
        if (paused > 0)
          TapishBanner(
            title: s.teamPausedText(paused),
            kind: BannerKind.warning,
          ),
        if (!team.onTeam)
          TapishCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s2,
              children: [
                Text(
                  s.teamPlanTitle,
                  style: TapishType.heading.copyWith(color: c.ink),
                ),
                quiet(s.teamPlanText),
                if (canBuy)
                  TapishButton(
                    label: s.planSee,
                    large: true,
                    expand: true,
                    onPressed: () => context.go(Routes.plans),
                  ),
              ],
            ),
          )
        else ...[
          quiet(s.teamSeats(f.integer(team.used), f.integer(team.seats))),
          if (people.length == 1 && team.invitations.isEmpty)
            quiet(s.teamJustYou),
          if (manages && team.left > 0)
            OnlineButton(
              label: s.teamInvite,
              onPressed: () => showInvite(context),
            )
          else if (manages)
            quiet(s.teamFull),
        ],
        SettingsSection(
          title: s.teamPeople,
          children: [
            Column(
              children: [
                for (final person in people)
                  _PersonRow(
                    name: personName(s, person),
                    detail: [
                      person.role.word(s),
                      if (person.id == me) s.teamYou,
                      if (person.paused) s.teamPausedPerson,
                      if (person.name.isNotEmpty) ?person.email,
                      if (team.onTeam && manages)
                        s.teamOpenLeads(person.openLeads),
                    ].join(' · '),
                    // Nothing can be done with the owner, or by a member with
                    // anybody else.
                    onPressed:
                        person.role != MemberRole.owner &&
                            (manages || person.id == me)
                        ? () => showPerson(context, person)
                        : null,
                  ),
              ],
            ),
          ],
        ),
        if (team.invitations.isNotEmpty && server != null)
          SettingsSection(
            title: s.teamWaiting,
            children: [
              for (final i in team.invitations)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i.email,
                      style: TapishType.label.copyWith(color: c.ink),
                    ),
                    quiet(
                      s.teamInvitationLine(
                        i.role.word(s),
                        i.by,
                        f.day(i.endsAt.toLocal()),
                      ),
                    ),
                    Wrap(
                      spacing: TapishSpace.s2,
                      children: [
                        TapishButton(
                          label: s.teamSendAgain,
                          kind: ButtonKind.ghost,
                          loading: _busy == 'again ${i.id}',
                          loadingLabel: s.working,
                          onPressed: () => _run('again ${i.id}', () async {
                            await server.inviteAgain(i.id);
                            return s.teamSentAgain;
                          }),
                        ),
                        TapishButton(
                          label: s.teamCancelInvitation,
                          kind: ButtonKind.ghost,
                          loading: _busy == 'cancel ${i.id}',
                          loadingLabel: s.working,
                          onPressed: () => _run('cancel ${i.id}', () async {
                            await server.cancelInvitation(i.id);
                            return s.teamCancelled;
                          }),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        SettingsSection(
          title: s.teamRoles,
          children: [
            for (final role in MemberRole.values)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role.word(s),
                    style: TapishType.label.copyWith(color: c.ink),
                  ),
                  quiet(role.line(s)),
                ],
              ),
          ],
        ),
        if (team.role == MemberRole.owner &&
            team.active.length > 1 &&
            ask == null)
          OnlineButton(
            label: s.teamTransfer,
            kind: ButtonKind.secondary,
            onPressed: () => showTransfer(context),
          ),
      ],
    );
  }
}

/// A person of the list. Without something to do it is no button, and does
/// not look like one that is switched off.
class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.name,
    required this.detail,
    required this.onPressed,
  });

  final String name;
  final String detail;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (onPressed != null) {
      return MenuRow(
        label: name,
        icon: TapishIcons.user,
        detail: detail,
        onPressed: onPressed,
      );
    }
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TapishSpace.s3,
          vertical: TapishSpace.s2,
        ),
        child: Row(
          spacing: TapishSpace.s3,
          children: [
            TapishIcon(TapishIcons.user, color: c.ink2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: TapishType.body.copyWith(color: c.ink)),
                  Text(
                    detail,
                    style: TapishType.bodySm.copyWith(color: c.ink2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
