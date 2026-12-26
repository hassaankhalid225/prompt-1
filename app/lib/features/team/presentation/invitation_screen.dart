import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/sync/presentation/sign_out.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Joins the workspace of an invitation and opens it.
Future<void> joinInvitation(
  ProviderContainer container,
  InvitationView invitation,
) async {
  final id = await container
      .read(teamServerProvider)!
      .answer(invitation.id, join: true);
  final open = container.read(myWorkspaceProvider.notifier);
  // Someone new has no workspace yet: the first one they get is this one.
  final before = await container.read(myWorkspaceProvider.future);
  if (id != null && before.id != id) await open.switchTo(id);
  container
    ..invalidate(workspacesProvider)
    ..invalidate(myInvitationsProvider);
}

final FutureProviderFamily<InvitationView, String> _invitationProvider =
    FutureProvider.autoDispose.family<InvitationView, String>((ref, key) {
      // The answer depends on who asks.
      ref.watch(accountProvider);
      return ref.watch(teamServerProvider)!.look(key);
    });

/// TEAM-03: where the link in the email leads.
class InvitationScreen extends ConsumerStatefulWidget {
  const InvitationScreen({required this.linkKey, super.key});

  final String linkKey;

  @override
  ConsumerState<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends ConsumerState<InvitationScreen> {
  bool _busy = false;
  bool _declined = false;
  String? _problem;

  String get _here =>
      '${Routes.invitation}?key=${Uri.encodeQueryComponent(widget.linkKey)}';

  Future<void> _run(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    final s = Strings.of(context);
    try {
      await work();
    } on SyncFailure catch (failure) {
      if (mounted) setState(() => _problem = teamProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final account = ref.watch(accountProvider);
    final found = ref.watch(_invitationProvider(widget.linkKey));
    final i = found.value;
    Text line(String text) =>
        Text(text, style: TapishType.body.copyWith(color: c.ink2));

    if (i == null) {
      return AuthPage(
        title: s.invitationTitle,
        children: [
          if (found.hasError) ...[
            line(
              found.error is NoConnection ? s.invitationOffline : s.teamFailed,
            ),
            const SizedBox(height: TapishSpace.s4),
            TapishButton(
              label: s.tryAgain,
              large: true,
              expand: true,
              onPressed: () =>
                  ref.invalidate(_invitationProvider(widget.linkKey)),
            ),
          ] else
            ListSkeleton(label: s.startLoading),
        ],
      );
    }
    final over = _declined
        ? s.invitationDeclined
        : switch (i.state) {
            'waiting' => null,
            'joined' => s.invitationUsed,
            'declined' => s.invitationDeclined,
            'cancelled' => s.invitationCancelled,
            'ended' => s.invitationEnded(i.by),
            'closed' => s.invitationClosed(i.by),
            'gone' => s.invitationGone,
            _ => s.invitationBroken,
          };
    if (over != null) {
      return AuthPage(
        title: s.invitationTitle,
        text: over,
        children: [
          TapishButton(
            label: s.invitationOpen,
            large: true,
            expand: true,
            onPressed: () => context.go('/'),
          ),
        ],
      );
    }
    final wrong = account != null && !i.forMe;
    return AuthPage(
      title: i.workspace,
      text: wrong
          ? s.invitationOther(i.email, account.email)
          : s.invitationText(i.by, i.workspace, i.role.word(s)),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s3,
          children: [
            if (_problem != null)
              TapishBanner(title: _problem!, kind: BannerKind.error),
            if (wrong) ...[
              OnlineButton(
                label: s.invitationSwitch,
                busy: _busy,
                onPressed: () async {
                  final router = GoRouter.of(context);
                  final container = ProviderScope.containerOf(
                    context,
                    listen: false,
                  );
                  final device = container.read(accountProvider);
                  if (device == null) return;
                  await signOutHere(context, ref);
                  if (container.read(accountProvider) == null) {
                    router.go(Routes.withNext(Routes.signIn, _here));
                  }
                },
              ),
              line(s.invitationOtherAsk(i.by, account.email)),
            ] else ...[
              line(i.role.line(s)),
              if (account == null) ...[
                TapishButton(
                  label: s.invitationCreate,
                  large: true,
                  expand: true,
                  onPressed: () =>
                      context.go(Routes.withNext(Routes.createAccount, _here)),
                ),
                TapishButton(
                  label: s.invitationHave,
                  kind: ButtonKind.secondary,
                  large: true,
                  expand: true,
                  onPressed: () =>
                      context.go(Routes.withNext(Routes.signIn, _here)),
                ),
              ] else ...[
                OnlineButton(
                  label: s.invitationJoin(i.workspace),
                  busy: _busy,
                  onPressed: () => _run(() async {
                    final router = GoRouter.of(context);
                    await joinInvitation(
                      ProviderScope.containerOf(context, listen: false),
                      i,
                    );
                    router.go(Routes.today);
                  }),
                ),
                OnlineButton(
                  label: s.teamDecline,
                  kind: ButtonKind.ghost,
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          await ref
                              .read(teamServerProvider)!
                              .answer(i.id, join: false);
                          if (mounted) setState(() => _declined = true);
                        }),
                ),
              ],
            ],
          ],
        ),
      ],
    );
  }
}

/// The page behind the two links at the foot of the email. Opening it changes
/// nothing: mail programs open links by themselves.
class StopInvitationsScreen extends ConsumerStatefulWidget {
  const StopInvitationsScreen({
    required this.linkKey,
    required this.all,
    super.key,
  });

  final String linkKey;
  final bool all;

  @override
  ConsumerState<StopInvitationsScreen> createState() =>
      _StopInvitationsScreenState();
}

class _StopInvitationsScreenState extends ConsumerState<StopInvitationsScreen> {
  bool _busy = false;
  bool _done = false;
  String? _problem;

  Future<void> _stop() async {
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(teamServerProvider)!
          .stopInvitations(widget.linkKey, all: widget.all);
      if (mounted) setState(() => _done = true);
    } on TeamRefused {
      if (mounted) setState(() => _problem = s.invitationBroken);
    } on SyncFailure catch (failure) {
      if (mounted) setState(() => _problem = teamProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return AuthPage(
      title: s.invitationStopTitle,
      text: _done
          ? s.invitationStopped
          : widget.all
          ? s.invitationStopAll
          : s.invitationStopOne,
      children: [
        if (_problem != null) ...[
          TapishBanner(title: _problem!, kind: BannerKind.error),
          const SizedBox(height: TapishSpace.s3),
        ],
        if (!_done)
          OnlineButton(
            label: s.invitationStopGo,
            busy: _busy,
            onPressed: _stop,
          ),
      ],
    );
  }
}
