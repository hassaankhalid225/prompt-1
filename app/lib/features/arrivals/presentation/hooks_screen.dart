import 'package:flutter/services.dart';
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
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/team/presentation/managers_only.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// A request that works as it is, once the two values are filled in.
String hookExample(String address) =>
    '''
BODY='{"title":"Website redesign","description":"We need a new shop by March.","client":{"name":"Dana Ortiz","email":"dana@example.com"},"budget":{"amount":3000,"currency":"USD"}}'
KEY=\$(uuidgen); T=\$(date +%s)
SIGN=\$(printf '%s' "\$T.\$KEY.\$BODY" | openssl dgst -sha256 -hmac "\$SECRET" | sed 's/^.* //')
curl -X POST '$address' \\
  -H "Authorization: Bearer \$TOKEN" \\
  -H "Content-Type: application/json" \\
  -H "Idempotency-Key: \$KEY" \\
  -H "X-Tapish-Signature: t=\$T,v1=\$SIGN" \\
  -H "X-Tapish-Test: 1" \\
  -d "\$BODY"''';

/// CAP-10: other programs send leads to an address.
class HooksScreen extends ConsumerWidget {
  const HooksScreen({super.key});

  Future<void> _keys(BuildContext context, WidgetRef ref, HookKeys keys) {
    final address = ref.read(hookAddressProvider);
    return showTapishDialog<void>(context, (context) {
      final s = Strings.of(context);
      return TapishDialog(
        title: s.hookOnce,
        text: s.hookOnceText,
        actions: [
          TapishButton(
            label: s.hookKept,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s3,
          children: [
            if (address != null)
              CopyLine(label: s.hookAddress, text: '$address/${keys.id}'),
            CopyLine(label: s.hookToken, text: keys.token),
            CopyLine(label: s.hookSecret, text: keys.secret),
          ],
        ),
      );
    });
  }

  Future<void> _make(BuildContext context, WidgetRef ref) async {
    final ways = ref.read(waysProvider.notifier);
    final label = await showTapishDialog<String>(
      context,
      (_) => const _LabelDialog(),
    );
    if (label == null || !context.mounted) return;
    HookKeys? keys;
    final done = await tryWay(
      context,
      ways.hook('new', label: label).then((made) => keys = made),
    );
    if (done && keys != null && context.mounted) {
      await _keys(context, ref, keys!);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final address = ref.watch(hookAddressProvider);
    return ManagersOnly(
      WayPage(
        title: s.waysHook,
        text: s.hookText,
        builder: (ways) => [
          if (ways.plan == PlanName.free)
            PlanBanner(s.hookPlan)
          else ...[
            if (ref.watch(demoProvider))
              TapishBanner(title: s.wayDemo, icon: TapishIcons.info),
            if (ways.hooks.isEmpty)
              StateMessage(icon: TapishIcons.link, title: s.hookNone),
            for (final hook in ways.hooks)
              _HookCard(
                hook,
                address: address,
                onKeys: (keys) => _keys(context, ref, keys),
              ),
            if (ways.hooks.length < 5)
              OnlineButton(
                label: s.hookNew,
                onPressed: () => _make(context, ref),
              )
            else
              Text(s.hookFull, style: TapishType.body.copyWith(color: c.ink2)),
          ],
          SettingsSection(
            title: s.hookWhat,
            text: s.hookWhatText,
            children: [
              _Code(
                hookExample(
                  '${address ?? 'https://example.com/hook'}/'
                  '${ways.hooks.firstOrNull?.id ?? 'ENDPOINT'}',
                ),
              ),
              Text(
                s.hookSignText,
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Code extends StatelessWidget {
  const _Code(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s2,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(TapishSpace.s3),
          decoration: BoxDecoration(
            color: c.bg2,
            borderRadius: BorderRadius.circular(TapishRadius.md),
          ),
          child: SelectableText(
            text,
            style: TapishType.caption.copyWith(color: c.ink),
          ),
        ),
        TapishButton(
          label: s.hookCopyExample,
          icon: TapishIcons.copy,
          kind: ButtonKind.ghost,
          onPressed: () => copyText(context, text),
        ),
      ],
    );
  }
}

class _LabelDialog extends StatefulWidget {
  const _LabelDialog();

  @override
  State<_LabelDialog> createState() => _LabelDialogState();
}

class _LabelDialogState extends State<_LabelDialog> {
  final _text = TextEditingController();
  bool _asked = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    final label = _text.text.trim();
    if (label.isEmpty) {
      setState(() => _asked = true);
    } else {
      Navigator.pop(context, label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.hookNew,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(label: s.hookMake, onPressed: _done),
      ],
      child: TapishField(
        label: s.hookLabel,
        help: s.hookLabelHelp,
        controller: _text,
        error: _asked ? s.nameMissing : null,
        inputFormatters: [LengthLimitingTextInputFormatter(40)],
        onSubmitted: (_) => _done(),
      ),
    );
  }
}

class _HookCard extends ConsumerWidget {
  const _HookCard(this.hook, {required this.address, required this.onKeys});

  final LeadHook hook;
  final String? address;
  final ValueChanged<HookKeys> onKeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final ways = ref.read(waysProvider.notifier);
    final now = DateTime.now();
    Future<bool> run(String action) =>
        tryWay(context, ways.hook(action, id: hook.id));
    final requests = ref.watch(hookLogProvider(hook.id)).value ?? const [];
    final last = hook.lastAt;
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s3,
        children: [
          Text(hook.label, style: TapishType.headingSm.copyWith(color: c.ink)),
          Text(
            last == null
                ? s.hookQuiet
                : s.lastAt(momentWords(s, f, last.toLocal(), now)),
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
          if (address != null)
            CopyLine(label: s.hookAddress, text: '$address/${hook.id}'),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.hookOn,
            value: hook.on,
            onChanged: (on) => run(on ? 'on' : 'off'),
          ),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.hookSigned,
            value: hook.signed,
            onChanged: (on) async {
              if (on ||
                  await confirmWay(
                    context,
                    s.hookUnsignTitle,
                    s.hookUnsignText,
                    s.hookUnsign,
                  )) {
                await run(on ? 'signed' : 'unsigned');
              }
            },
          ),
          if (!hook.signed)
            Text(
              s.hookUnsignedLine,
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              TapishButton(
                label: s.hookRenew,
                kind: ButtonKind.secondary,
                onPressed: () async {
                  if (!await confirmWay(
                    context,
                    s.hookRenewTitle,
                    s.hookRenewText,
                    s.hookRenew,
                  )) {
                    return;
                  }
                  if (!context.mounted) return;
                  HookKeys? keys;
                  await tryWay(
                    context,
                    ways.hook('renew', id: hook.id).then((made) => keys = made),
                  );
                  if (keys case final keys?) onKeys(keys);
                },
              ),
              TapishButton(
                label: s.hookDelete,
                icon: TapishIcons.trash,
                kind: ButtonKind.ghost,
                onPressed: () async {
                  if (await confirmWay(
                    context,
                    s.hookDeleteTitle,
                    s.hookDeleteText,
                    s.hookDelete,
                  )) {
                    await run('delete');
                  }
                },
              ),
            ],
          ),
          if (requests.isNotEmpty) ...[
            Text(s.hookRecent, style: TapishType.label.copyWith(color: c.ink)),
            for (final request in requests.take(10))
              ArrivalLine(
                title: hookResult(s, request.result),
                text: momentWords(s, f, request.at.toLocal(), now),
                leadId: request.leadId,
              ),
          ],
        ],
      ),
    );
  }
}

/// Something that arrived: what became of it, and the lead it made.
class ArrivalLine extends StatelessWidget {
  const ArrivalLine({
    required this.title,
    required this.text,
    super.key,
    this.leadId,
  });

  final String title;
  final String text;
  final String? leadId;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      child: Row(
        spacing: TapishSpace.s2,
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TapishType.body.copyWith(color: c.ink),
                  ),
                  Text(text, style: TapishType.caption.copyWith(color: c.ink2)),
                ],
              ),
            ),
          ),
          if (leadId case final id?)
            TapishButton(
              label: s.openLead,
              kind: ButtonKind.ghost,
              onPressed: () => context.go(Routes.myLead(id)),
            ),
        ],
      ),
    );
  }
}
