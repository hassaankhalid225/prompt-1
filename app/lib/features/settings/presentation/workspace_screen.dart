import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/settings/presentation/region_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// WS-03. What documents need joins it with the first documents.
class WorkspaceScreen extends ConsumerWidget {
  const WorkspaceScreen({super.key});

  /// The formats and the paper of documents follow the country, unless they
  /// are no longer the usual ones of the country before.
  static Map<String, Object?> withCountry(MyWorkspace now, String country) {
    String paper(String? country) =>
        country == 'US' || country == 'CA' ? 'letter' : 'a4';
    Map<String, Object?> usual(String? country) {
      final formats = regions[country]?.$2.toRow();
      return {
        'date_style': formats?['date_style'] ?? 'dayMonthName',
        'number_style': formats?['number_style'] ?? 'commaPoint',
        'paper_size': paper(country),
      };
    }

    final before = usual(now.country);
    return {
      'country': country,
      for (final MapEntry(:key, :value) in usual(country).entries)
        if (now.workspace[key] == before[key]) key: value,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final workspace = ref.watch(myWorkspaceProvider).value;
    final online = ref.watch(onlineProvider).value ?? true;
    final change = ref.read(myWorkspaceProvider.notifier);
    ValueChanged<String>? save(Map<String, Object?> Function(String) fields) =>
        online
        ? (value) => saveTap(context, change.setWorkspace(fields(value)))
        : null;
    return SettingsPage(
      title: s.workspaceDetails,
      children: [
        if (!online)
          TapishBanner(title: s.needsConnection, kind: BannerKind.offline),
        if (workspace == null)
          ListSkeleton(label: s.startLoading)
        else ...[
          SavingField(
            label: s.workspaceName,
            initial: workspace.name,
            enabled: online,
            check: (text) => WorkspaceName.isAllowed(text) ? null : s.nameRules,
            // A workspace always has a name: empty keeps the one it has.
            save: (text) => text.isEmpty
                ? Future.value()
                : change.setWorkspace({'name': text}),
          ),
          ChoiceField(
            label: s.country,
            value: workspace.country,
            options: regionOptions(),
            searchLabel: s.searchRegions,
            nothing: s.noRegion,
            onPicked: save((country) => withCountry(workspace, country)),
          ),
          ChoiceField(
            label: s.defaultCurrency,
            value: workspace.currency,
            options: CurrencyDialog.options(s),
            searchLabel: s.searchCurrencies,
            nothing: s.noCurrency,
            help: s.defaultCurrencyHelp,
            onPicked: save((currency) => {'currency': currency}),
          ),
          ChoiceField(
            label: s.timeZone,
            value: workspace.timeZone,
            options: {
              // The device can name a zone by an older name.
              workspace.timeZone: workspace.timeZone.replaceAll('_', ' '),
              for (final zone in timeZones) zone: zone.replaceAll('_', ' '),
            },
            searchLabel: s.searchZones,
            nothing: s.noZone,
            onPicked: save((zone) => {'time_zone': zone}),
          ),
        ],
      ],
    );
  }
}
