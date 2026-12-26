// Its answers are lists of lines, and a line can be longer than the page.
// ignore_for_file: no_adjacent_strings_in_list

import 'package:tapish/core/design/components/status.dart' show LeadStage;
import 'package:tapish/core/design/theme.dart' show HeatBand;
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/analytics/presentation/report_words.dart';
import 'package:tapish/features/assistant/data/desk.dart';
import 'package:tapish/features/assistant/data/look_up.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/automation/presentation/automation_words.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/papers/domain/paper.dart' hide Json;
import 'package:tapish/features/papers/presentation/paper_words.dart';

typedef SampleAnswer = ({String text, List<About> used, List<Json> cards});

/// Answers without any AI: the questions the app suggests, from the records on
/// the device. It works in the demo, and on a server that has no key. The
/// screen says so on every answer.
class SampleAssistant {
  SampleAssistant(this.d) : _look = LookUp(d);

  final Desk d;
  final LookUp _look;

  final List<About> _used = [];
  final List<Json> _cards = [];

  SampleAnswer answer(String words, About? about) {
    _used.clear();
    _cards.clear();
    final asked = words.toLowerCase();
    bool says(String pattern) => RegExp(pattern).hasMatch(asked);
    final text = switch (about) {
      final about? when says('summar') => _summary(about),
      final about? when says(r'\bwhy\b') => _why(about),
      _ when says('^(remind me to|create a task|make a task|add a task)') =>
        _task(words, about),
      _ when says('remind') && says('invoice|unpaid|payment|overdue') =>
        _reminder(),
      _ when says('source|marketplace') && says('win|best|most|work') =>
        _sources(),
      _ when says(r'\bhot\b|new leads') => _hot(),
      _ when says(r'\bow(e|ed|es)\b|unpaid|overdue invoice') => _owed(),
      _ when says('follow|today|overdue|to do') => _followUps(),
      _ when says('tapish|autopilot|automat|done for me|this week') => _done(),
      _ => _other,
    };
    return (text: text, used: [..._used], cards: [..._cards]);
  }

  static const _other =
      'I am the sample assistant. I answer from fixed rules, without an AI, so '
      'I understand only a few questions. Try one of these:\n'
      '- What should I follow up today?\n'
      '- Which sources win most?\n'
      '- Draft a reminder for the oldest unpaid invoice\n'
      '- Which new leads are hot?\n'
      '- How much am I owed, and by whom?\n'
      '- What did Tapish do for me this week?\n'
      '- Remind me to send the contract tomorrow';

  String _chip(String kind, String id, String title) {
    final about = About(kind, id, title);
    if (!_used.contains(about)) _used.add(about);
    return about.inText;
  }

  String _lead(Deal deal) => _chip('lead', deal.lead.id, deal.lead.title);
  String _paper(Paper p) => _chip('paper', p.id, paperName(d.s, p));
  String _day(DateTime day) => d.f.day(day);
  String _count(int n, String one, [String? many]) =>
      '${d.f.integer(n)} ${n == 1 ? one : many ?? '${one}s'}';
  String _late(DateTime day) => switch (daysBetween(day, d.today)) {
    0 => 'due today',
    1 => 'due yesterday',
    final days => '$days days late',
  };
  String _sum(Iterable<Money> all) => totals(all).map(d.f.money).join(' and ');

  // The questions the app suggests -------------------------------------------

  String _followUps() {
    final tasks = [
      for (final t in d.tasks)
        if (t.open && !t.cancelled && t.day != null)
          if (!t.day!.isAfter(d.today)) t,
    ]..sort(Task.byDue);
    final quiet = [
      for (final deal in d.deals)
        if (needsAttention(deal, Attention.quiet, d.now, d.quietDays)) deal,
    ]..sort((a, b) => a.activeAt.compareTo(b.activeAt));
    if (tasks.isEmpty && quiet.isEmpty) {
      return 'Nothing is due today, ${_day(d.today)}, and no open lead has '
          'gone quiet.';
    }
    return [
      if (tasks.isNotEmpty) ...[
        '${_count(tasks.length, 'thing is', 'things are')} due today, '
            '${_day(d.today)}, or earlier:',
        for (final t in tasks.take(8))
          [
            '- ${_chip('task', t.id, t.title)}',
            if (d.deal(t.leadId) case final deal?) ' for ${_lead(deal)}',
            ', ${_late(t.day!)}',
          ].join(),
        if (tasks.length > 8) 'And ${tasks.length - 8} more.',
      ] else
        'No task is due today, ${_day(d.today)}.',
      if (quiet.isNotEmpty) ...[
        '${_count(quiet.length, 'open lead has', 'open leads have')} been '
            'quiet for ${d.quietDays} days or more:',
        for (final deal in quiet.take(5))
          '- ${_lead(deal)}, last activity on ${_day(deal.activeAt)}',
      ],
    ].join('\n');
  }

  String _sources() {
    final p = periodOf(RangeKind.last90, d.today);
    final best = d.books.best(p, LeadGroup.source);
    final rate = d.books.winRate(p);
    final report = _chip(
      'report',
      const ReportView(report: Report.leads, kind: RangeKind.last90).path,
      'Leads, last 90 days',
    );
    String name(String key) => groupKeyWord(d.s, LeadGroup.source, key);
    final decided = _count(rate.of, 'decided lead');
    return [
      if (best.best case final key?)
        '**${name(key)}** wins most: ${_look.said(best.rate!)} in the last '
            '90 days.'
      else if (best.closest case final key?)
        'There are not enough decided leads yet to name a best source. A '
            'source needs at least 10. The closest is **${name(key)}**, with '
            '${best.most}.'
      else
        'No lead was won or lost in the last 90 days, so there is nothing to '
            'compare yet.',
      if (rate.of > 0)
        'Over all sources you won ${rate.part.length} of $decided.',
      'The numbers are in $report.',
    ].join('\n');
  }

  String _reminder() {
    final open = [
      for (final p in d.books.papers)
        if (p.kind == PaperKind.invoice &&
            p.isOut &&
            p.balance.minor > 0 &&
            p.endsOn != null)
          p,
    ]..sort((a, b) => a.endsOn!.compareTo(b.endsOn!));
    if (open.isEmpty) return 'No sent invoice is unpaid.';
    final p = open.first;
    final client = d.client(p.clientId);
    final amount = d.f.money(p.balance);
    final late = p.endsOn!.isBefore(d.today);
    final name = p.number ?? '';
    final said =
        'Your oldest unpaid invoice is ${_paper(p)}'
        '${client == null ? '' : ' to ${_chip('client', client.id, client.name)}'}'
        ': $amount, ${late ? _late(p.endsOn!) : 'due ${_day(p.endsOn!)}'}.';
    final people = [
      for (final c in d.contacts)
        if (c.clientId == client?.id && c.email != null) c,
    ]..sort((a, b) => (b.getsInvoices ? 1 : 0) - (a.getsInvoices ? 1 : 0));
    if (client == null || people.isEmpty) {
      return '$said\nNo contact with an email address is saved for it, so I '
          'cannot prepare a reminder.';
    }
    final first = people.first.name.split(' ').first;
    _cards.add({
      'kind': CardKind.email.name,
      'about': About('client', client.id, client.name).json,
      'fields': {
        'subject': 'Invoice $name: a friendly reminder',
        'body':
            'Hi $first,\n\n'
            'This is a short reminder about invoice $name for $amount. It '
            '${late ? 'was' : 'is'} due on ${_day(p.endsOn!)}.\n\n'
            'If the payment is on its way, please ignore this email. If '
            'something is unclear, just reply and I will help.\n\n'
            'Thank you!',
      },
    });
    return '$said\nI prepared a reminder. Nothing is sent before you send it.';
  }

  String _hot() {
    final fresh = [
      for (final deal in d.deals)
        if (deal.lead.isNew && !deal.isSnoozed(d.now)) deal,
    ]..sort((a, b) => b.score.compareTo(a.score));
    final hot = fresh.where((x) => HeatBand.of(x.score) == HeatBand.hot);
    if (fresh.isEmpty) return 'There are no new leads.';
    String line(Deal deal) {
      final value = deal.lead.value;
      return '- ${_lead(deal)}, score ${deal.score}, '
          '${value == null ? 'no budget given' : d.f.money(value)}';
    }

    return hot.isEmpty
        ? 'None of your ${_count(fresh.length, 'new lead')} is hot. The '
              'highest score is:\n${line(fresh.first)}'
        : [
            '${_count(hot.length, 'new lead is', 'new leads are')} hot, of '
                '${fresh.length}:',
            ...hot.take(8).map(line),
          ].join('\n');
  }

  String _owed() {
    final open = [
      for (final p in d.books.papers)
        if (p.kind == PaperKind.invoice && p.isOut && p.balance.minor > 0) p,
    ];
    if (open.isEmpty) return 'Nobody owes you anything on a sent invoice.';
    final late = [
      for (final p in open)
        if (p.isLate(d.today) || p.status == PaperStatus.overdue) p,
    ];
    final clients = <String?, List<Paper>>{};
    for (final p in open) {
      clients.putIfAbsent(p.clientId, () => []).add(p);
    }
    return [
      'You are owed **${_sum(open.map((p) => p.balance))}** on '
          '${_count(open.length, 'invoice')}.',
      if (late.isNotEmpty)
        '${_sum(late.map((p) => p.balance))} of it is overdue.'
      else
        'None of it is overdue.',
      for (final MapEntry(key: id, value: all) in clients.entries)
        '- ${switch (d.client(id)) {
              final c? => _chip('client', c.id, c.name),
              _ => all.first.toName,
            }}: ${_sum(all.map((p) => p.balance))} '
            '(${all.map(_paper).join(', ')})',
    ].join('\n');
  }

  String _done() {
    final p = periodOf(RangeKind.last7, d.today);
    final all = d.books.automatic(p);
    if (all.n == 0) {
      return 'Tapish did nothing by itself in the last 7 days.';
    }
    final done = [
      for (final x in d.books.done)
        if (!d.books.dayOf(x.at).isBefore(p.from)) x,
    ]..sort((a, b) => b.at.compareTo(a.at));
    return [
      'In the last 7 days Tapish did ${_count(all.n, 'thing')} by itself:',
      for (final x in done.take(6))
        '- ${_chip('activity', x.id, doneWords(d.s, x))}, ${_day(x.at)}, '
            'by "${x.by}"${x.undone ? ', undone' : ''}',
      if (done.length > 6) 'And ${done.length - 6} more.',
    ].join('\n');
  }

  // About one record ---------------------------------------------------------

  String _summary(About about) {
    final line = (_look.record(about)['records']! as List)
        .cast<Json>()
        .firstOrNull;
    if (line == null) return 'I cannot find this record any more.';
    final chip = _chip(about.kind, about.id, '${line['title']}');
    const names = {
      'client': 'Client',
      'stage': 'Stage',
      'status': 'Status',
      'score': 'Score',
      'reasons': 'Why this score',
      'value': 'Value',
      'deadline': 'Deadline',
      'total': 'Total',
      'outstanding': 'Still to pay',
      'due': 'Due',
      'budget': 'Budget',
      'hours_tracked': 'Time tracked',
      'percent_done': 'Percent done',
      'next_milestone': 'Next milestone',
      'invoiced': 'Invoiced',
      'paid': 'Paid',
      'owes': 'Still owes',
      'next_step': 'Next step',
      'last_activity': 'Last activity',
      'messages': 'Messages',
      'open_tasks': 'Open tasks',
    };
    String said(Object value) => switch (value) {
      final List<Object?> list => list.take(3).join('; '),
      final int number => d.f.integer(number),
      final String text => switch (DateTime.tryParse(text)) {
        final day? when text.length == 10 => _day(day),
        _ => text,
      },
      _ => '$value',
    };
    return [
      'Here is what is known about $chip:',
      for (final MapEntry(:key, value: name) in names.entries)
        if (line[key] case final value?) '- **$name:** ${said(value)}',
    ].join('\n');
  }

  String _why(About about) {
    switch (about.kind) {
      case 'activity':
        final x = d.books.done.where((x) => x.id == about.id).firstOrNull;
        if (x == null) return "I can't find a record of Tapish doing that.";
        final deal = d.deal(x.leadId);
        return [
          '${_chip('activity', x.id, doneWords(d.s, x))} on ${_day(x.at)} at '
              '${d.f.time(x.at)}.',
          '**What did it:** ${x.by}.',
          if (_look.whyDone(x) case final why?) '**Why:** $why',
          if (deal != null) '**The lead:** ${_lead(deal)}.',
          if (x.undone)
            'It was undone since.'
          else if (x.canUndo)
            'You can undo it in Automations, under Activity.',
        ].join('\n');
      case 'lead':
        final deal = d.deal(about.id);
        if (deal == null) break;
        final done = [
          for (final x in d.books.done)
            if (x.leadId == about.id) x,
        ]..sort((a, b) => b.at.compareTo(a.at));
        return [
          if (done.isEmpty)
            "I can't find a record of Tapish doing something with "
                '${_lead(deal)}.'
          else ...[
            'This is what Tapish did with ${_lead(deal)}:',
            for (final x in done.take(5))
              '- ${_chip('activity', x.id, doneWords(d.s, x))}, ${_day(x.at)}, '
                  'by "${x.by}"',
          ],
          if (deal.lead.stage == LeadStage.dismissed)
            'It is dismissed, with a score of ${deal.score}.',
        ].join('\n');
    }
    return "I can't find a record of Tapish doing something with this.";
  }

  // One change ---------------------------------------------------------------

  String _task(String words, About? about) {
    var title = words
        .trim()
        .replaceFirst(
          RegExp(
            '^(remind me to|(create|make|add) a task( to|:)?)',
            caseSensitive: false,
          ),
          '',
        )
        .replaceFirst(RegExp(r'[.!]$'), '')
        .trim();
    DateTime? due;
    for (final (pattern, days) in const [('today', 0), ('tomorrow', 1)]) {
      final at = RegExp('\\s+$pattern\$', caseSensitive: false);
      if (at.hasMatch(title)) {
        title = title.replaceFirst(at, '');
        due = plusDays(d.today, days);
      }
    }
    if (title.isEmpty) return 'What should the task say?';
    final belongs = const {'lead', 'client', 'project'}.contains(about?.kind)
        ? about
        : null;
    _cards.add({
      'kind': CardKind.task.name,
      'about': ?belongs?.json,
      'fields': {
        'title': title[0].toUpperCase() + title.substring(1),
        'due_on': due == null ? null : dayText(due),
      },
    });
    return 'I prepared this task. It is made when you confirm it.';
  }
}
