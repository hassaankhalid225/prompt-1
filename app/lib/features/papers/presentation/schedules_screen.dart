import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/presentation/compose.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/content_editor.dart';
import 'package:tapish/features/papers/presentation/paper_editor.dart';
import 'package:tapish/features/papers/presentation/paper_parts.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/papers/presentation/papers_screen.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// INV-07: invoices that come again.
class SchedulesScreen extends ConsumerWidget {
  const SchedulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final loaded = ref.watch(schedulesProvider);
    final clients = {
      for (final c in ref.watch(clientsProvider).value ?? const <Client>[])
        c.id: c.name,
    };
    final all = [...?loaded.value]
      ..sort((a, b) => a.nextOn.compareTo(b.nextOn));
    void add() => context.go(Routes.newSchedule);
    return PlaceFrame(
      title: s.moneyPlace,
      tabs: moneyTabs(s),
      at: Routes.schedules,
      slivers: [
        SliverToBoxAdapter(
          child: loaded.hasError
              ? StateMessage(
                  icon: TapishIcons.error,
                  title: s.couldNotLoad,
                  action: s.tryAgain,
                  onAction: () => ref.invalidate(schedulesProvider),
                )
              : !loaded.hasValue
              ? ListSkeleton(label: s.startLoading)
              : all.isEmpty
              ? StateMessage(
                  icon: TapishIcons.retry,
                  title: s.schedulesNone,
                  text: s.schedulesNoneText,
                  action: s.newSchedule,
                  onAction: add,
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TapishSpace.s4,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TapishButton(
                      label: s.newSchedule,
                      icon: TapishIcons.plus,
                      onPressed: add,
                    ),
                  ),
                ),
        ),
        SliverList.builder(
          itemCount: all.length,
          itemBuilder: (context, i) {
            final one = all[i];
            return MoneyRow(
              title: one.name,
              line: [
                clients[one.clientId] ?? '',
                one.every.word(s),
                if (one.problem != null)
                  s.scheduleStopped
                else if (one.isOn)
                  s.nextOn(f.day(one.nextOn))
                else
                  s.scheduleOff,
                if (one.automatic) s.sentByItself else s.madeAsDraft,
              ].where((t) => t.isNotEmpty).join(' · '),
              amount: f.money(one.amount),
              waiting: one.waiting,
              onPressed: () => context.go(Routes.schedule(one.id)),
            );
          },
        ),
      ],
    );
  }
}

/// INV-08.
class ScheduleEditor extends ConsumerWidget {
  const ScheduleEditor({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final all = ref.watch(schedulesProvider);
    final settings = ref.watch(paperSettingsProvider);
    final ready =
        all.hasValue &&
        ref.watch(clientsProvider).hasValue &&
        ref.watch(contactsProvider).hasValue &&
        ref.watch(myWorkspaceProvider).hasValue &&
        !settings.isLoading;
    if (!ready) {
      return SingleChildScrollView(child: ListSkeleton(label: s.startLoading));
    }
    final one = all.requireValue.where((x) => x.id == id).firstOrNull;
    if (id != null && one == null) {
      return StateMessage(
        icon: TapishIcons.retry,
        title: s.paperGone,
        action: s.back,
        onAction: () => context.go(Routes.schedules),
      );
    }
    return _Editor(one, settings.value ?? const PaperSettings({}));
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.schedule, this.settings);

  final Schedule? schedule;
  final PaperSettings settings;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final Schedule? _one = widget.schedule;
  late String? _client = _one?.clientId;
  late String _name = _one?.name ?? '';
  late String _currency =
      _one?.currency ?? ref.read(myWorkspaceProvider).requireValue.currency;
  late Json _content =
      _one?.content ??
      startContent(PaperKind.invoice, widget.settings, currency: _currency);
  late int _days = _one?.days ?? widget.settings.days;
  late Every _every = _one?.every ?? Every.month;
  late DateTime _next = _one?.nextOn ?? dayOf(DateTime.now());
  late DateTime? _until = _one?.endsOn;
  late bool _on = _one?.isOn ?? true;
  late bool _automatic = _one?.automatic ?? false;
  late String? _email = _one?.toEmail;
  List<Receiver> _people = const [];
  bool _changed = false;
  bool _saving = false;
  final Map<String, String> _errors = {};

  void _set(VoidCallback change) => setState(() {
    change();
    _changed = true;
  });

  Future<void> _save() async {
    final s = Strings.of(context);
    final changes = ref.read(paperChangesProvider);
    final to = _people.where((p) => p.email == _email).firstOrNull;
    setState(() {
      _errors
        ..clear()
        ..addAll({
          if (_client == null) 'client': s.sendNoClient,
          if (_name.trim().isEmpty) 'name': s.scheduleNoName,
          if (jsonList(_content['items']).isEmpty) 'items': s.sendNoItems,
          if (_automatic && to == null) 'email': s.scheduleNoEmail,
          if (_automatic &&
              _content['pay'] == null &&
              _content['no_pay'] != true)
            'pay': s.sendNoPay,
        });
    });
    if (_errors.isNotEmpty || changes == null || _saving) return;
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    final fields = <String, Object?>{
      'name': _name.trim(),
      'currency': _currency,
      'content': _content,
      'days': _days,
      'every': _every.name,
      'next_on': dayText(_next),
      'ends_on': _until == null ? null : dayText(_until!),
      'is_on': _on,
      'automatic': _automatic,
      'to_email': to?.email,
      'to_name': to?.name ?? '',
    };
    if (_one case final one?) {
      await changes.editSchedule(one.id, {
        ...fields,
        // The day of the month is counted from the first one.
        if (_next != one.nextOn || _every != one.every)
          'first_on': dayText(_next),
      });
    } else {
      await changes.addSchedule({
        for (final MapEntry(:key, :value) in fields.entries) key: ?value,
        'client_id': _client,
        'first_on': dayText(_next),
      });
    }
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    if (mounted) showTapishSnack(context, s.saved);
    router.go(Routes.schedules);
  }

  Future<void> _delete() async {
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final sure = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.deleteScheduleTitle,
        text: s.deleteScheduleText,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
          TapishButton(
            label: s.deleteSchedule,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (sure != true) return;
    await ref.read(paperChangesProvider)?.removeSchedule(_one!.id);
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    router.go(Routes.schedules);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final clients = [
      for (final client in ref.watch(clientsProvider).value ?? const <Client>[])
        if (client.id == _client ||
            (client.archivedAt == null && client.marketplace == null))
          client,
    ]..sort((a, b) => a.name.compareTo(b.name));
    final people = _people = _client == null
        ? const <Receiver>[]
        : receiversOf(ref, clientId: _client);
    final demo = ref.watch(demoProvider);
    final after = _every.after(_next, _next);
    return UnsavedForm(
      changed: _changed,
      child: PaperPage(
        title: _one?.name ?? s.newSchedule,
        back: Routes.schedules,
        main: [
          if (_one?.problem case final why?)
            TapishBanner(
              kind: BannerKind.warning,
              title: s.scheduleStopped,
              text: paperRefused(s, why) ?? s.scheduleStoppedText,
            ),
          if (demo) TapishBanner(icon: TapishIcons.info, title: s.scheduleDemo),
          if (_errors.isNotEmpty)
            Semantics(
              liveRegion: true,
              child: TapishBanner(
                kind: BannerKind.warning,
                title: s.checkThese,
                text: _errors.values.join('\n'),
              ),
            ),
          ChoiceField<String>(
            label: s.client,
            value: _client,
            options: {for (final client in clients) client.id: client.name},
            searchLabel: s.searchClients,
            nothing: s.noClientMatch,
            // Its invoices stay with the client they were made for.
            onPicked: _one != null
                ? null
                : (id) => _set(() {
                    _client = id;
                    final client = clients.firstWhere((c) => c.id == id);
                    _days = client.paymentDays ?? _days;
                    final contacts =
                        ref.read(contactsProvider).value ?? const <Contact>[];
                    _email =
                        contacts
                            .where((p) => p.clientId == id && p.getsInvoices)
                            .firstOrNull
                            ?.email ??
                        contacts
                            .where((p) => p.clientId == id && p.email != null)
                            .firstOrNull
                            ?.email;
                    if (jsonList(_content['items']).isEmpty) {
                      _currency = client.currency ?? _currency;
                      _content = {
                        ..._content,
                        'pay': ?payFor(widget.settings.pay, _currency),
                      };
                    }
                  }),
          ),
          DocField(
            label: s.scheduleName,
            initial: _name,
            onChanged: (text) => _set(() => _name = text),
          ),
          ChoiceField<Every>(
            label: s.howOften,
            value: _every,
            options: {for (final every in Every.values) every: every.word(s)},
            onPicked: (every) => _set(() => _every = every),
          ),
          DateField(
            label: s.nextInvoiceOn,
            needed: true,
            value: _next,
            onChanged: (day) => _set(() => _next = day ?? _next),
          ),
          Text(
            s.thenOn(f.day(after)),
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
          DateField(
            label: s.lastDay,
            value: _until,
            onChanged: (day) => _set(() => _until = day),
          ),
          ChoiceField<String>(
            label: s.currency,
            value: _currency,
            options: CurrencyDialog.options(s),
            searchLabel: s.searchCurrencies,
            nothing: s.noCurrency,
            onPicked: (code) => _set(() {
              _currency = code;
              if (_content['no_pay'] != true) {
                _content = {
                  ..._content,
                  'pay': ?payFor(widget.settings.pay, code),
                };
              }
            }),
          ),
          ChoiceField<int>(
            label: s.payWithin,
            value: _days,
            options: {
              for (final days in {0, 7, 14, 21, 30, 45, 60, _days})
                days: days == 0 ? s.payAtOnce : s.paymentTermsIs(days),
            },
            onPicked: (days) => _set(() => _days = days),
          ),
          ContentEditor(
            kind: PaperKind.invoice,
            content: _content,
            currency: _currency,
            settings: widget.settings,
            again: true,
            onChanged: (content) => _set(() => _content = content),
          ),
          DocHeading(s.whatHappens),
          TapishCheck(
            kind: CheckKind.radio,
            label: s.autoDraft,
            value: !_automatic,
            onChanged: (_) => _set(() => _automatic = false),
          ),
          TapishCheck(
            kind: CheckKind.radio,
            label: s.autoSend,
            value: _automatic,
            onChanged: (_) => _set(() => _automatic = true),
          ),
          if (people.isNotEmpty)
            ChoiceField<String>(
              label: s.mailTo,
              value: people.any((p) => p.email == _email) ? _email : null,
              options: {
                for (final p in people)
                  p.email: p.name.isEmpty ? p.email : '${p.name} · ${p.email}',
              },
              onPicked: (email) => _set(() => _email = email),
            ),
          if (_automatic)
            Text(
              s.autoSendText,
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.scheduleIsOn,
            value: _on,
            onChanged: (on) => _set(() => _on = on),
          ),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              TapishButton(
                label: s.saveChanges,
                loading: _saving,
                loadingLabel: s.working,
                onPressed: _saving ? null : _save,
              ),
              if (_one != null)
                TapishButton(
                  label: s.deleteSchedule,
                  icon: TapishIcons.trash,
                  kind: ButtonKind.ghost,
                  onPressed: _saving ? null : _delete,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
