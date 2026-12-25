import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

Map<String, String> regionOptions() => {
  for (final MapEntry(:key, value: (name, _)) in regions.entries) key: name,
};

/// SET-14: how this person reads dates, times and numbers.
class RegionScreen extends ConsumerWidget {
  const RegionScreen({super.key});

  static final _example = DateTime(2026, 12, 24, 14, 30);

  Future<void> _setRegion(
    BuildContext context,
    WidgetRef ref,
    String region,
  ) async {
    final s = Strings.of(context);
    final change = ref.read(myWorkspaceProvider.notifier);
    final now = ref.read(myWorkspaceProvider).requireValue;
    final before = {'region': now.region, ...now.formats.toRow()};
    final (name, formats) = regions[region]!;
    try {
      await change.setPerson({'region': region, ...formats.toRow()});
    } on SyncFailure {
      if (context.mounted) showTapishSnack(context, s.somethingWrong);
      return;
    }
    if (!context.mounted) return;
    showTapishSnack(
      context,
      s.formatsSet(name),
      action: s.undo,
      onAction: () => saveTap(context, change.setPerson(before)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final workspace = ref.watch(myWorkspaceProvider).value;
    final online = ref.watch(onlineProvider).value ?? true;
    ValueChanged<T>? save<T extends Object>(
      Map<String, Object?> Function(T) row,
    ) => online
        ? (value) => saveTap(
            context,
            ref.read(myWorkspaceProvider.notifier).setPerson(row(value)),
          )
        : null;
    return SettingsPage(
      title: s.regionFormats,
      text: s.regionText,
      children: [
        if (!online)
          TapishBanner(title: s.needsConnection, kind: BannerKind.offline),
        if (workspace == null)
          ListSkeleton(label: s.startLoading)
        else ...[
          ChoiceField<String>(
            label: s.region,
            value: workspace.region,
            options: regionOptions(),
            searchLabel: s.searchRegions,
            nothing: s.noRegion,
            onPicked: online
                ? (region) => _setRegion(context, ref, region)
                : null,
          ),
          ChoiceField(
            label: s.dateFormat,
            value: f.date,
            options: {
              for (final style in DateStyle.values)
                style: Formats(date: style).day(_example),
            },
            onPicked: save<DateStyle>((style) => {'date_style': style.name}),
          ),
          ChoiceField(
            label: s.clock,
            value: f.clock24,
            options: {
              for (final clock24 in [true, false])
                clock24: Formats(clock24: clock24).time(_example),
            },
            onPicked: save<bool>((clock24) => {'clock24': clock24}),
          ),
          ChoiceField(
            label: s.numberFormat,
            value: f.number,
            options: {
              for (final style in NumberStyle.values)
                style: Formats(number: style).decimalSample,
            },
            onPicked: save<NumberStyle>(
              (style) => {'number_style': style.name},
            ),
          ),
          ChoiceField(
            label: s.weekStart,
            value: f.weekStart,
            options: {
              DateTime.monday: s.monday,
              DateTime.sunday: s.sunday,
              DateTime.saturday: s.saturday,
            },
            onPicked: save<int>((day) => {'week_starts_on': day}),
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              '${f.day(_example)}, ${f.time(_example)} · '
              '${f.money(Money(123456, workspace.currency))}',
              style: TapishType.bodyLg.copyWith(color: c.ink),
            ),
          ),
        ],
      ],
    );
  }
}
