import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/onboarding/presentation/setup_page.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// A place where leads are first seen. Stored by [key]; any other text in the
/// stored list is a place the person named.
enum LeadOrigin {
  upwork('Upwork', marketplace: true),
  fiverr('Fiverr', marketplace: true),
  freelancer('Freelancer.com', marketplace: true),
  peoplePerHour('PeoplePerHour', marketplace: true),
  linkedIn('LinkedIn'),
  referrals(null),
  website(null),
  email(null),
  boards(null),
  social(null),
  other(null);

  const LeadOrigin(this._name, {this.marketplace = false});

  /// The name of a company is the same in every language.
  final String? _name;
  final bool marketplace;

  String get key => name;

  String word(Strings s) => switch (this) {
    referrals => s.originReferrals,
    website => s.originWebsite,
    email => s.originEmail,
    boards => s.originBoards,
    social => s.originSocial,
    other => s.originOther,
    _ => _name!,
  };
}

/// ONB-03.
class OriginsScreen extends ConsumerStatefulWidget {
  const OriginsScreen({super.key, this.inSettings = false});

  final bool inSettings;

  @override
  ConsumerState<OriginsScreen> createState() => _OriginsScreenState();
}

class _OriginsScreenState extends ConsumerState<OriginsScreen> {
  final _other = GlobalKey<SavingFieldState>();

  static final Set<String> _keys = {
    for (final origin in LeadOrigin.values) origin.key,
  };

  static String? _named(MyWorkspace workspace) =>
      workspace.origins.where((held) => !_keys.contains(held)).firstOrNull;

  // The fields can still store when the page is gone, and `ref` cannot.
  late final ProviderContainer _app;

  @override
  void initState() {
    super.initState();
    _app = ProviderScope.containerOf(context, listen: false);
  }

  Future<void> _store(Set<String> origins) => _app
      .read(myWorkspaceProvider.notifier)
      .setWorkspace({'lead_origins': origins.toList()});

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return SetupPage(
      inSettings: widget.inSettings,
      step: SetupStep.origins,
      title: s.originsTitle,
      text: s.originsText,
      parts: [_other],
      children: (context, workspace, enabled) {
        final held = workspace.origins.toSet();
        final marketplace = LeadOrigin.values.any(
          (origin) => origin.marketplace && held.contains(origin.key),
        );
        return [
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              for (final origin in LeadOrigin.values)
                PickChip(
                  text: origin.word(s),
                  selected: held.contains(origin.key),
                  onPressed: enabled
                      ? () => saveTap(
                          context,
                          _store(
                            held.contains(origin.key)
                                ? held.difference({
                                    origin.key,
                                    if (origin == LeadOrigin.other)
                                      ?_named(workspace),
                                  })
                                : {...held, origin.key},
                          ),
                        )
                      : null,
                ),
            ],
          ),
          if (held.contains(LeadOrigin.other.key))
            SavingField(
              key: _other,
              label: s.originOtherName,
              initial: _named(workspace) ?? '',
              enabled: enabled,
              longest: 40,
              save: (text) {
                final now = _app.read(myWorkspaceProvider).requireValue;
                // "Other" was taken away, and its name with it.
                if (!now.origins.contains(LeadOrigin.other.key)) {
                  return Future.value();
                }
                return _store({
                  ...now.origins.where(_keys.contains),
                  if (text.isNotEmpty) text,
                });
              },
            ),
          if (marketplace)
            Text(
              s.originsMarketplace,
              style: TapishType.bodySm.copyWith(color: context.colors.ink2),
            ),
        ];
      },
    );
  }
}
