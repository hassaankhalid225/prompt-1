import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/presentation/ai_help.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Lets the AI fill the details that the text of a lead states and that nobody
/// has filled in. It is there until the text was read.
class ReadWithAi extends ConsumerStatefulWidget {
  const ReadWithAi(this.lead, {super.key});

  final MyLead lead;

  @override
  ConsumerState<ReadWithAi> createState() => _ReadWithAiState();
}

class _ReadWithAiState extends ConsumerState<ReadWithAi> {
  bool _busy = false;

  Future<void> _read() async {
    if (!await askForAi(context, ref) || !mounted) return;
    final server = ref.read(aiServerProvider);
    final device = ref.read(deviceProvider);
    if (server == null || device == null) return;
    final s = Strings.of(context);
    final f = Formats.of(context);
    setState(() => _busy = true);
    String words;
    try {
      // The server reads the lead that it has.
      await device.engine.sync();
      final answer = await server.read(widget.lead.id);
      await device.engine.sync();
      final use = ref.read(aiStateProvider).value;
      words = switch (answer) {
        AiDone() => s.aiReadDone,
        AiRefused(reason: 'limit') when use != null => s.readingsUsed(
          f.integer(use.limits['readings'] ?? 0),
          f.day(use.resets.toLocal()),
        ),
        AiRefused(reason: 'lead_short') => s.leadShort,
        AiRefused(reason: 'too_fast') => s.tooFastText,
        _ => s.aiReadFailed,
      };
    } on SyncFailure {
      words = s.aiReadFailed;
    }
    ref.invalidate(aiStateProvider);
    if (!mounted) return;
    setState(() => _busy = false);
    showTapishSnack(context, words);
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.lead;
    final s = Strings.of(context);
    final online = ref.watch(onlineProvider).value ?? true;
    final use = ref.watch(aiStateProvider).value;
    // A server without an AI key can read nothing.
    if (ref.watch(aiServerProvider) == null ||
        (use?.sample ?? online) ||
        lead.noAi == true ||
        !lead.aiMayRead ||
        lead.aiHasRead ||
        (lead.captured ?? lead.description ?? '').trim().length < 40) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1,
      children: [
        TapishButton(
          label: s.readWithAi,
          icon: TapishIcons.assistant,
          kind: ButtonKind.secondary,
          loading: _busy,
          loadingLabel: s.readingNow,
          onPressed: _busy || !online ? null : _read,
        ),
        Text(
          online ? s.readWithAiText : s.aiNeedsConnection,
          style: TapishType.bodySm.copyWith(color: context.colors.ink2),
        ),
      ],
    );
  }
}
