import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/my_leads/presentation/add_lead.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// CAP-09: what arrived and was not made a lead, because nobody could be sure.
class HeldScreen extends ConsumerWidget {
  const HeldScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    return WayPage(
      title: s.waysHeld,
      text: s.heldText,
      backTo: Routes.myLeads,
      backLabel: s.backToLeads,
      builder: (ways) => [
        if (ways.held.isEmpty)
          StateMessage(icon: TapishIcons.success, title: s.heldNone),
        for (final item in ways.held)
          _Held(item, key: ValueKey(item.id), manages: manages),
        if (manages && ways.held.length > 1)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.heldClear,
              icon: TapishIcons.trash,
              kind: ButtonKind.ghost,
              onPressed: () async {
                if (await confirmWay(
                      context,
                      s.heldClearTitle,
                      s.heldClearText,
                      s.heldClear,
                    ) &&
                    context.mounted) {
                  await tryWay(
                    context,
                    ref.read(waysProvider.notifier).clearHeld(),
                  );
                }
              },
            ),
          ),
      ],
    );
  }
}

class _Held extends ConsumerStatefulWidget {
  const _Held(this.item, {required this.manages, super.key});

  final HeldItem item;
  final bool manages;

  @override
  ConsumerState<_Held> createState() => _HeldState();
}

class _HeldState extends ConsumerState<_Held> {
  bool _open = false;
  bool _busy = false;

  Future<void> _take(String action) async {
    final s = Strings.of(context);
    final item = widget.item;
    // The page may be another one when "Undo" is pressed.
    final page = Navigator.of(context, rootNavigator: true).context;
    final router = GoRouter.of(context);
    final ways = ref.read(waysProvider.notifier);
    if (action != 'delete' && item.site != null) {
      if (!await acceptsNotice(context, ref, item.site!, marketplace: true)) {
        return;
      }
      if (!mounted) return;
    }
    setState(() => _busy = true);
    String? lead;
    final done = await tryWay(
      context,
      ways.held(item.id, action).then((made) => lead = made),
    );
    if (mounted) setState(() => _busy = false);
    if (!done || !page.mounted) return;
    if (action == 'delete') {
      showTapishSnack(
        page,
        s.heldDeleted,
        action: s.undo,
        onAction: () => tryWay(page, ways.held(item.id, 'undo')),
      );
    } else if (lead case final id?) {
      showTapishSnack(
        page,
        s.heldAdded,
        action: s.openLead,
        onAction: () => router.go(Routes.myLead(id)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final item = widget.item;
    final left = item.at
        .add(const Duration(days: 14))
        .difference(DateTime.now())
        .inDays
        .clamp(0, 14);
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          Text(item.title, style: TapishType.headingSm.copyWith(color: c.ink)),
          Text(
            [
              if (item.isForm) s.heldForm(item.via) else s.email,
              item.sender,
              momentWords(s, f, item.at.toLocal(), DateTime.now()),
            ].join(' · '),
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
          Text(
            [heldWhy(s, item), s.heldDays(left)].join(' '),
            style: TapishType.bodySm.copyWith(color: c.ink),
          ),
          if (_open)
            SelectableText(
              item.words,
              style: TapishType.body.copyWith(color: c.ink),
            ),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              TapishButton(
                label: _open ? s.heldHide : s.heldRead,
                kind: ButtonKind.ghost,
                onPressed: () => setState(() => _open = !_open),
              ),
              if (item.canAdd)
                TapishButton(
                  label: s.heldAdd,
                  loading: _busy,
                  onPressed: () => _take('add'),
                ),
              if (item.canAllow && widget.manages)
                TapishButton(
                  label: s.heldAllow,
                  kind: ButtonKind.secondary,
                  onPressed: _busy ? null : () => _take('allow'),
                ),
              TapishButton(
                label: s.heldDelete,
                kind: ButtonKind.ghost,
                onPressed: _busy ? null : () => _take('delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
