import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/demo/data/demo_server.dart';
import 'package:tapish/features/papers/data/memory_papers.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../helpers.dart';

final _s = StringsEn();

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is TapishButton && w.label == label);
Finder _icon(String label) =>
    find.byWidgetPredicate((w) => w is TapishIconButton && w.label == label);
Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is TapishField && w.label == label),
  matching: find.byType(TextField),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.last);
  await tester.pumpAndSettle();
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Future<void> _goTo(
  WidgetTester tester,
  ProviderContainer app,
  String path,
) async {
  app.read(routerProvider).go(path);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_field(label).last);
  await tester.enterText(_field(label).last, text);
  await tester.pumpAndSettle();
}

Future<(ProviderContainer, DemoServer)> _open(
  WidgetTester tester,
  String path, {
  double width = 1440,
}) async {
  final demo = readDemo();
  final app = await openApp(
    tester,
    path,
    demo: demo,
    width: width,
    height: 2400,
  );
  app
    ..listen(papersProvider, (_, _) {})
    ..listen(paymentsProvider, (_, _) {})
    ..listen(schedulesProvider, (_, _) {})
    ..listen(projectsProvider, (_, _) {})
    ..listen(timeProvider, (_, _) {});
  await tester.pumpAndSettle();
  return (app, demo);
}

List<Paper> _papers(ProviderContainer app) =>
    app.read(papersProvider).requireValue;
Paper _paper(ProviderContainer app, String id) =>
    _papers(app).firstWhere((p) => p.id == id);

/// Sends the open paper by email, with the look before the first send.
Future<void> _sendIt(WidgetTester tester) async {
  await _tap(tester, _button(_s.sendIt));
  if (_button(_s.sendThis).evaluate().isNotEmpty) {
    if (find.text(_s.whyAsked).evaluate().isNotEmpty) {
      await _tap(tester, find.text(_s.whyAsked));
    }
    await _tap(tester, _button(_s.sendThis));
  }
}

void main() {
  testWidgets('from a lead to a paid invoice', (tester) async {
    final (app, _) = await _open(tester, '/leads/lead-4');
    await _tap(tester, _button(_s.newPaperOf(_s.proposalWord)));
    expect(pathOf(app), '/documents/new/proposal');

    await _type(tester, _s.docTitleLabel, 'Shop speed-up');
    await _type(tester, _s.partText, 'The shop opens in under two seconds.');
    await _tap(tester, _button(_s.addLine));
    await _type(tester, _s.itemName, 'Speed-up');
    await _type(tester, _s.priceIn('GBP'), '3500');
    await _tap(tester, _button(_s.addLine));
    await _tap(tester, _button(_s.saveDraft));
    await _tap(tester, _button(_s.checkAndSend));
    await _sendIt(tester);
    final proposal = _papers(app).firstWhere((p) => p.title == 'Shop speed-up');
    expect(proposal.status, PaperStatus.sent);
    expect(proposal.number, 'P-0004');
    expect(proposal.amount.minor, 350000);

    // The client accepts; a contract waits on Today.
    await _tap(tester, _button(_s.playAccept));
    expect(_paper(app, proposal.id).status, PaperStatus.accepted);
    final contract = _papers(app).firstWhere(
      (p) => p.fromId == proposal.id && p.kind == PaperKind.contract,
    );
    expect(contract.isDraft, isTrue);
    await _goTo(tester, app, '/today');
    await _tap(
      tester,
      find.textContaining(_s.questionPaper(_s.contractWord, '')),
    );
    expect(pathOf(app), '/documents/contract/${contract.id}');
    // The usual parts are put in and read first.
    await _tap(tester, _button(_s.checkAndSend));
    expect(pathOf(app), '/documents/contract/${contract.id}/edit');
    await _tap(tester, _button(_s.checkAndSend));
    await _sendIt(tester);
    await _tap(tester, _button(_s.playSign));
    expect(_paper(app, contract.id).status, PaperStatus.complete);

    // The signed contract made the project, and the invoice is prepared.
    final project = app
        .read(projectsProvider)
        .requireValue
        .firstWhere((p) => p.name == 'Shop speed-up');
    expect(project.status, ProjectStatus.active);
    final invoice = _papers(app).firstWhere(
      (p) => p.kind == PaperKind.invoice && p.title == 'Shop speed-up',
    );
    await _goTo(tester, app, '/money/invoice/${invoice.id}');
    await _tap(tester, _button(_s.checkAndSend));
    await _sendIt(tester);
    expect(_paper(app, invoice.id).number, 'INV-0005');
    await _tap(tester, _button(_s.recordPayment));
    await _tap(tester, _button(_s.saveChanges));
    expect(_paper(app, invoice.id).status, PaperStatus.paid);
    expect(_paper(app, invoice.id).balance.minor, 0);
    await _goTo(tester, app, '/money');
    expect(find.text('Shop speed-up'), findsOne);
    expect(tester.takeException(), isNull);
    // The emails leave after ten seconds.
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the client signs first, then the owner', (tester) async {
    final (app, _) = await _open(tester, '/documents/contract/paper-9');
    await _tap(tester, _button(_s.signIt));
    await _tap(tester, _button(_s.signIt));
    expect(_paper(app, 'paper-9').status, PaperStatus.complete);
    // Its deposit is prepared at once.
    expect(
      _papers(app).where((p) => p.isDraft && p.kind == PaperKind.invoice),
      hasLength(1),
    );
  });

  testWidgets('a part payment, a refund and taking a payment away', (
    tester,
  ) async {
    final (app, _) = await _open(tester, '/money/invoice/paper-4');
    await _tap(tester, _button(_s.recordPayment));
    await _type(tester, _s.amountIn('EUR'), '1000');
    await _tap(tester, _button(_s.saveChanges));
    expect(_paper(app, 'paper-4').status, PaperStatus.partial);
    expect(_paper(app, 'paper-4').balance.minor, 236000);
    await _tap(tester, _button(_s.recordPayment));
    await _tap(
      tester,
      find.byWidgetPredicate((w) => w is ChoiceField<PaymentKind>),
    );
    await _tap(tester, find.text(_s.payKindRefund));
    await _type(tester, _s.amountIn('EUR'), '1000.01');
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text(_s.refundTooMuch), findsOne);
    await _type(tester, _s.amountIn('EUR'), '400');
    await _tap(tester, _button(_s.saveChanges));
    expect(_paper(app, 'paper-4').balance.minor, 276000);
  });

  testWidgets('a draft that is not ready says what is missing', (tester) async {
    final (app, _) = await _open(tester, '/money/new/invoice?client=client-1');
    await _tap(tester, _button(_s.saveDraft));
    final draft = _papers(app).firstWhere((p) => p.isDraft);
    expect(draft.currency, 'GBP');
    await _goTo(tester, app, '/money/invoice/${draft.id}');
    await _tap(tester, _button(_s.checkAndSend));
    expect(find.text(_s.sendNoItems), findsOne);
  });

  testWidgets('worked time goes on an invoice once', (tester) async {
    final (app, _) = await _open(tester, '/money/new/invoice?client=client-1');
    final before = app
        .read(timeProvider)
        .requireValue
        .where((e) => e.projectId == 'project-2' && e.paperId == null)
        .length;
    expect(before, greaterThan(0));
    await _tap(tester, _button(_s.addTime(before)));
    await _tap(tester, _button(_s.addItems));
    await _tap(tester, _button(_s.saveDraft));
    final draft = _papers(app).firstWhere((p) => p.isDraft);
    expect(draft.amount.minor, greaterThan(0));
    expect(
      app
          .read(timeProvider)
          .requireValue
          .where((e) => e.projectId == 'project-2' && e.paperId == null),
      isEmpty,
    );
  });

  testWidgets('the clock runs, is seen everywhere and stops', (tester) async {
    final (app, _) = await _open(tester, '/projects/work/project-1');
    await tester.tap(_button(_s.startClock));
    await tester.pump(const Duration(seconds: 1));
    expect(app.read(runningProvider)?.projectId, 'project-1');
    expect(_icon(_s.stopClock), findsOne);
    await tester.tap(_icon(_s.stopClock));
    await tester.pumpAndSettle();
    expect(app.read(runningProvider), isNull);
  });

  testWidgets('a milestone becomes an invoice', (tester) async {
    final (app, _) = await _open(tester, '/projects/work/project-1');
    await _tap(tester, _button(_s.invoiceThis).first);
    await _tap(tester, _button(_s.saveDraft));
    final draft = _papers(app).firstWhere((p) => p.isDraft);
    expect(draft.projectId, 'project-1');
    final project = app
        .read(projectsProvider)
        .requireValue
        .firstWhere((p) => p.id == 'project-1');
    expect(
      project.milestones.where((m) => m.paperId == draft.id),
      hasLength(1),
    );
  });

  testWidgets('a recurring invoice needs a client, a name and a line', (
    tester,
  ) async {
    final (app, _) = await _open(tester, '/money/recurring/new');
    await _tap(tester, _button(_s.saveChanges));
    expect(find.textContaining(_s.scheduleNoName), findsOne);
    expect(app.read(schedulesProvider).requireValue, hasLength(1));
    await _goTo(tester, app, '/money/recurring/schedule-1');
    await _type(tester, _s.scheduleName, 'App care');
    await _tap(tester, _button(_s.saveChanges));
    expect(app.read(schedulesProvider).requireValue.single.name, 'App care');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('new payment details are on the next invoice', (tester) async {
    final (app, demo) = await _open(tester, '/settings/documents');
    await _tap(tester, _button(_s.addPay));
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text(_s.payNameEmpty), findsOne);
    await _type(tester, _s.payName, 'Card');
    await _type(tester, _s.payLinkLabel, 'http://pay.example');
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text(_s.payLinkWrong), findsOne);
    await _type(tester, _s.payLinkLabel, 'https://pay.example/me');
    await _tap(tester, _button(_s.saveChanges));
    expect(app.read(paperSettingsProvider).value?.pay, hasLength(4));
    expect(demo.rows.tables['paper_settings']!.single['pay'], hasLength(4));
  });

  testWidgets('every screen fits a small phone with large text', (
    tester,
  ) async {
    for (final path in [
      '/money',
      '/money/recurring',
      '/money/recurring/schedule-1',
      '/money/invoice/paper-6',
      '/money/new/invoice?client=client-1',
      '/documents',
      '/documents/contracts',
      '/documents/contract/paper-9',
      '/documents/new/proposal',
      '/projects',
      '/projects/time',
      '/projects/work/project-1',
      '/projects/new',
      '/settings/documents',
      '/settings/documents/clauses',
      '/more',
    ]) {
      await openApp(
        tester,
        path,
        demo: readDemo(),
        width: 320,
        height: 640,
        textScale: 2,
      );
      expect(tester.takeException(), isNull, reason: path);
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('the server in memory keeps what was sent', () async {
    final demo = readDemo();
    final papers = demo.papers;
    final answer = await papers.send('paper-4', const {});
    expect(answer.refused, 'sent');
    papers.play('paper-7', ClientStep.decline);
    expect(
      demo.backend.tables[SyncTable.papers]!['paper-7']!['status'],
      'declined',
    );
    expect(await papers.change('paper-3', PaperAction.cancel), isNotNull);
  });

  testWidgets('a paid invoice starts an automation', (tester) async {
    final (app, demo) = await _open(tester, '/money/invoice/paper-4');
    demo.backend.serverWrites(
      SyncTable.automations,
      'mine',
      DemoServer.workspace,
      {
        'name': 'Thank you',
        'is_on': true,
        'trigger': {'kind': 'invoicePaid'},
        'conditions': <Object?>[],
        'steps': [
          {'kind': 'task', 'title': 'Ask for a few words', 'days': 1},
        ],
      },
    );
    await _tap(tester, _button(_s.recordPayment));
    await _tap(tester, _button(_s.saveChanges));
    expect(_paper(app, 'paper-4').status, PaperStatus.paid);
    expect(
      demo.backend.tables[SyncTable.tasks]!.values.where(
        (t) => t['title'] == 'Ask for a few words',
      ),
      hasLength(1),
    );
  });
}
