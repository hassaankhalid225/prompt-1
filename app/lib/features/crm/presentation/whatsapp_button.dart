import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Opens the chat with a person in WhatsApp. Nothing is written or sent.
class WhatsAppButton extends ConsumerWidget {
  const WhatsAppButton(this.chat, {super.key, this.who});

  final Uri chat;
  final String? who;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Semantics(
      label: who,
      child: TapishButton(
        label: s.openWhatsApp,
        icon: TapishIcons.external,
        kind: ButtonKind.ghost,
        onPressed: () async {
          final opened = await ref.read(openLinkProvider)(chat);
          if (!opened && context.mounted) {
            showTapishSnack(context, s.linkNotShown);
          }
        },
      ),
    );
  }
}
