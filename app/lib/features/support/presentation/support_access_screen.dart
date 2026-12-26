import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/presentation/support_words.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// ADM-16: the owner lets support look for a limited time.
class SupportAccessScreen extends ConsumerStatefulWidget {
  const SupportAccessScreen({super.key});

  @override
  ConsumerState<SupportAccessScreen> createState() => _SupportAccessState();
}

class _SupportAccessState extends ConsumerState<SupportAccessScreen> {
  Object? _busy;
  String? _error;

  Future<void> _allow(Object what, Duration? time) async {
    if (_busy != null) return;
    final s = Strings.of(context);
    setState(() {
      _busy = what;
      _error = null;
    });
    try {
      final now = await ref
          .read(supportServerProvider)!
          .allow(ref.read(myWorkspaceProvider).requireValue.id, time);
      if (!mounted) return;
      ref.read(roomProvider.notifier).supportUntil(now.until);
      ref.invalidate(supportAccessProvider);
      showTapishSnack(context, time == null ? s.accessOff : s.accessOn);
    } on SyncFailure catch (failure) {
      if (mounted) setState(() => _error = supportProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final mine = ref.watch(myWorkspaceProvider).value;
    if (mine != null && mine.role != MemberRole.owner) {
      return SettingsPage(
        title: s.accessTitle,
        children: [
          StateMessage(icon: TapishIcons.lock, title: s.accessOwnerOnly),
        ],
      );
    }
    final found = ref.watch(supportAccessProvider);
    final access = found.value;
    String moment(DateTime at) => momentWords(s, f, at.toLocal(), now);
    final until = access?.until;
    final on = until != null && until.isAfter(now);
    final asked = access?.askedWhy;
    return SettingsPage(
      title: s.accessTitle,
      text: s.accessText,
      children: [
        if (_error case final error?)
          TapishBanner(title: error, kind: BannerKind.error),
        if (access == null)
          if (found.hasError)
            StateMessage(
              title: s.couldNotLoad,
              action: s.tryAgain,
              onAction: () => ref.invalidate(supportAccessProvider),
            )
          else
            ListSkeleton(label: s.startLoading)
        else ...[
          if (on) ...[
            TapishBanner(
              title: s.accessUntil(
                '${f.day(until.toLocal())}, ${f.time(until.toLocal())}',
              ),
              icon: TapishIcons.eye,
            ),
            OnlineButton(
              label: s.accessEnd,
              busy: _busy == 'end',
              onPressed: () => _allow('end', null),
            ),
          ] else ...[
            if (asked != null)
              TapishCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TapishSpace.s2,
                  children: [
                    Text(
                      s.accessAsked(moment(access.askedAt!)),
                      style: TapishType.headingSm.copyWith(color: c.ink),
                    ),
                    Text(asked, style: TapishType.body.copyWith(color: c.ink)),
                    OnlineButton(
                      label: s.accessNo,
                      kind: ButtonKind.secondary,
                      busy: _busy == 'no',
                      onPressed: () => _allow('no', null),
                    ),
                  ],
                ),
              ),
            for (final (days, label) in [
              (1, s.accessDay),
              (3, s.accessThreeDays),
              (7, s.accessWeek),
            ])
              OnlineButton(
                label: label,
                kind: days == 1 ? ButtonKind.primary : ButtonKind.secondary,
                busy: _busy == days,
                onPressed: () => _allow(days, Duration(days: days)),
              ),
          ],
          SettingsSection(
            title: s.accessLooks,
            children: [
              if (access.looks.isEmpty)
                Text(
                  s.accessNever,
                  style: TapishType.body.copyWith(color: c.ink2),
                )
              else
                for (final look in access.looks)
                  MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          lookWords(s, look),
                          style: TapishType.body.copyWith(color: c.ink),
                        ),
                        Text(
                          [look.staff, moment(look.at)].join(' · '),
                          style: TapishType.caption.copyWith(color: c.ink2),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ],
      ],
    );
  }
}
