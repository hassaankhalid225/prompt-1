import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/send_paper.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PORTAL-05: one link to everything a client was sent. The state of it is
/// asked from the server only when the person opens it here.
class PortalPanel extends ConsumerStatefulWidget {
  const PortalPanel(this.clientId, {super.key});

  final String clientId;

  @override
  ConsumerState<PortalPanel> createState() => _PortalPanelState();
}

class _PortalPanelState extends ConsumerState<PortalPanel> {
  PortalState? _state;
  bool _busy = false;
  bool _failed = false;

  Future<void> _ask(String action) async {
    final changes = ref.read(paperChangesProvider);
    if (changes == null || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    PortalState? state;
    try {
      state = await changes.portal(widget.clientId, action);
    } on Exception {
      state = null;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = state == null || state.refused != null;
      if (!_failed) _state = state;
    });
  }

  Future<void> _copy() async {
    final s = Strings.of(context);
    final site = papersSite(demo: ref.read(demoProvider));
    if (site == null) return setState(() => _failed = true);
    await Clipboard.setData(ClipboardData(text: '$site/portal/${_state!.key}'));
    if (mounted) showTapishSnack(context, s.linkCopied);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final small = TapishType.bodySm.copyWith(color: context.colors.ink2);
    final online = ref.watch(onlineProvider).value ?? true;
    final state = _state;
    Widget button(String label, String action, {bool main = false}) =>
        TapishButton(
          label: label,
          kind: main ? ButtonKind.secondary : ButtonKind.ghost,
          loading: _busy && main,
          loadingLabel: s.working,
          onPressed: _busy || !online ? null : () => _ask(action),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s2,
      children: [
        Semantics(
          header: true,
          child: Overline(s.portalTitle, color: context.colors.ink),
        ),
        Text(s.portalText, style: small),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(
              s.somethingWrong,
              style: small.copyWith(color: context.colors.crimson),
            ),
          ),
        if (state != null)
          Text(
            !state.on
                ? s.portalIsOff
                : state.openedAt == null
                ? s.portalNotOpened
                : s.portalOpened(f.day(state.openedAt!.toLocal())),
            style: small,
          ),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            if (state == null)
              button(s.portalLook, 'look', main: true)
            else if (!state.on)
              button(s.portalOn, 'on', main: true)
            else ...[
              TapishButton(
                label: s.copyLink,
                icon: TapishIcons.link,
                kind: ButtonKind.secondary,
                onPressed: _copy,
              ),
              button(s.linkMakeNew, 'reset'),
              button(s.portalOff, 'off'),
            ],
          ],
        ),
      ],
    );
  }
}
