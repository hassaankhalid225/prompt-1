import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Where a paper is, as a glyph and a word.
class PaperTag extends StatelessWidget {
  const PaperTag(this.status, {super.key});

  final PaperStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (status) {
      PaperStatus.overdue => c.crimson,
      PaperStatus.draft ||
      PaperStatus.expired ||
      PaperStatus.declined ||
      PaperStatus.cancelled => c.ink2,
      _ => c.ink,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: TapishSpace.s1,
      children: [
        TapishIcon(status.glyph, color: color),
        Flexible(
          child: Overline(
            status.word(Strings.of(context)),
            color: color,
            struck: status == PaperStatus.cancelled,
          ),
        ),
      ],
    );
  }
}

/// A row with a name, a line under it, and an amount at the end.
class MoneyRow extends StatelessWidget {
  const MoneyRow({
    required this.title,
    required this.onPressed,
    super.key,
    this.line = '',
    this.amount,
    this.tag,
    this.waiting = false,
  });

  final String title;
  final String line;
  final String? amount;
  final Widget? tag;
  final bool waiting;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: onPressed,
      minTarget: false,
      insetRing: true,
      builder: (context, state) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(TapishSpace.s4),
        decoration: BoxDecoration(
          color: stateLayer(c, state),
          border: Border(bottom: BorderSide(color: c.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: TapishSpace.s3,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TapishType.headingSm.copyWith(color: c.ink),
                  ),
                ),
                if (amount != null)
                  TabularText(
                    amount!,
                    style: TapishType.headingSm.copyWith(color: c.ink),
                  ),
              ],
            ),
            if (line.isNotEmpty)
              Text(line, style: TapishType.bodySm.copyWith(color: c.ink2)),
            if (tag != null || waiting)
              Wrap(
                spacing: TapishSpace.s3,
                runSpacing: TapishSpace.s1,
                children: [?tag, if (waiting) const WaitingTag()],
              ),
          ],
        ),
      ),
    );
  }
}

class PaperRow extends StatelessWidget {
  const PaperRow(this.paper, {required this.who, super.key});

  final Paper paper;

  /// The client or the lead.
  final String who;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    return MoneyRow(
      title: paper.title.isEmpty ? paperName(s, paper) : paper.title,
      line: [
        ?paper.number,
        if (who.isNotEmpty) who,
        ?paperDay(s, f, paper),
      ].join(' · '),
      amount: f.money(
        paper.paidMinor > 0 && paper.isOut ? paper.balance : paper.amount,
      ),
      tag: PaperTag(paper.status),
      waiting: paper.waiting,
      onPressed: () => context.go(Routes.paper(paper)),
    );
  }
}

/// The document as the client sees it, on white paper in every theme.
class PaperView extends StatelessWidget {
  const PaperView(this.paper, {super.key});

  /// The shape that the server freezes.
  final Json paper;

  static const _ink = Color(0xFF1C1B1A);
  static const _soft = Color(0xFF5B5854);
  static const _rule = Color(0xFFD9D5CE);

  static String _text(Object? value) => value as String? ?? '';

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final kind =
        PaperKind.values.asNameMap()[paper['kind']] ?? PaperKind.proposal;
    final currency = _text(paper['currency']);
    final content = paper['content'] as Json? ?? const {};
    final amounts = Amounts.of(content);
    final items = jsonList(content['items']);
    const body = TextStyle(color: _ink, height: 1.5, fontSize: 14);
    const small = TextStyle(color: _soft, height: 1.45, fontSize: 12.5);
    const strong = TextStyle(
      color: _ink,
      height: 1.4,
      fontSize: 14,
      fontVariations: [FontVariation('wght', 600)],
    );
    String money(int minor) => f.money(Money(minor, currency));
    String day(Object? value) => f.day(DateTime.parse('$value'));

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(text, style: strong.copyWith(fontSize: 16)),
      ),
    );
    List<Widget> titled(String title, Object? text) => [
      if (_text(text).trim().isNotEmpty) ...[
        heading(title),
        Text(_text(text), style: body),
      ],
    ];
    List<Widget> parts(Object? sections) => [
      for (final part in jsonList(sections))
        ...titled(_text(part['title']), part['body']),
    ];
    Widget side(String title, Object? of) {
      final who = of as Json? ?? const {};
      final name = _text(who['name']);
      final company = _text(who['company']);
      final lines = [
        if (company.isNotEmpty && company != name) company,
        for (final key in ['address', 'email', 'phone']) _text(who[key]),
        if (_text(who['tax_id']).isNotEmpty)
          [
            _text(who['tax_label']),
            _text(who['tax_id']),
          ].where((t) => t.isNotEmpty).join(' '),
      ].where((l) => l.isNotEmpty).join('\n');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: small),
          Text(name, style: strong),
          if (lines.isNotEmpty) Text(lines, style: small),
        ],
      );
    }

    Widget sum(String name, String value, {bool big = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: MergeSemantics(
        // The amount goes below its name where both don't fit.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          children: [
            Text(name, style: big ? strong : body),
            TabularText(
              value,
              style: big ? strong.copyWith(fontSize: 17) : body,
            ),
          ],
        ),
      ),
    );

    final number = _text(paper['number']);
    final ends = paper['ends'];
    final invoice = kind == PaperKind.invoice;
    final pay = content['pay'] as Json?;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _rule),
        borderRadius: BorderRadius.circular(TapishRadius.sm),
      ),
      padding: const EdgeInsets.all(TapishSpace.s6),
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [kind.title(s), if (number.isNotEmpty) number].join(' '),
              style: small,
            ),
            if (_text(paper['title']).isNotEmpty)
              Text(
                _text(paper['title']),
                style: TapishType.title.copyWith(color: _ink),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 32,
              runSpacing: 12,
              children: [
                side(s.paperFrom, paper['from']),
                if ((paper['to'] as Json? ?? const {}).values.any(
                  (v) => '$v'.isNotEmpty,
                ))
                  side(invoice ? s.paperBillTo : s.paperFor, paper['to']),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (paper['issued'] != null)
                      Text(s.paperIssued(day(paper['issued'])), style: small),
                    if (ends != null)
                      Text(switch (kind) {
                        PaperKind.proposal => s.validUntil(day(ends)),
                        PaperKind.contract => s.signBy(day(ends)),
                        PaperKind.invoice => s.dueDay(day(ends)),
                      }, style: small),
                    if (_text(content['reference']).isNotEmpty)
                      Text(
                        s.paperReference(_text(content['reference'])),
                        style: small,
                      ),
                  ],
                ),
              ],
            ),
            ...parts(content['sections']),
            if (jsonList(content['scope']).isNotEmpty) ...[
              heading(s.scopeTitle),
              ...parts(content['scope']),
            ],
            if (items.isNotEmpty) ...[
              if (invoice)
                const SizedBox(height: 16)
              else
                heading(s.priceTitle),
              for (final (i, item) in items.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: _rule)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_text(item['name']), style: strong),
                            if (_text(item['details']).isNotEmpty)
                              Text(_text(item['details']), style: small),
                            Text(
                              [
                                itemMath(item, currency, f),
                                if (item['discount'] != null)
                                  s.lessCut(
                                    cutText(item['discount'], currency, f),
                                  ),
                                if (item['optional'] == true) s.optionalWord,
                              ].join(' · '),
                              style: small,
                            ),
                          ],
                        ),
                      ),
                      TabularText(
                        money(amounts.lines[i].net),
                        style: Amounts.counts(item)
                            ? body
                            : body.copyWith(color: _soft),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 1, color: _ink),
              const SizedBox(height: 6),
              if (amounts.discount > 0 || amounts.taxes.isNotEmpty)
                sum(s.subtotalWord, money(amounts.subtotal)),
              if (amounts.discount > 0)
                sum(s.discountWord, money(-amounts.discount)),
              for (final tax in amounts.taxes.where((t) => !t.withheld))
                sum('${tax.label} ${rateText(tax.rate, f)}', money(tax.minor)),
              sum(s.totalWord, money(amounts.total), big: !invoice),
              for (final tax in amounts.taxes.where((t) => t.withheld))
                sum('${tax.label} ${rateText(tax.rate, f)}', money(-tax.minor)),
              for (final off in jsonList(content['deducts']))
                sum(
                  s.depositPaid(_text(off['number'])),
                  money(-(off['minor'] as num? ?? 0).toInt()),
                ),
              if (invoice)
                sum(s.amountDue, money(amounts.due), big: true)
              else if (amounts.deposit > 0)
                sum(s.depositAtStart, money(amounts.deposit)),
              if (content['reverse'] == true)
                Text(_text(content['reverse_note']), style: small),
            ],
            if (pay != null) ...[
              heading(s.howToPay),
              for (final line in jsonList(pay['lines']))
                Text('${line['label']}: ${line['value']}', style: body),
              if (_text(pay['link']).isNotEmpty)
                Text(_text(pay['link']), style: body),
              if (_text(pay['note']).isNotEmpty)
                Text(_text(pay['note']), style: small),
            ],
            ...titled(s.notes, content['notes']),
            ...titled(s.termsTitle, content['terms']),
          ],
        ),
      ),
    );
  }
}

/// "1.5 × EUR 80.00" or "7:30 h × EUR 80.00".
String itemMath(Json item, String currency, Formats f) {
  final price = f.money(Money((item['price'] as num? ?? 0).toInt(), currency));
  if (item['minutes'] case final num minutes) {
    final m = minutes.toInt();
    return '${m ~/ 60}:${'${m % 60}'.padLeft(2, '0')} h × $price';
  }
  final qty = (item['qty'] as num? ?? 1000).toInt();
  final unit = item['unit'] as String? ?? '';
  return [
    quantityText(qty, f),
    if (unit.isNotEmpty) unit,
    '× $price',
  ].join(' ');
}
