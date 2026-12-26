import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/paper_parts.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// A field with its own controller, for text that lives in a document.
class DocField extends StatefulWidget {
  const DocField({
    required this.label,
    required this.initial,
    required this.onChanged,
    super.key,
    this.lines = 1,
    this.longest = 200,
    this.help,
    this.error,
    this.keyboard,
  });

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  final int lines;
  final int longest;
  final String? help;
  final String? error;
  final TextInputType? keyboard;

  @override
  State<DocField> createState() => _DocFieldState();
}

class _DocFieldState extends State<DocField> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TapishField(
    label: widget.label,
    controller: _text,
    lines: widget.lines,
    help: widget.help,
    error: widget.error,
    keyboard: widget.keyboard,
    inputFormatters: [
      LengthLimitingTextInputFormatter(widget.longest),
      if (widget.lines == 1) FilteringTextInputFormatter.singleLineFormatter,
    ],
    onChanged: widget.onChanged,
  );
}

enum _Cut { none, percent, amount }

/// A discount or a deposit: nothing, a part, or an amount.
class CutField extends StatefulWidget {
  const CutField({
    required this.label,
    required this.value,
    required this.currency,
    required this.onChanged,
    super.key,
  });

  final String label;
  final Json? value;
  final String currency;

  /// Null when there is none. Not called while the text is not a number.
  final ValueChanged<Json?> onChanged;

  @override
  State<CutField> createState() => _CutFieldState();
}

class _CutFieldState extends State<CutField> {
  final _text = TextEditingController();
  late _Cut _kind = switch (widget.value) {
    {'percent': _} => _Cut.percent,
    {'minor': _} => _Cut.amount,
    _ => _Cut.none,
  };
  bool _ready = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final f = Formats.of(context);
    _text.text = switch (widget.value) {
      {'percent': final num p} => decimalText(p.toInt(), 2, f.number),
      {'minor': final num m} => f.editable(Money(m.toInt(), widget.currency)),
      _ => '',
    };
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _typed() {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final text = _text.text.trim();
    if (_kind == _Cut.none || text.isEmpty) {
      setState(() => _error = null);
      return widget.onChanged(null);
    }
    if (_kind == _Cut.percent) {
      final percent = parsePercent(text, f.number);
      setState(() => _error = percent == null ? s.percentWrong : null);
      if (percent != null) widget.onChanged({'percent': percent});
      return;
    }
    final minor = amountOf(text, widget.currency, f);
    setState(() => _error = minor == null ? s.priceWrong : null);
    if (minor != null) widget.onChanged({'minor': minor});
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        ChoiceField<_Cut>(
          label: widget.label,
          value: _kind,
          options: {
            _Cut.none: s.cutNone,
            _Cut.percent: s.cutPercent,
            _Cut.amount: s.cutAmount,
          },
          onPicked: (kind) {
            _text.clear();
            _kind = kind;
            _typed();
          },
        ),
        if (_kind != _Cut.none)
          TapishField(
            label: _kind == _Cut.percent
                ? s.percentLabel
                : s.amountIn(widget.currency),
            controller: _text,
            error: _error,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _typed(),
          ),
      ],
    );
  }
}

/// The amount "0", "12.50" or, where it is allowed, "-20".
int? amountOf(String text, String currency, Formats f, {bool below = false}) {
  var typed = text.trim();
  final minus = below && (typed.startsWith('-') || typed.startsWith('−'));
  if (minus) typed = typed.substring(1).trim();
  if (RegExp(r'^0+([.,]0*)?$').hasMatch(typed)) return 0;
  try {
    final minor = f.parseMoney(typed, currency).minor;
    return minus ? -minor : minor;
  } on AmountProblem {
    return null;
  }
}

/// What stands in a proposal, a contract, an invoice, or an invoice that comes
/// again.
class ContentEditor extends StatelessWidget {
  const ContentEditor({
    required this.kind,
    required this.content,
    required this.currency,
    required this.settings,
    required this.onChanged,
    super.key,
    this.again = false,
    this.belowItems = const [],
  });

  final PaperKind kind;
  final Json content;
  final String currency;
  final PaperSettings settings;
  final ValueChanged<Json> onChanged;

  /// Whether it is for an invoice that comes again.
  final bool again;

  /// More ways to add lines.
  final List<Widget> belowItems;

  void _put(String key, Object? value) {
    final next = {...content};
    if (value == null || value == '' || value == false) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    onChanged(next);
  }

  static List<Json> _with(List<Json> all, int at, Json? value) => [
    ...all.take(at),
    ?value,
    ...all.skip(at + 1),
  ];

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final invoice = kind == PaperKind.invoice;
    final items = jsonList(content['items']);
    final taxes = jsonList(content['taxes']);
    final amounts = Amounts.of(content);
    final pay = content['pay'] as Json?;

    Future<void> item([int? at]) async {
      final done = await showTapishDialog<ItemResult>(
        context,
        (_) => ItemDialog(
          item: at == null ? null : items[at],
          currency: currency,
          canBeOptional: kind == PaperKind.proposal,
          canMoveUp: (at ?? 0) > 0,
        ),
      );
      if (done == null) return;
      _put('items', switch (done) {
        (:final item, up: true) => [
          ...items.take(at! - 1),
          item!,
          items[at - 1],
          ...items.skip(at + 1),
        ],
        (:final item, up: _) =>
          at == null ? [...items, item!] : _with(items, at, item),
      });
    }

    Future<void> tax([int? at]) async {
      final done = await showTapishDialog<(Json?,)>(
        context,
        (_) => TaxDialog(tax: at == null ? null : taxes[at]),
      );
      if (done == null) return;
      _put(
        'taxes',
        at == null ? [...taxes, done.$1!] : _with(taxes, at, done.$1),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s4,
      children: [
        if (!invoice)
          SectionsEditor(
            title: kind == PaperKind.contract ? s.clausesTitle : s.partsTitle,
            sections: jsonList(content['sections']),
            onChanged: (all) => _put('sections', all),
          ),
        if (jsonList(content['scope']).isNotEmpty)
          SectionsEditor(
            title: s.scopeTitle,
            sections: jsonList(content['scope']),
            onChanged: (all) => _put('scope', all),
          ),
        DocHeading(invoice ? s.itemsTitle : s.priceTitle),
        if (items.isEmpty)
          Text(
            invoice ? s.itemsEmpty : s.itemsEmptyDoc,
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
        if (items.isNotEmpty)
          Column(
            children: [
              for (final (i, line) in items.indexed)
                MoneyRow(
                  title: line['name'] as String? ?? '',
                  line: [
                    itemMath(line, currency, f),
                    if (line['discount'] != null)
                      s.lessCut(cutText(line['discount'], currency, f)),
                    if (line['optional'] == true) s.optionalWord,
                  ].join(' · '),
                  amount: f.money(Money(amounts.lines[i].net, currency)),
                  onPressed: () => item(i),
                ),
            ],
          ),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: s.addLine,
              icon: TapishIcons.plus,
              kind: ButtonKind.secondary,
              onPressed: item,
            ),
            ...belowItems,
          ],
        ),
        if (items.isNotEmpty) ...[
          CutField(
            key: ValueKey('discount $currency'),
            label: s.discountWord,
            value: content['discount'] as Json?,
            currency: currency,
            onChanged: (cut) => _put('discount', cut),
          ),
          DocHeading(s.taxesTitle),
          for (final (i, t) in taxes.indexed)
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
              onPressed: taxes.length < 4 ? tax : null,
            ),
          ),
          TapishCheck(
            label: s.reverseCharge,
            value: content['reverse'] == true,
            onChanged: (on) => onChanged({
              ...content,
              'reverse': on,
              'reverse_note': settings.reverseNote,
            }),
          ),
          if (kind != PaperKind.invoice)
            CutField(
              key: ValueKey('deposit $currency'),
              label: s.depositAtStart,
              value: content['deposit'] as Json?,
              currency: currency,
              onChanged: (cut) => _put('deposit', cut),
            ),
        ],
        Totals(content: content, currency: currency, invoice: invoice),
        if (kind == PaperKind.proposal)
          ChoiceField<String>(
            label: s.nextTitle,
            value: content['next'] as String? ?? 'contract',
            options: {
              'contract': s.nextContract,
              'invoice': s.nextInvoice,
              'nothing': s.nextNothing,
            },
            onPicked: (next) => _put('next', next),
          ),
        if (invoice) ...[
          ChoiceField<String>(
            label: s.howToPay,
            value: content['no_pay'] == true ? 'none' : pay?['id'] as String?,
            help: settings.pay.isEmpty ? s.payMissing : null,
            options: {
              for (final p in settings.pay) '${p['id']}': '${p['name']}',
              if (pay != null && !settings.pay.any((p) => p['id'] == pay['id']))
                '${pay['id']}': '${pay['name']}',
              'none': s.payNone,
            },
            onPicked: (id) {
              final next = {...content}
                ..remove('pay')
                ..remove('no_pay');
              final found = settings.pay
                  .where((p) => p['id'] == id)
                  .firstOrNull;
              if (id == 'none') {
                next['no_pay'] = true;
              } else {
                next['pay'] = found ?? pay;
              }
              onChanged(next);
            },
          ),
          DocField(
            label: s.referenceLabel,
            initial: content['reference'] as String? ?? '',
            help: s.referenceHelp,
            longest: 80,
            onChanged: (text) => _put('reference', text.trim()),
          ),
        ],
        DocField(
          label: s.notes,
          initial: content['notes'] as String? ?? '',
          lines: 3,
          longest: 2000,
          onChanged: (text) => _put('notes', text.trim()),
        ),
        DocField(
          label: s.termsTitle,
          initial: content['terms'] as String? ?? '',
          lines: 3,
          longest: 5000,
          onChanged: (text) => _put('terms', text.trim()),
        ),
        if (again)
          Text(
            s.againWords(
              '{month}',
              '{year}',
              '{previous_month}',
              '{next_month}',
            ),
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
      ],
    );
  }
}

class DocHeading extends StatelessWidget {
  const DocHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: TapishSpace.s2),
    child: Semantics(
      header: true,
      child: Overline(text, color: context.colors.ink),
    ),
  );
}

/// What it all comes to.
class Totals extends StatelessWidget {
  const Totals({
    required this.content,
    required this.currency,
    required this.invoice,
    super.key,
  });

  final Json content;
  final String currency;
  final bool invoice;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final a = Amounts.of(content);
    String money(int minor) => f.money(Money(minor, currency));
    Widget row(String name, int minor, {bool big = false}) => MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              name,
              style: big
                  ? TapishType.headingSm.copyWith(color: c.ink)
                  : TapishType.body.copyWith(color: c.ink2),
            ),
          ),
          TabularText(
            money(minor),
            style: (big ? TapishType.heading : TapishType.body).copyWith(
              color: c.ink,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s1,
      children: [
        Container(height: TapishStroke.emphasis, color: c.ruleInk),
        if (a.discount > 0) row(s.discountWord, -a.discount),
        for (final tax in a.taxes)
          row(
            '${tax.label} ${rateText(tax.rate, f)}',
            tax.withheld ? -tax.minor : tax.minor,
          ),
        if (a.deducted > 0) row(s.depositsTaken, -a.deducted),
        row(
          invoice ? s.amountDue : s.totalWord,
          invoice ? a.due : a.total,
          big: true,
        ),
        if (!invoice && a.deposit > 0) row(s.depositAtStart, a.deposit),
        if (!a.isAllowed)
          Text(
            s.sendBelowZero,
            style: TapishType.bodySm.copyWith(color: c.crimson),
          ),
      ],
    );
  }
}

/// Titles and texts, one after the other.
class SectionsEditor extends StatelessWidget {
  const SectionsEditor({
    required this.title,
    required this.sections,
    required this.onChanged,
    super.key,
  });

  final String title;
  final List<Json> sections;
  final ValueChanged<List<Json>> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s4,
      children: [
        DocHeading(title),
        for (final (i, part) in sections.indexed)
          Column(
            key: ValueKey(part['id']),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: TapishSpace.s2,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: TapishSpace.s1,
                children: [
                  Expanded(
                    child: DocField(
                      label: s.partTitle(i + 1),
                      initial: part['title'] as String? ?? '',
                      longest: 120,
                      onChanged: (text) => onChanged([
                        for (final p in sections)
                          {...p, if (p['id'] == part['id']) 'title': text},
                      ]),
                    ),
                  ),
                  TapishIconButton(
                    icon: TapishIcons.chevronUp,
                    label: s.movePartUp(i + 1),
                    onPressed: i == 0
                        ? null
                        : () => onChanged([
                            ...sections.take(i - 1),
                            part,
                            sections[i - 1],
                            ...sections.skip(i + 1),
                          ]),
                  ),
                  TapishIconButton(
                    icon: TapishIcons.trash,
                    label: s.removePart(i + 1),
                    onPressed: () => onChanged([
                      for (final p in sections)
                        if (p['id'] != part['id']) p,
                    ]),
                  ),
                ],
              ),
              DocField(
                label: s.partText,
                initial: part['body'] as String? ?? '',
                lines: 5,
                longest: 10000,
                onChanged: (text) => onChanged([
                  for (final p in sections)
                    {...p, if (p['id'] == part['id']) 'body': text},
                ]),
              ),
            ],
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: s.addPart,
            icon: TapishIcons.plus,
            kind: ButtonKind.secondary,
            onPressed: sections.length >= 40
                ? null
                : () => onChanged([
                    ...sections,
                    {'id': newId(), 'title': '', 'body': ''},
                  ]),
          ),
        ),
      ],
    );
  }
}

/// The line, or null when it was taken away; `up` moves it one place up.
typedef ItemResult = ({Json? item, bool up});

/// One line of the items.
class ItemDialog extends ConsumerStatefulWidget {
  const ItemDialog({
    required this.currency,
    required this.canBeOptional,
    super.key,
    this.item,
    this.canMoveUp = false,
  });

  final Json? item;
  final String currency;
  final bool canBeOptional;
  final bool canMoveUp;

  @override
  ConsumerState<ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends ConsumerState<ItemDialog> {
  final _name = TextEditingController();
  final _details = TextEditingController();
  final _quantity = TextEditingController();
  final _unit = TextEditingController();
  final _price = TextEditingController();
  late bool _hours = widget.item?['minutes'] != null;
  late bool _taxable = widget.item?['taxable'] as bool? ?? true;
  late bool _optional = widget.item?['optional'] == true;
  late Json? _discount = widget.item?['discount'] as Json?;
  final Map<String, String> _errors = {};
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final item = widget.item;
    final f = Formats.of(context);
    _quantity.text = '1';
    if (item == null) return;
    _name.text = item['name'] as String? ?? '';
    _details.text = item['details'] as String? ?? '';
    _unit.text = item['unit'] as String? ?? '';
    final price = (item['price'] as num? ?? 0).toInt();
    _price.text =
        '${price < 0 ? '-' : ''}'
        '${f.editable(Money(price.abs(), widget.currency))}';
    _quantity.text = switch (item['minutes']) {
      final num m => '${m ~/ 60}:${'${m % 60}'.padLeft(2, '0')}',
      _ => decimalText((item['qty'] as num? ?? 1000).toInt(), 3, f.number),
    };
  }

  @override
  void dispose() {
    for (final text in [_name, _details, _quantity, _unit, _price]) {
      text.dispose();
    }
    super.dispose();
  }

  void _save({bool up = false}) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final minutes = _hours ? minutesOf(_quantity.text, f) : null;
    final qty = _hours ? null : parseQuantity(_quantity.text, f.number);
    final price = amountOf(_price.text, widget.currency, f, below: true);
    setState(() {
      _errors
        ..clear()
        ..addAll({
          if (_name.text.trim().isEmpty) 'name': s.sendNoItemName,
          if (_hours ? minutes == null : qty == null)
            'quantity': _hours ? s.hoursWrong : s.quantityWrong,
          if (price == null) 'price': s.priceWrong,
        });
    });
    if (_errors.isNotEmpty) return;
    final item = <String, Object?>{
      'id': widget.item?['id'] ?? newId(),
      'name': _name.text.trim(),
      if (_details.text.trim().isNotEmpty) 'details': _details.text.trim(),
      if (_hours) 'minutes': minutes else 'qty': qty,
      if (!_hours && _unit.text.trim().isNotEmpty) 'unit': _unit.text.trim(),
      'price': price,
      'discount': ?_discount,
      if (!_taxable) 'taxable': false,
      if (_optional) ...{'optional': true, 'picked': false},
    };
    Navigator.pop<ItemResult>(context, (item: item, up: up));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final isNew = widget.item == null;
    return TapishDialog(
      title: isNew ? s.addLine : s.changeItem,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        if (!isNew) ...[
          if (widget.canMoveUp)
            TapishButton(
              label: s.moveLineUp,
              kind: ButtonKind.secondary,
              onPressed: () => _save(up: true),
            ),
          TapishButton(
            label: s.takeOff,
            kind: ButtonKind.secondary,
            onPressed: () =>
                Navigator.pop<ItemResult>(context, (item: null, up: false)),
          ),
        ],
        TapishButton(
          label: isNew ? s.addLine : s.saveChanges,
          onPressed: _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.itemName,
            controller: _name,
            error: _errors['name'],
            inputFormatters: [LengthLimitingTextInputFormatter(200)],
          ),
          TapishField(
            label: s.itemDetails,
            controller: _details,
            lines: 2,
            inputFormatters: [LengthLimitingTextInputFormatter(1000)],
          ),
          TapishSegmented<bool>(
            options: {false: s.byQuantity, true: s.byHours},
            value: _hours,
            onChanged: (hours) => setState(() => _hours = hours),
          ),
          TapishField(
            label: _hours ? s.hoursLabel : s.quantityLabel,
            controller: _quantity,
            help: _hours ? s.hoursHelp : null,
            error: _errors['quantity'],
          ),
          if (!_hours)
            TapishField(
              label: s.unitLabel,
              controller: _unit,
              help: s.unitHelp,
              inputFormatters: [LengthLimitingTextInputFormatter(20)],
            ),
          TapishField(
            label: _hours
                ? s.pricePerHour(widget.currency)
                : s.priceIn(widget.currency),
            controller: _price,
            error: _errors['price'],
            keyboard: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
          ),
          CutField(
            label: s.discountWord,
            value: _discount,
            currency: widget.currency,
            onChanged: (cut) => _discount = cut,
          ),
          TapishCheck(
            label: s.itemTaxable,
            value: _taxable,
            onChanged: (on) => setState(() => _taxable = on),
          ),
          if (widget.canBeOptional)
            TapishCheck(
              label: s.itemOptional,
              value: _optional,
              onChanged: (on) => setState(() => _optional = on),
            ),
        ],
      ),
    );
  }
}

/// The minutes of "7:30" or "7.5" hours. Null when it is neither.
int? minutesOf(String typed, Formats f) {
  final match = RegExp(r'^(\d{1,4}):([0-5]\d)$').firstMatch(typed.trim());
  if (match != null) {
    return int.parse(match[1]!) * 60 + int.parse(match[2]!);
  }
  final hours = parseQuantity(typed, f.number);
  return hours == null ? null : (hours * 60 + 500) ~/ 1000;
}

/// A tax: its name, its rate, and whether the client keeps it back.
class TaxDialog extends StatefulWidget {
  const TaxDialog({super.key, this.tax});

  final Json? tax;

  @override
  State<TaxDialog> createState() => _TaxDialogState();
}

class _TaxDialogState extends State<TaxDialog> {
  late final _label = TextEditingController(
    text: widget.tax?['label'] as String?,
  );
  final _rate = TextEditingController();
  late bool _withheld = widget.tax?['withheld'] == true;
  String? _labelError;
  String? _rateError;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    if (widget.tax?['rate'] case final num rate) {
      _rate.text = decimalText(rate.toInt(), 3, Formats.of(context).number);
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _rate.dispose();
    super.dispose();
  }

  void _save() {
    final s = Strings.of(context);
    final rate = parseRate(_rate.text, Formats.of(context).number);
    setState(() {
      _labelError = _label.text.trim().isEmpty ? s.taxNameEmpty : null;
      _rateError = rate == null ? s.percentWrong : null;
    });
    if (_labelError != null || _rateError != null) return;
    Navigator.pop<(Json?,)>(context, (
      {
        'label': _label.text.trim(),
        'rate': rate,
        if (_withheld) 'withheld': true,
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final isNew = widget.tax == null;
    return TapishDialog(
      title: isNew ? s.addTax : s.changeTax,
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
            label: s.taxName,
            controller: _label,
            help: s.taxNameHelp,
            error: _labelError,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
          ),
          TapishField(
            label: s.percentLabel,
            controller: _rate,
            error: _rateError,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          TapishCheck(
            label: s.taxWithheldLabel,
            value: _withheld,
            onChanged: (on) => setState(() => _withheld = on),
          ),
          Text(
            s.taxNote,
            style: TapishType.bodySm.copyWith(color: context.colors.ink2),
          ),
        ],
      ),
    );
  }
}
