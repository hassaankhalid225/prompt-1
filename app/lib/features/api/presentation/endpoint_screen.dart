import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/api/data/my_api.dart';
import 'package:tapish/features/api/domain/api.dart';
import 'package:tapish/features/api/presentation/api_words.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/settings/presentation/confirm_identity.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SET-13: one address, what it is told, and what became of each message.
class EndpointScreen extends ConsumerStatefulWidget {
  const EndpointScreen(this.id, {super.key});

  /// "new" for one that does not exist yet.
  final String id;

  @override
  ConsumerState<EndpointScreen> createState() => _EndpointScreenState();
}

class _EndpointScreenState extends ConsumerState<EndpointScreen> {
  final _address = TextEditingController();
  final _about = TextEditingController();
  final Set<String> _events = {};
  bool _filled = false;
  bool _edited = false;
  bool _asked = false;
  bool _busy = false;

  bool get _isNew => widget.id == 'new';
  ApiNotifier get _api => ref.read(apiProvider.notifier);

  @override
  void dispose() {
    _address.dispose();
    _about.dispose();
    super.dispose();
  }

  String? _addressProblem(Strings s) {
    final text = _address.text.trim();
    final uri = Uri.tryParse(text);
    return !text.toLowerCase().startsWith('https://')
        ? s.apiHookHttps
        : uri == null || !uri.host.contains('.')
        ? s.apiHookBadAddress
        : null;
  }

  Future<void> _save(Endpoint? held) async {
    final s = Strings.of(context);
    setState(() => _asked = true);
    if (_addressProblem(s) != null || _events.isEmpty) return;
    final address = _address.text.trim();
    final moved =
        held == null ||
        held.address != address ||
        held.events.length != _events.length ||
        !held.events.containsAll(_events);
    if (moved && !await confirmIdentity(context, s.apiHookWhy)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    final router = GoRouter.of(context);
    final done = await tryApi(
      context,
      _api.endpoint(
        _isNew ? 'new' : 'save',
        id: held?.id,
        data: {
          'address': address,
          'about': _about.text.trim(),
          'events': [
            for (final e in endpointEvents)
              if (_events.contains(e)) e,
          ],
        },
      ),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (done != null) _edited = false;
    });
    if (done == null) return;
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    await _secret(done.secret);
    if (_isNew) router.go(Routes.endpoint(done.id!));
  }

  Future<void> _secret(String? secret) async {
    if (secret == null || !mounted) return;
    final s = Strings.of(context);
    await showOnce(
      context,
      title: s.apiHookSecretOnce,
      label: s.apiHookSecret,
      value: secret,
    );
  }

  /// Does [action] and shows the secret that it may bring.
  Future<bool> _do(String action) async {
    final done = await tryApi(context, _api.endpoint(action, id: widget.id));
    await _secret(done?.secret);
    return done != null;
  }

  Future<void> _keep() async {
    if (await confirmIdentity(context, Strings.of(context).apiHookKeepWhy) &&
        mounted) {
      await _do('keep');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    return UnsavedForm(
      changed: _edited,
      child: ApiPage(
        title: _isNew ? s.apiHookNew : s.apiHookEdit,
        backTo: Routes.api,
        backLabel: s.apiBack,
        builder: (setup) {
          final held = setup.endpoints
              .where((e) => e.id == widget.id)
              .firstOrNull;
          if (!_isNew && held == null) {
            return [
              StateMessage(
                title: s.apiHookGone,
                action: s.apiBack,
                onAction: () => context.go(Routes.api),
              ),
            ];
          }
          if (!_filled) {
            _filled = true;
            _address.text = held?.address ?? '';
            _about.text = held?.about ?? '';
            _events.addAll(held?.events ?? const {});
          }
          final paid = setup.plan != PlanName.free;
          void edited(_) => setState(() => _edited = true);
          return [
            if (!paid) PlanBanner(_isNew ? s.apiPlan : s.apiPaused),
            if (paid && held?.state == EndpointState.failing)
              TapishBanner(
                kind: BannerKind.error,
                title: s.apiHookFailing,
                text: s.apiHookFailingText,
                action: TapishButton(
                  label: s.apiHookOn,
                  kind: ButtonKind.secondary,
                  onPressed: () => _do('on'),
                ),
              ),
            if (paid && held?.state == EndpointState.check)
              TapishBanner(
                kind: BannerKind.warning,
                title: s.apiHookCheck,
                text: s.apiHookCheckText(held!.madeBy),
                action: TapishButton(
                  label: s.apiHookKeep,
                  kind: ButtonKind.secondary,
                  onPressed: _keep,
                ),
              ),
            if (paid || !_isNew) ...[
              if (held != null &&
                  (held.state == EndpointState.on ||
                      held.state == EndpointState.off))
                TapishCheck(
                  kind: CheckKind.toggle,
                  label: s.apiHookSwitch,
                  value: held.state == EndpointState.on,
                  onChanged: (on) => _do(on ? 'on' : 'off'),
                ),
              TapishField(
                label: s.apiHookAddress,
                controller: _address,
                help: s.apiHookAddressHelp,
                keyboard: TextInputType.url,
                error: _asked ? _addressProblem(s) : null,
                inputFormatters: [LengthLimitingTextInputFormatter(500)],
                onChanged: edited,
              ),
              TapishField(
                label: s.apiHookAbout,
                controller: _about,
                inputFormatters: [LengthLimitingTextInputFormatter(80)],
                onChanged: edited,
              ),
              SettingsSection(
                title: s.apiHookWhich,
                text: s.apiHookTrust,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final event in endpointEvents)
                        TapishCheck(
                          label: eventWord(s, event),
                          value: _events.contains(event),
                          onChanged: (on) => setState(() {
                            on ? _events.add(event) : _events.remove(event);
                            _edited = true;
                          }),
                        ),
                    ],
                  ),
                  if (_asked && _events.isEmpty)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        s.apiHookNoEvent,
                        style: soft.copyWith(color: c.crimson),
                      ),
                    ),
                ],
              ),
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  TapishButton(
                    label: _isNew ? s.hookMake : s.saveChanges,
                    loading: _busy,
                    onPressed: paid && (_isNew || _edited)
                        ? () => _save(held)
                        : null,
                  ),
                  if (held != null) ...[
                    if (paid && held.state == EndpointState.on)
                      TapishButton(
                        label: s.apiHookTest,
                        kind: ButtonKind.secondary,
                        onPressed: () async {
                          if (await _do('test') && context.mounted) {
                            showTapishSnack(context, s.apiHookTested);
                          }
                        },
                      ),
                    if (paid && held.state != EndpointState.check)
                      TapishButton(
                        label: s.apiHookNewSecret,
                        kind: ButtonKind.ghost,
                        onPressed: () async {
                          if (await confirmWay(
                                context,
                                s.apiHookNewSecretTitle,
                                s.apiHookNewSecretText,
                                s.apiHookNewSecret,
                              ) &&
                              context.mounted &&
                              await confirmIdentity(
                                context,
                                s.apiHookNewSecretWhy,
                              ) &&
                              mounted) {
                            await _do('secret');
                          }
                        },
                      ),
                    TapishButton(
                      label: s.hookDelete,
                      icon: TapishIcons.trash,
                      kind: ButtonKind.ghost,
                      onPressed: () async {
                        final router = GoRouter.of(context);
                        if (await confirmWay(
                              context,
                              s.apiHookDeleteTitle,
                              s.apiHookDeleteText,
                              s.hookDelete,
                            ) &&
                            mounted) {
                          ref
                              .read(unsavedProvider.notifier)
                              .set(unsaved: false);
                          if (await _do('delete')) router.go(Routes.api);
                        }
                      },
                    ),
                  ],
                ],
              ),
              if (held != null) _Log(held),
            ],
          ];
        },
      ),
    );
  }
}

class _Log extends ConsumerStatefulWidget {
  const _Log(this.endpoint);

  final Endpoint endpoint;

  @override
  ConsumerState<_Log> createState() => _LogState();
}

class _LogState extends ConsumerState<_Log> {
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final all = ref.watch(deliveriesProvider(widget.endpoint.id));
    final body = TapishType.body.copyWith(color: c.ink);
    final shown = [
      for (final d in all.value ?? const <Delivery>[])
        if (!_failed ||
            d.state == DeliveryState.failed ||
            d.state == DeliveryState.waiting && d.tries > 0)
          d,
    ];
    return SettingsSection(
      title: s.apiLog,
      text: s.apiLogText,
      children: [
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TapishSegmented<bool>(
              value: _failed,
              options: {false: s.apiLogAll, true: s.apiLogFailed},
              onChanged: (failed) => setState(() => _failed = failed),
            ),
            TapishButton(
              label: s.apiLogRefresh,
              kind: ButtonKind.ghost,
              onPressed: () => ref.invalidate(apiProvider),
            ),
          ],
        ),
        if (all.value == null && !all.hasError)
          ListSkeleton(label: s.startLoading)
        else if (all.hasError && all.value == null)
          Text(s.couldNotLoad, style: body)
        else if (shown.isEmpty)
          Text(_failed ? s.apiLogNoneFailed : s.apiHookQuiet, style: body),
        for (final d in shown) _LogRow(d, key: ValueKey(d.id)),
      ],
    );
  }
}

class _LogRow extends ConsumerStatefulWidget {
  const _LogRow(this.data, {super.key});

  final Delivery data;

  @override
  ConsumerState<_LogRow> createState() => _LogRowState();
}

class _LogRowState extends ConsumerState<_LogRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final d = widget.data;
    final now = DateTime.now();
    final label = TapishType.label.copyWith(color: c.ink);
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    String at(DateTime time) => momentWords(s, f, time.toLocal(), now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        Semantics(
          expanded: _open,
          child: MenuRow(
            label: eventWord(s, d.event),
            icon: _open ? TapishIcons.chevronUp : TapishIcons.chevronDown,
            detail: [
              deliveryWord(s, f, d, now),
              at(d.at),
              if (d.tries > 0) answerWord(s, d),
              if (d.tries > 1) s.apiLogTries(d.tries),
            ].join(' · '),
            onPressed: () => setState(() => _open = !_open),
          ),
        ),
        if (_open) ...[
          if (d.ms case final ms?) Text(s.apiLogTook(ms), style: soft),
          if (d.tried.length > 1)
            Text([for (final t in d.tried) at(t)].join(' · '), style: soft),
          Text(s.apiLogMessage, style: label),
          CodeBlock(const JsonEncoder.withIndent('  ').convert(d.body)),
          if (d.reply.isNotEmpty) ...[
            Text(s.apiLogReply, style: label),
            // Written by the other side: only ever a text.
            Text(d.reply, style: soft),
          ],
          if (d.state != DeliveryState.waiting)
            Align(
              alignment: Alignment.centerLeft,
              child: TapishButton(
                label: s.apiLogAgain,
                kind: ButtonKind.secondary,
                onPressed: () async {
                  final done = await tryApi(
                    context,
                    ref.read(apiProvider.notifier).sendAgain(d.id),
                  );
                  if (context.mounted && done != null) {
                    showTapishSnack(
                      context,
                      done ? s.apiLogAgainDone : s.apiHookOffNow,
                    );
                  }
                },
              ),
            ),
        ],
      ],
    );
  }
}
