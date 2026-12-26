import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/clauses.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/content_editor.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Shows a part of the paper settings once they are read.
class _Frame extends ConsumerWidget {
  const _Frame({
    required this.title,
    required this.builder,
    this.backTo = Routes.settings,
  });

  final String title;
  final String backTo;
  final List<Widget> Function(
    PaperSettings settings,
    Future<void> Function(Json fields) set,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final online = ref.watch(onlineProvider).value ?? true;
    final found = ref.watch(paperSettingsProvider);
    final changes = ref.watch(paperChangesProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final settings = found.value;
    return SettingsPage(
      title: title,
      backTo: backTo,
      backLabel: backTo == Routes.settings ? null : s.backToPaperSettings,
      children: [
        if (!online)
          TapishBanner(title: s.paperSettingsOffline, kind: BannerKind.offline)
        else if (found.hasError)
          StateMessage(
            icon: TapishIcons.error,
            title: s.couldNotLoad,
            action: s.tryAgain,
            onAction: () => ref.invalidate(paperSettingsProvider),
          )
        else if (settings == null || changes == null)
          ListSkeleton(label: s.startLoading)
        else
          // Is also called by a field that stores after its page is gone.
          ...builder(settings, (fields) async {
            await changes.setSettings(fields);
            container.invalidate(paperSettingsProvider);
          }),
      ],
    );
  }
}

/// INV-10: how documents and invoices look and count.
class PaperSettingsScreen extends ConsumerWidget {
  const PaperSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final workspace = ref.watch(myWorkspaceProvider).value;
    final change = ref.watch(myWorkspaceProvider.notifier);
    return _Frame(
      title: s.paperSettings,
      builder: (settings, set) {
        String? number(String text, int least, int most) =>
            RegExp(r'^\d{1,7}$').hasMatch(text) &&
                int.parse(text) >= least &&
                int.parse(text) <= most
            ? null
            : s.numberBetween(f.integer(least), f.integer(most));

        Future<void> pay([int? at]) async {
          final done = await showTapishDialog<(Json?,)>(
            context,
            (_) => PayDialog(pay: at == null ? null : settings.pay[at]),
          );
          if (done == null || !context.mounted) return;
          final all = settings.pay;
          await saveTap(
            context,
            set({
              'pay': [
                ...all.take(at ?? all.length),
                ?done.$1,
                if (at != null) ...all.skip(at + 1),
              ],
            }),
          );
        }

        Future<void> tax([int? at]) async {
          final done = await showTapishDialog<(Json?,)>(
            context,
            (_) => TaxDialog(tax: at == null ? null : settings.taxes[at]),
          );
          if (done == null || !context.mounted) return;
          final all = settings.taxes;
          await saveTap(
            context,
            set({
              'taxes': [
                ...all.take(at ?? all.length),
                ?done.$1,
                if (at != null) ...all.skip(at + 1),
              ],
            }),
          );
        }

        return [
          SettingsSection(
            title: s.payDetails,
            text: s.payDetailsText,
            children: [
              for (final (i, p) in settings.pay.indexed)
                MenuRow(
                  label: '${p['name']}',
                  icon: TapishIcons.bank,
                  detail: [
                    '${p['currency']}',
                    for (final line in jsonList(p['lines']).take(2))
                      '${line['label']}: ${line['value']}',
                  ].join(' · '),
                  onPressed: () => pay(i),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: s.addPay,
                  icon: TapishIcons.plus,
                  kind: ButtonKind.secondary,
                  onPressed: settings.pay.length < 20 ? pay : null,
                ),
              ),
            ],
          ),
          if (workspace != null)
            SettingsSection(
              title: s.yourDetails,
              text: s.yourDetailsText,
              children: [
                for (final (field, label, longest, lines) in [
                  ('legal_name', s.legalName, 120, 1),
                  ('address', s.postalAddress, 300, 3),
                  ('contact_email', s.email, 254, 1),
                  ('phone', s.phone, 40, 1),
                  ('tax_id_label', s.taxIdName, 40, 1),
                  ('tax_id', s.taxId, 40, 1),
                ])
                  SavingField(
                    key: ValueKey(field),
                    label: label,
                    initial: workspace.workspace[field] as String? ?? '',
                    longest: longest,
                    lines: lines,
                    help: field == 'tax_id_label' ? s.taxIdNameHelp : null,
                    save: (text) => change.setWorkspace({
                      field: text.isEmpty ? null : text,
                    }),
                  ),
              ],
            ),
          SettingsSection(
            title: s.invoicesTab,
            children: [
              SavingField(
                label: s.prefixLabel,
                initial: settings.prefix,
                longest: 12,
                help: s.prefixHelp('${settings.prefix}0001'),
                check: (text) => RegExp(r'^[A-Za-z0-9/_-]+$').hasMatch(text)
                    ? null
                    : s.prefixWrong,
                save: (text) => set({'invoice_prefix': text}),
              ),
              SavingField(
                label: s.firstNumber,
                initial: '${settings.firstInvoice}',
                longest: 7,
                help: s.firstNumberHelp,
                keyboard: TextInputType.number,
                check: (text) => number(text, 1, 9999999),
                save: (text) => set({'first_invoice': int.tryParse(text) ?? 1}),
              ),
              SavingField(
                label: s.daysToPay,
                initial: '${settings.days}',
                longest: 3,
                keyboard: TextInputType.number,
                check: (text) => number(text, 0, 365),
                save: (text) => set({'days': int.tryParse(text) ?? 14}),
              ),
              SavingField(
                label: s.notes,
                initial: settings.notes,
                longest: 2000,
                lines: 3,
                save: (text) => set({'notes': text}),
              ),
              SavingField(
                label: s.termsTitle,
                initial: settings.terms,
                longest: 5000,
                lines: 3,
                save: (text) => set({'terms': text}),
              ),
            ],
          ),
          SettingsSection(
            title: s.taxesTitle,
            text: s.taxNote,
            children: [
              for (final (i, t) in settings.taxes.indexed)
                MenuRow(
                  label:
                      '${t['label']} ${rateText((t['rate']! as num).toInt(), f)}',
                  icon: TapishIcons.edit,
                  detail: t['withheld'] == true ? s.taxWithheld : null,
                  onPressed: () => tax(i),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: s.addTax,
                  icon: TapishIcons.plus,
                  kind: ButtonKind.secondary,
                  onPressed: settings.taxes.length < 4 ? tax : null,
                ),
              ),
              SavingField(
                label: s.reverseNoteLabel,
                initial: settings.reverseNote,
                longest: 200,
                lines: 2,
                save: (text) => set({
                  'reverse_note': text.isEmpty
                      ? const PaperSettings({}).reverseNote
                      : text,
                }),
              ),
            ],
          ),
          SettingsSection(
            title: s.remindTitle,
            text: s.remindText,
            children: [
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  for (final day in {-7, -3, -1, 0, 1, 3, 7, 14, 30})
                    TapishCheck(
                      label: day < 0
                          ? s.daysBefore(-day)
                          : day == 0
                          ? s.onTheDay
                          : s.daysAfter(day),
                      value: settings.remindDays.contains(day),
                      // One to eight days, as the database keeps it.
                      onChanged:
                          (settings.remindDays.contains(day)
                              ? settings.remindDays.length < 2
                              : settings.remindDays.length > 7)
                          ? null
                          : (on) => saveTap(
                              context,
                              set({
                                'remind_days': [
                                  for (final d in {
                                    ...settings.remindDays,
                                    if (on) day,
                                  })
                                    if (on || d != day) d,
                                ]..sort(),
                              }),
                            ),
                    ),
                ],
              ),
              for (final (field, label, value, lines) in [
                (
                  'invoice_subject',
                  s.invoiceMailSubject,
                  settings.invoiceSubject,
                  1,
                ),
                ('invoice_body', s.invoiceMailBody, settings.invoiceBody, 8),
                (
                  'remind_subject',
                  s.remindMailSubject,
                  settings.remindSubject,
                  1,
                ),
                ('remind_body', s.remindMailBody, settings.remindBody, 8),
              ])
                SavingField(
                  key: ValueKey(field),
                  label: label,
                  initial: value,
                  longest: lines == 1 ? 200 : 5000,
                  lines: lines,
                  help: lines == 1 ? null : s.paperWordsHelp,
                  check: (text) => lines > 1 && !text.contains('{{paper.link}}')
                      ? s.needsLink
                      : null,
                  save: (text) async {
                    if (text.isNotEmpty) await set({field: text});
                  },
                ),
            ],
          ),
          SettingsSection(
            title: s.documentsPlace,
            children: [
              SavingField(
                label: s.validDaysLabel,
                initial: '${settings.validDays}',
                longest: 3,
                keyboard: TextInputType.number,
                check: (text) => number(text, 1, 365),
                save: (text) => set({'valid_days': int.tryParse(text) ?? 14}),
              ),
              MenuRow(
                label: s.clausesTitle,
                icon: TapishIcons.contracts,
                detail: s.clausesRow,
                onPressed: () => context.go(Routes.clauses),
              ),
            ],
          ),
          SettingsSection(
            title: s.timePlace,
            children: [
              ChoiceField<int>(
                label: s.roundLabel,
                value: settings.roundMinutes,
                options: {
                  0: s.roundNone,
                  for (final minutes in [5, 6, 10, 15, 30, 60])
                    minutes: s.roundUp(minutes),
                },
                onPicked: (minutes) =>
                    saveTap(context, set({'round_minutes': minutes})),
              ),
            ],
          ),
        ];
      },
    );
  }
}

/// CON-08: the usual parts of a contract.
class ClausesScreen extends ConsumerWidget {
  const ClausesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final country = ref.watch(myWorkspaceProvider).value?.country;
    return _Frame(
      title: s.clausesTitle,
      backTo: Routes.paperSettings,
      builder: (settings, set) => [
        TapishBanner(
          icon: TapishIcons.info,
          title: s.clausesNote,
          text: s.clausesNoteText,
        ),
        _Clauses(
          start: settings.clauses ?? starterClauses(regions[country]?.$1),
          own: settings.clauses != null,
          set: set,
        ),
      ],
    );
  }
}

class _Clauses extends StatefulWidget {
  const _Clauses({required this.start, required this.own, required this.set});

  final List<Json> start;
  final bool own;
  final Future<void> Function(Json fields) set;

  @override
  State<_Clauses> createState() => _ClausesState();
}

class _ClausesState extends State<_Clauses> {
  late List<Json> _all = widget.start;
  bool _changed = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s4,
      children: [
        SectionsEditor(
          title: s.partsTitle,
          sections: _all,
          onChanged: (all) => setState(() {
            _all = all;
            _changed = true;
          }),
        ),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: s.saveChanges,
              onPressed: _changed
                  ? () async {
                      await saveTap(context, widget.set({'clauses': _all}));
                      if (!context.mounted) return;
                      setState(() => _changed = false);
                      showTapishSnack(context, s.saved);
                    }
                  : null,
            ),
            if (widget.own)
              TapishButton(
                label: s.clausesReset,
                kind: ButtonKind.ghost,
                onPressed: () =>
                    saveTap(context, widget.set({'clauses': null})),
              ),
          ],
        ),
      ],
    );
  }
}

/// Where money can be sent to: a name, lines with labels, a link.
class PayDialog extends ConsumerStatefulWidget {
  const PayDialog({super.key, this.pay});

  final Json? pay;

  @override
  ConsumerState<PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends ConsumerState<PayDialog> {
  late String _currency =
      widget.pay?['currency'] as String? ??
      ref.read(myWorkspaceProvider).value?.currency ??
      'USD';
  late final _name = TextEditingController(
    text: widget.pay?['name'] as String?,
  );
  late final _lines = TextEditingController(
    text: [
      for (final line in jsonList(widget.pay?['lines']))
        '${line['label']}: ${line['value']}',
    ].join('\n'),
  );
  late final _link = TextEditingController(
    text: widget.pay?['link'] as String?,
  );
  late final _note = TextEditingController(
    text: widget.pay?['note'] as String?,
  );
  final Map<String, String> _errors = {};

  @override
  void dispose() {
    for (final text in [_name, _lines, _link, _note]) {
      text.dispose();
    }
    super.dispose();
  }

  void _save() {
    final s = Strings.of(context);
    final lines = [
      for (final line in _lines.text.split('\n'))
        if (line.trim().isNotEmpty)
          switch (line.indexOf(':')) {
            > 0 && final at => {
              'label': line.substring(0, at).trim(),
              'value': line.substring(at + 1).trim(),
            },
            _ => null,
          },
    ];
    final link = _link.text.trim();
    setState(() {
      _errors
        ..clear()
        ..addAll({
          if (_name.text.trim().isEmpty) 'name': s.payNameEmpty,
          if (lines.any((l) => l == null || l['value']!.isEmpty) ||
              lines.length > 12)
            'lines': s.payLinesWrong,
          if (lines.isEmpty && link.isEmpty) 'lines': s.payLinesEmpty,
          if (link.isNotEmpty && !RegExp(r'^https://\S+\.\S+$').hasMatch(link))
            'link': s.payLinkWrong,
        });
    });
    if (_errors.isNotEmpty) return;
    Navigator.pop<(Json?,)>(context, (
      {
        'id': widget.pay?['id'] ?? newId(),
        'name': _name.text.trim(),
        'currency': _currency,
        'lines': lines,
        if (link.isNotEmpty) 'link': link,
        if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final isNew = widget.pay == null;
    return TapishDialog(
      title: isNew ? s.addPay : s.changePay,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        if (!isNew)
          TapishButton(
            label: s.takeOff,
            kind: ButtonKind.secondary,
            onPressed: () => Navigator.pop<(Json?,)>(context, (null,)),
          ),
        TapishButton(label: s.saveChanges, onPressed: _save),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.payName,
            controller: _name,
            help: s.payNameHelp,
            error: _errors['name'],
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
          ),
          ChoiceField<String>(
            label: s.currency,
            value: _currency,
            options: CurrencyDialog.options(s),
            searchLabel: s.searchCurrencies,
            nothing: s.noCurrency,
            onPicked: (code) => setState(() => _currency = code),
          ),
          TapishField(
            label: s.payLines,
            controller: _lines,
            lines: 5,
            help: s.payLinesHelp,
            error: _errors['lines'],
            inputFormatters: [LengthLimitingTextInputFormatter(2000)],
          ),
          TapishField(
            label: s.payLinkLabel,
            controller: _link,
            help: s.payLinkHelp,
            error: _errors['link'],
            keyboard: TextInputType.url,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
          ),
          TapishField(
            label: s.note,
            controller: _note,
            lines: 2,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
          ),
        ],
      ),
    );
  }
}
