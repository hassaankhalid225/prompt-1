import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/web_address.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/onboarding/domain/roles.dart';
import 'package:tapish/features/onboarding/presentation/fact_chips.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/onboarding/presentation/setup_page.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Stores a tap at once and says so when it did not work.
Future<void> saveTap(BuildContext context, Future<void> change) async {
  try {
    await change;
  } on SyncFailure {
    if (context.mounted) {
      showTapishSnack(context, Strings.of(context).somethingWrong);
    }
  }
}

/// ONB-01.
class AboutYouScreen extends ConsumerStatefulWidget {
  const AboutYouScreen({super.key, this.inSettings = false});

  final bool inSettings;

  @override
  ConsumerState<AboutYouScreen> createState() => _AboutYouScreenState();
}

class _AboutYouScreenState extends ConsumerState<AboutYouScreen> {
  final _name = GlobalKey<SavingFieldState>();
  final _team = GlobalKey<SavingFieldState>();
  final _role = GlobalKey<SavingFieldState>();
  final _skills = GlobalKey<FactChipsState>();
  final _services = GlobalKey<FactChipsState>();
  final _link = GlobalKey<SavingFieldState>();
  final _sample = GlobalKey<SavingFieldState>();

  /// What stands in the role field now, before it is stored.
  String? _typedRole;

  /// Decided once, so the field does not vanish while it is filled in.
  bool? _askName;
  late bool _open = widget.inSettings;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final change = ref.read(myWorkspaceProvider.notifier);
    return SetupPage(
      inSettings: widget.inSettings,
      step: SetupStep.aboutYou,
      title: s.aboutTitle,
      parts: [_name, _team, _role, _skills, _services, _link, _sample],
      children: (context, workspace, enabled) {
        final askName = _askName ??= workspace.accountName.isEmpty;
        final storedRole = workspace.fact(FactKind.role)?.name ?? '';
        final role = _typedRole ?? storedRole;
        final known = roleNamed(role);
        final link = workspace.fact(FactKind.sampleWork);
        return [
          if (askName)
            SavingField(
              key: _name,
              label: s.yourName,
              initial: workspace.accountName,
              enabled: enabled,
              keyboard: TextInputType.name,
              save: change.setAccountName,
            ),
          if (workspace.manages)
            _Choice(
              label: s.iWork,
              child: TapishSegmented<bool>(
                options: {false: s.onMyOwn, true: s.withTeam},
                value: workspace.withTeam,
                onChanged: enabled
                    ? (team) => saveTap(
                        context,
                        change.setWorkspace({'works_with_team': team}),
                      )
                    : null,
              ),
            ),
          if (workspace.withTeam && workspace.manages)
            SavingField(
              key: _team,
              label: s.teamName,
              initial: workspace.name,
              enabled: enabled,
              check: (text) =>
                  WorkspaceName.isAllowed(text) ? null : s.nameRules,
              // A workspace always has a name: empty keeps the one it has.
              save: (text) => text.isEmpty
                  ? Future.value()
                  : change.setWorkspace({'name': text}),
            ),
          SavingField(
            key: _role,
            label: s.yourRole,
            help: s.roleHint,
            initial: storedRole,
            enabled: enabled,
            onChanged: (typed) => setState(() => _typedRole = typed),
            save: (text) => change.setFact(
              FactKind.role,
              text.isEmpty ? null : {'name': text},
            ),
          ),
          if (_typedRole != null && known == null)
            if (matchingRoles(role) case final matches when matches.isNotEmpty)
              Wrap(
                spacing: TapishSpace.s2,
                children: [
                  for (final match in matches)
                    PickChip(
                      text: match.name,
                      onPressed: () async {
                        setState(() => _typedRole = match.name);
                        await _role.currentState?.set(match.name);
                      },
                    ),
                ],
              ),
          FactChips(
            key: _skills,
            kind: FactKind.skill,
            title: s.yourSkills,
            addLabel: s.addSkill,
            help: s.skillsHelp,
            emptyHint: s.typeSkills,
            suggestions: known?.skills ?? const [],
            enabled: enabled,
          ),
          Pressable(
            onPressed: () => setState(() => _open = !_open),
            builder: (context, state) => Row(
              spacing: TapishSpace.s2,
              children: [
                TapishIcon(
                  _open ? TapishIcons.chevronUp : TapishIcons.chevronDown,
                ),
                Flexible(
                  child: Text(
                    s.moreAboutWork,
                    style: TapishType.label.copyWith(color: context.colors.ink),
                  ),
                ),
              ],
            ),
          ),
          if (_open) ...[
            FactChips(
              key: _services,
              kind: FactKind.service,
              title: s.whatYouSell,
              addLabel: s.addService,
              suggestions: known?.services ?? const [],
              enabled: enabled,
            ),
            SavingField(
              key: _link,
              label: s.workLink,
              initial: link?.fields['url'] as String? ?? '',
              enabled: enabled,
              longest: FactKind.sampleWork.longest,
              keyboard: TextInputType.url,
              check: (text) => WebAddress.isValid(text) ? null : s.linkInvalid,
              save: (text) => change.setFact(
                FactKind.sampleWork,
                text.isEmpty
                    ? null
                    : {'title': link?.fields['title'] ?? s.myWork, 'url': text},
              ),
            ),
            SavingField(
              key: _sample,
              label: s.writingSample,
              help: s.writingHelp,
              initial: workspace.sample?.body ?? '',
              enabled: enabled,
              longest: 3000,
              lines: 5,
              check: (text) =>
                  text.characters.length < 50 ? s.sampleShort : null,
              save: (text) =>
                  change.setSample(s.myStyle, text.isEmpty ? null : text),
            ),
          ],
        ];
      },
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1h,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TapishType.label.copyWith(color: context.colors.ink),
          ),
        ),
        child,
      ],
    ),
  );
}
