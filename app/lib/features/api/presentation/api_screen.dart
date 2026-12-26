import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/api/data/my_api.dart';
import 'package:tapish/features/api/domain/api.dart';
import 'package:tapish/features/api/presentation/api_words.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/settings/presentation/confirm_identity.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Requests that work as they are, once the key is filled in.
String apiExample(String address) =>
    '''
curl '$address/leads?limit=10' \\
  -H "Authorization: Bearer \$KEY"

curl -X POST '$address/leads' \\
  -H "Authorization: Bearer \$KEY" \\
  -H "Content-Type: application/json" \\
  -H "Idempotency-Key: \$(uuidgen)" \\
  -d '{"title":"Website redesign","client_name":"Dana Ortiz","client_email":"dana@example.com","budget_min":"3000","currency":"USD"}\'''';

/// SET-12 and SET-13: how other programs work with this workspace.
class ApiScreen extends ConsumerWidget {
  const ApiScreen({super.key});

  Future<void> _newKey(
    BuildContext context,
    WidgetRef ref, [
    ApiKey? like,
  ]) async {
    final s = Strings.of(context);
    final wish = await showTapishDialog<_Wish>(
      context,
      (_) => _KeyDialog(
        taken: {
          for (final k in ref.read(apiProvider).value?.keys ?? const <ApiKey>[])
            if (k.state(PlanName.pro, DateTime.now()) == KeyState.active)
              k.name.toLowerCase(),
        },
        like: like,
      ),
    );
    if (wish == null || !context.mounted) return;
    if (!await confirmIdentity(context, s.apiKeyWhy) || !context.mounted) {
      return;
    }
    final key = await tryApi(
      context,
      ref
          .read(apiProvider.notifier)
          .makeKey(wish.name, wish.may, days: wish.days),
    );
    if (key != null && context.mounted) {
      await showOnce(
        context,
        title: s.apiKeyOnce,
        label: s.apiKeyWord,
        value: key,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final body = TapishType.body.copyWith(color: c.ink);
    final soft = TapishType.body.copyWith(color: c.ink2);
    return ApiPage(
      title: s.apiTitle,
      text: s.apiText,
      builder: (setup) {
        final now = DateTime.now();
        final paid = setup.plan != PlanName.free;
        final active = setup.keys
            .where((k) => k.state(setup.plan, now) == KeyState.active)
            .length;
        if (!paid && setup.keys.isEmpty && setup.endpoints.isEmpty) {
          return [PlanBanner(s.apiPlan)];
        }
        return [
          if (!paid) PlanBanner(s.apiPaused),
          if (ref.watch(demoProvider))
            TapishBanner(title: s.apiDemo, icon: TapishIcons.info),
          SettingsSection(
            title: s.apiKeys,
            children: [
              if (setup.keys.isEmpty) Text(s.apiKeysNone, style: body),
              for (final key in setup.keys)
                _KeyCard(
                  key,
                  plan: setup.plan,
                  onAgain: () => _newKey(context, ref, key),
                  key: ValueKey(key.id),
                ),
              if (paid && active < mostKeys)
                OnlineButton(
                  label: s.apiKeyNew,
                  onPressed: () => _newKey(context, ref),
                )
              else if (paid)
                Text(s.apiKeysFull, style: soft),
            ],
          ),
          SettingsSection(
            title: s.apiHooks,
            text: s.apiHooksText,
            children: [
              if (setup.endpoints.isEmpty) Text(s.apiHooksNone, style: body),
              for (final endpoint in setup.endpoints)
                _EndpointCard(endpoint, paid: paid),
              if (paid && setup.endpoints.length < mostEndpoints)
                TapishButton(
                  label: s.apiHookNew,
                  expand: true,
                  kind: ButtonKind.secondary,
                  onPressed: () => context.go(Routes.endpoint('new')),
                )
              else if (paid)
                Text(s.apiHooksFull, style: soft),
            ],
          ),
          SettingsSection(
            title: s.apiUse,
            text: s.apiUseText,
            children: [
              if (ref.watch(apiAddressProvider) case final address?)
                CopyLine(label: s.apiUseAddress, text: address),
              Text(s.apiUseRoutes, style: soft),
              CodeBlock(
                apiExample(
                  ref.watch(apiAddressProvider) ?? 'https://example.com/api/v1',
                ),
              ),
            ],
          ),
        ];
      },
    );
  }
}

class _KeyCard extends ConsumerWidget {
  const _KeyCard(
    this.data, {
    required this.plan,
    required this.onAgain,
    super.key,
  });

  final ApiKey data;
  final PlanName plan;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    String at(DateTime time) => momentWords(s, f, time.toLocal(), now);
    final state = data.state(plan, now);
    final limited = data.limitedAt;
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          Wrap(
            spacing: TapishSpace.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                data.name,
                style: TapishType.headingSm.copyWith(color: c.ink),
              ),
              StateWord(keyStateWord(s, state), good: state == KeyState.active),
            ],
          ),
          Text('${data.starts}…', style: soft),
          Text(
            [
              for (final right in KeyRight.values)
                if (data.may.contains(right)) rightWord(s, right),
            ].join(' · '),
            style: TapishType.body.copyWith(color: c.ink),
          ),
          Text(
            data.usedAt == null
                ? s.apiKeyUnused
                : s.apiKeyUsed(at(data.usedAt!)),
            style: soft,
          ),
          Text(s.apiKeyMade(data.madeBy, at(data.madeAt)), style: soft),
          if (data.expiresAt case final end? when data.revokedAt == null)
            Text(s.apiKeyEnds(at(end)), style: soft),
          if (limited != null && now.difference(limited).inHours < 24)
            Text(s.apiKeyLimited(at(limited)), style: soft),
          if (data.makerLeft) Text(s.apiKeyLeft(data.madeBy), style: soft),
          if (data.revokedAt == null && state != KeyState.expired)
            Align(
              alignment: Alignment.centerLeft,
              child: TapishButton(
                label: s.apiKeyRevoke,
                kind: ButtonKind.ghost,
                onPressed: () async {
                  if (await confirmWay(
                        context,
                        s.apiKeyRevokeTitle(data.name),
                        s.apiKeyRevokeText,
                        s.apiKeyRevokeYes,
                      ) &&
                      context.mounted) {
                    await tryApi(
                      context,
                      ref
                          .read(apiProvider.notifier)
                          .revokeKey(data.id)
                          .then((_) => true),
                    );
                  }
                },
              ),
            )
          else if (data.makerLeft && plan != PlanName.free)
            Align(
              alignment: Alignment.centerLeft,
              child: TapishButton(
                label: s.apiKeyAgain,
                kind: ButtonKind.secondary,
                onPressed: onAgain,
              ),
            ),
        ],
      ),
    );
  }
}

class _EndpointCard extends StatelessWidget {
  const _EndpointCard(this.data, {required this.paid});

  final Endpoint data;
  final bool paid;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    final last = data.lastAt;
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          Text(
            data.about.isEmpty ? data.address : data.about,
            style: TapishType.headingSm.copyWith(color: c.ink),
          ),
          if (data.about.isNotEmpty) Text(data.address, style: soft),
          Wrap(
            spacing: TapishSpace.s3,
            children: [
              StateWord(
                paid || data.state != EndpointState.on
                    ? endpointStateWord(s, data.state)
                    : s.apiPausedPlan,
                good:
                    data.state == EndpointState.on ||
                    data.state == EndpointState.off,
              ),
              Text(s.apiHookEvents(data.events.length), style: soft),
            ],
          ),
          Text(
            last == null
                ? s.apiHookQuiet
                : (data.delivered ? s.apiHookGood : s.apiHookBad)(
                    momentWords(s, f, last.toLocal(), DateTime.now()),
                  ),
            style: soft,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TapishButton(
              label: s.open,
              kind: ButtonKind.ghost,
              onPressed: () => context.go(Routes.endpoint(data.id)),
            ),
          ),
        ],
      ),
    );
  }
}

typedef _Wish = ({String name, Set<KeyRight> may, int? days});

class _KeyDialog extends StatefulWidget {
  const _KeyDialog({required this.taken, this.like});

  /// The names of the active keys, in small letters.
  final Set<String> taken;
  final ApiKey? like;

  @override
  State<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends State<_KeyDialog> {
  late final _name = TextEditingController(text: widget.like?.name);
  late final Set<KeyRight> _may = {...?widget.like?.may};
  int _days = 0;
  bool _asked = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _nameProblem(Strings s) {
    final name = _name.text.trim();
    return name.isEmpty
        ? s.nameMissing
        : widget.taken.contains(name.toLowerCase())
        ? s.apiKeyName
        : null;
  }

  void _done() {
    setState(() => _asked = true);
    if (_may.isEmpty || _nameProblem(Strings.of(context)) != null) return;
    Navigator.pop(context, (
      name: _name.text.trim(),
      may: _may,
      days: _days == 0 ? null : _days,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return TapishDialog(
      title: s.apiKeyNew,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(label: s.apiKeyCreate, onPressed: _done),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          TapishField(
            label: s.nameWord,
            controller: _name,
            error: _asked ? _nameProblem(s) : null,
            inputFormatters: [LengthLimitingTextInputFormatter(50)],
            onChanged: (_) => setState(() {}),
          ),
          Text(s.apiKeyMay, style: TapishType.label.copyWith(color: c.ink)),
          for (final right in KeyRight.values)
            Semantics(
              container: true,
              explicitChildNodes: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TapishCheck(
                    label: rightWord(s, right),
                    value: _may.contains(right),
                    onChanged: (on) => setState(
                      () => on ? _may.add(right) : _may.remove(right),
                    ),
                  ),
                  Text(
                    rightHelp(s, right),
                    style: TapishType.bodySm.copyWith(color: c.ink2),
                  ),
                ],
              ),
            ),
          if (_asked && _may.isEmpty)
            Semantics(
              liveRegion: true,
              child: Text(
                s.apiMayBad,
                style: TapishType.bodySm.copyWith(color: c.crimson),
              ),
            ),
          ChoiceField<int>(
            label: s.apiExpires,
            value: _days,
            options: {
              0: s.apiNever,
              30: s.apiIn(30),
              90: s.apiIn(90),
              365: s.apiInYear,
            },
            onPicked: (days) => setState(() => _days = days),
          ),
        ],
      ),
    );
  }
}
