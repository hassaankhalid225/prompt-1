import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/platform/app_keys.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// [key] together with the key for commands of this device.
String commandKey(String key) => switch (defaultTargetPlatform) {
  TargetPlatform.macOS || TargetPlatform.iOS => '⌘ $key',
  _ => 'Ctrl $key',
};

/// Every shortcut of the app: where, the keys, and what they do. The places
/// that listen for them stand beside in the comments.
Map<String, List<(String, String)>> appShortcuts(Strings s) {
  return {
    // shell.dart
    s.keysEverywhere: [
      (commandKey('K'), s.searchHint),
      ('C', s.commandLead),
      ('G T', s.goTo(s.today)),
      ('G L', s.goTo(s.leads)),
      ('G P', s.goTo(s.pipeline)),
      ('G M', s.goTo(s.moneyPlace)),
      ('?', s.keysThis),
      ('Esc', s.keysClose),
    ],
    // my_leads_screen.dart, my_lead_detail.dart
    s.leads: [
      ('J', s.keysNextLead),
      ('K', s.keysPreviousLead),
      ('D', s.keysDraft),
      ('S', s.keysSnooze),
    ],
    // paste_lead.dart
    s.pasteLead: [(commandKey(s.keyEnter), s.addLead)],
    // calendar_screen.dart
    s.calendar: [
      ('T', s.keysToday),
      (s.keyPageUp, s.earlier),
      (s.keyPageDown, s.laterPeriod),
    ],
    // studio_screen.dart
    s.keysEditor: [('F8', s.keysNextFlag), ('Shift F8', s.keysPreviousFlag)],
  };
}

/// Whether keys alone do something. The choice stays on this device.
final singleKeysProvider = NotifierProvider<SingleKeys, bool>(SingleKeys.new);

class SingleKeys extends Notifier<bool> {
  static const _kept = 'keys.single';

  @override
  bool build() {
    final on = ref.read(preferencesProvider).getBool(_kept) ?? true;
    AppKeys.instance.singleKeys = on;
    return on;
  }

  void set({required bool on}) {
    AppKeys.instance.singleKeys = state = on;
    unawaited(ref.read(preferencesProvider).setBool(_kept, on));
  }
}

class SingleKeysSwitch extends ConsumerWidget {
  const SingleKeysSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TapishCheck(
        kind: CheckKind.toggle,
        label: Strings.of(context).singleKeys,
        value: ref.watch(singleKeysProvider),
        onChanged: (on) => ref.read(singleKeysProvider.notifier).set(on: on),
      ),
      Text(
        Strings.of(context).singleKeysHelp,
        style: TapishType.bodySm.copyWith(color: context.colors.ink2),
      ),
    ],
  );
}

/// SRCH-03.
Future<void> showKeys(BuildContext context) => showTapishDialog<void>(context, (
  context,
) {
  final s = Strings.of(context);
  final c = context.colors;
  return TapishDialog(
    title: s.keysTitle,
    actions: [
      TapishButton(label: s.gotIt, onPressed: () => Navigator.pop(context)),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s4,
      children: [
        for (final MapEntry(key: where, value: keys) in appShortcuts(s).entries)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapishSpace.s2,
            children: [
              Semantics(header: true, child: Overline(where, color: c.ink2)),
              for (final (key, does) in keys)
                MergeSemantics(
                  child: Row(
                    spacing: TapishSpace.s3,
                    children: [
                      Expanded(
                        child: Text(
                          does,
                          style: TapishType.body.copyWith(color: c.ink),
                        ),
                      ),
                      for (final part in key.split(' '))
                        Container(
                          constraints: const BoxConstraints(minWidth: 28),
                          padding: const EdgeInsets.symmetric(
                            horizontal: TapishSpace.s2,
                            vertical: TapishSpace.half,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: c.ruleStrong),
                            borderRadius: BorderRadius.circular(
                              TapishRadius.xs,
                            ),
                          ),
                          child: Text(
                            part,
                            textAlign: TextAlign.center,
                            style: TapishType.bodySm.copyWith(color: c.ink),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        const SingleKeysSwitch(),
      ],
    ),
  );
});
