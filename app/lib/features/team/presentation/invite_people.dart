import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/settings/presentation/confirm_identity.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// TEAM-02.
Future<void> showInvite(BuildContext context) =>
    showTapishDialog<void>(context, (_) => const _InviteDialog());

/// Admin or Member, with what the chosen one can do.
class RoleChoice extends StatelessWidget {
  const RoleChoice({required this.value, required this.onChanged, super.key});

  final MemberRole value;
  final ValueChanged<MemberRole>? onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1h,
      children: [
        Text(s.teamRole, style: TapishType.label.copyWith(color: c.ink)),
        TapishSegmented<MemberRole>(
          options: {for (final role in MemberRole.given) role: role.word(s)},
          value: value,
          onChanged: onChanged,
        ),
        Text(value.line(s), style: TapishType.bodySm.copyWith(color: c.ink2)),
      ],
    );
  }
}

class _InviteDialog extends ConsumerStatefulWidget {
  const _InviteDialog();

  @override
  ConsumerState<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends ConsumerState<_InviteDialog> {
  final _addresses = TextEditingController();
  final _note = TextEditingController();
  MemberRole _role = MemberRole.member;
  bool _busy = false;
  List<String> _problems = const [];

  @override
  void dispose() {
    _addresses.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _send(TeamState team) async {
    final s = Strings.of(context);
    final addresses = addressesIn(_addresses.text);
    if (addresses.length > team.left) {
      return setState(() => _problems = [s.teamTooMany(team.left)]);
    }
    if (_role == MemberRole.admin &&
        !await confirmIdentity(context, s.teamInviteAdminWhy)) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _problems = const [];
    });
    try {
      final answers = await ref
          .read(teamServerProvider)!
          .invite(
            ref.read(myWorkspaceProvider).requireValue.id,
            addresses,
            _role,
            _note.text.trim(),
          );
      await ref.read(teamProvider.notifier).refresh();
      if (!mounted) return;
      final sent = answers.values.where((a) => a == 'sent').length;
      if (sent > 0) showTapishSnack(context, s.teamSent(sent));
      final problems = [
        for (final MapEntry(:key, :value) in answers.entries)
          ?addressProblem(s, key, value),
      ];
      if (problems.isEmpty) return Navigator.pop(context);
      setState(() {
        _busy = false;
        _problems = problems;
        // What went out leaves the field.
        _addresses.text = [
          for (final MapEntry(:key, :value) in answers.entries)
            if (value != 'sent') key,
        ].join(', ');
      });
    } on SyncFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problems = [teamProblem(s, failure, left: team.left)];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final team = ref.watch(teamProvider).value ?? TeamState.empty;
    final workspace = ref.watch(myWorkspaceProvider).value;
    final online = ref.watch(onlineProvider).value ?? true;
    final count = addressesIn(_addresses.text).length;
    final email = ref.watch(accountProvider)?.email ?? '';
    final name = switch (workspace?.accountName ?? '') {
      '' => email.split('@').first,
      final name => name,
    };
    final note = _note.text.trim();
    return TapishDialog(
      title: s.teamInvite,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        TapishButton(
          label: count == 0 ? s.teamInvite : s.teamSend(count),
          loading: _busy,
          loadingLabel: s.working,
          onPressed: count == 0 || !online ? null : () => _send(team),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          if (_problems.isNotEmpty)
            TapishBanner(title: _problems.join('\n'), kind: BannerKind.error),
          TapishField(
            label: s.teamAddresses,
            help: s.teamAddressesHelp,
            controller: _addresses,
            enabled: !_busy,
            lines: 2,
            keyboard: TextInputType.emailAddress,
            onChanged: (_) => setState(() {}),
          ),
          RoleChoice(
            value: _role,
            onChanged: _busy ? null : (role) => setState(() => _role = role),
          ),
          TapishField(
            label: s.teamNote,
            controller: _note,
            enabled: !_busy,
            lines: 2,
            inputFormatters: [LengthLimitingTextInputFormatter(300)],
            onChanged: (_) => setState(() {}),
          ),
          Text(
            online ? s.teamSeatsLeft(team.left) : s.needsConnection,
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
          TapishCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s2,
              children: [
                Text(
                  s.teamMailTitle,
                  style: TapishType.caption.copyWith(color: c.ink2),
                ),
                Text(
                  s.teamMailSubject(name, workspace?.name ?? ''),
                  style: TapishType.label.copyWith(color: c.ink),
                ),
                for (final line in [
                  s.teamMailBody(
                    name,
                    email,
                    workspace?.name ?? '',
                    _role.word(s),
                  ),
                  if (note.isNotEmpty) s.teamMailNote(name, note),
                  s.teamMailEnd(name),
                ])
                  Text(line, style: TapishType.bodySm.copyWith(color: c.ink2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
