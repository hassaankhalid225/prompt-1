import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../helpers.dart';

final _s = StringsEn();

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is TapishButton && w.label == label);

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

Future<ProviderContainer> _open(
  WidgetTester tester,
  String path, {
  double width = 1440,
}) async {
  final app = await openApp(
    tester,
    path,
    demo: readDemo(),
    width: width,
    height: 1600,
  );
  for (final provider in <ProviderListenable<Object?>>[
    messagesProvider,
    enrolmentsProvider,
    sequencesProvider,
    suppressionsProvider,
    mailSetupProvider,
  ]) {
    app.listen(provider, (_, _) {});
  }
  await tester.pumpAndSettle();
  return app;
}

List<Message> _of(ProviderContainer app, String lead) => sortMessages(
  app.read(messagesProvider).value!.where((m) => m.leadId == lead),
);

void main() {
  testWidgets('an answer is written, sent and can be stopped', (tester) async {
    final app = await _open(tester, '/leads/lead-4');
    await _tap(tester, _button(_s.answerIt));
    expect(find.text('Re: Speed test of your shop'), findsWidgets);
    await _tap(tester, _button(_s.sendIt));
    expect(find.text(_s.errNoMessage), findsOne);
    await tester.enterText(_field(_s.mailBody), 'Here it is.');
    await tester.pump();
    await _tap(tester, _button(_s.sendIt));
    expect(find.text(_s.mailGoing('Amelia Clarke')), findsOne);
    expect(_of(app, 'lead-4').first.status, MailStatus.queued);
    await _tap(tester, find.text(_s.undo));
    expect(_of(app, 'lead-4').first.status, MailStatus.draft);

    await _tap(tester, _button(_s.openDraft));
    await _tap(tester, _button(_s.sendIt));
    await tester.pump(const Duration(seconds: 40));
    await tester.pumpAndSettle();
    final sent = _of(app, 'lead-4').first;
    expect(sent.status, MailStatus.sent);
    expect(sent.body, 'Here it is.');
    expect(find.text(_s.mailDemo), findsOne);
  });

  testWidgets('the first email to somebody is read once more', (tester) async {
    final app = await _open(tester, '/clients/client-3', width: 390);
    await _tap(tester, _button(_s.writeEmail));
    await tester.enterText(_field(_s.mailSubject), 'A question');
    await tester.enterText(_field(_s.mailBody), 'How is the portal?');
    await tester.pump();
    await _tap(tester, _button(_s.sendIt));
    expect(find.text(_s.firstReviewTitle), findsOne);
    expect(tester.widget<TapishButton>(_button(_s.sendThis)).onPressed, isNull);
    await _tap(tester, find.text(_s.whyWorked));
    await _tap(tester, _button(_s.sendThis));
    expect(find.text(_s.firstReviewTitle), findsNothing);
    expect(
      app
          .read(messagesProvider)
          .value!
          .where((m) => m.clientId == 'client-3')
          .single
          .status,
      MailStatus.queued,
    );
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
  });

  testWidgets('a draft is kept and a message is noted', (tester) async {
    final app = await _open(tester, '/leads/lead-3');
    // The lead is from a marketplace: no email, but a note of what was said.
    expect(_button(_s.writeEmail), findsNothing);
    await _tap(tester, _button(_s.logMessage));
    await tester.enterText(_field(_s.logWhat), 'They want to start in May.');
    await _tap(tester, _button(_s.logSave));
    final noted = _of(app, 'lead-3').first;
    expect(noted.isTheirs, isTrue);
    expect(noted.channel, Channel.marketplace);
    await _tap(tester, byTooltip(_s.deleteMessage).first);
    await _tap(tester, find.text(_s.undo));
    expect(_of(app, 'lead-3'), hasLength(2));

    app.read(routerProvider).go('/leads/lead-2');
    await tester.pumpAndSettle();
    await _tap(tester, _button(_s.writeEmail));
    await tester.enterText(_field(_s.mailSubject), 'The plan');
    await tester.pump();
    await _tap(tester, _button(_s.saveDraft));
    expect(_of(app, 'lead-2').first.status, MailStatus.draft);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('Today shows what waits for a yes', (tester) async {
    final app = await _open(tester, Routes.today);
    expect(find.text(_s.approvals), findsOne);
    await _tap(
      tester,
      find.text(_s.approvalLine('Priya Raman', 'Following up on the proposal')),
    );
    await tester.enterText(_field(_s.mailBody), 'Hi Priya, any news?');
    await _tap(tester, _button(_s.approveYes));
    expect(
      find.text(_s.approvalLine('Priya Raman', 'Following up on the proposal')),
      findsNothing,
    );
    final going = _of(app, 'lead-5').first;
    expect(going.body, 'Hi Priya, any news?');
    expect(going.status, MailStatus.queued);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
  });

  testWidgets('follow-ups are shown, changed, started and stopped', (
    tester,
  ) async {
    final app = await _open(tester, '/leads/lead-4');
    await _tap(tester, _button(_s.startFollowUps));
    await _tap(tester, find.text('After a call'));
    await _tap(tester, find.text('After a proposal'));
    expect(find.text(_s.startPlan), findsOne);
    await _tap(tester, _button(_s.stepChange).first);
    await tester.enterText(_field(_s.mailSubject), 'Only for Amelia');
    await tester.pump();
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text('Only for Amelia'), findsOne);
    await _tap(tester, _button(_s.startYes));
    expect(find.text(_s.seqRunning('After a proposal')), findsOne);
    await _tap(tester, _button(_s.seqPause));
    expect(find.text(_s.seqPaused('After a proposal')), findsWidgets);
    await _tap(tester, _button(_s.seqResume));
    await _tap(tester, _button(_s.seqRemove));
    expect(_button(_s.startFollowUps), findsOne);
    expect(
      app
          .read(enrolmentsProvider)
          .value!
          .singleWhere((e) => e.leadId == 'lead-4')
          .state,
      EnrolmentState.stopped,
    );
  });

  testWidgets('a sequence is made, switched on and deleted', (tester) async {
    final app = await _open(tester, Routes.sequences);
    await _tap(tester, _button(_s.newSequence));
    await tester.enterText(_field(_s.nameWord), 'My own');
    await _tap(tester, _button(_s.seqAddWait));
    await _tap(tester, _button(_s.seqAddEmail));
    await _tap(tester, find.text(_s.seqOn));
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text(_s.seqNotFinished), findsOne);
    await tester.enterText(_field(_s.mailSubject), 'Hello');
    await tester.enterText(_field(_s.mailBody), 'Hi, are you there?');
    await tester.pump();
    await _tap(tester, find.text(_s.seqAuto));
    await _tap(tester, _button(_s.saveChanges));
    final made = app
        .read(sequencesProvider)
        .value!
        .singleWhere((q) => q.name == 'My own');
    expect(made.isOn, isTrue);
    expect(made.steps.map((s) => s.kind), [StepKind.wait, StepKind.email]);
    expect(made.steps.last.auto, isTrue);

    await _tap(tester, find.text('My own'));
    await _tap(tester, _button(_s.deleteSequence));
    await _tap(tester, _button(_s.deleteSequence));
    expect(find.text('My own'), findsNothing);
  });

  testWidgets('the settings of email are stored', (tester) async {
    final app = await _open(tester, Routes.mail);
    MailSetup setup() => app.read(mailSetupProvider).value!;
    expect(find.text(_s.mailInDemo), findsOne);
    await tester.enterText(_field(_s.signature), 'Lena, Northlight');
    // Leaving the field stores it, at the moment the switch is stored too.
    FocusManager.instance.primaryFocus!.unfocus();
    await _tap(tester, find.text(_s.copyReplies));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(setup().signature, 'Lena, Northlight');
    expect(setup().copyReplies, isFalse);
    await _tap(tester, find.text(_s.autopilotPause));
    expect(setup().paused, isTrue);
    await _tap(tester, find.text(_s.saturday));
    expect(setup().days, {1, 2, 3, 4, 5, 6});

    await _tap(tester, _button(_s.blockAdd));
    await tester.enterText(_field(_s.email), 'no');
    await _tap(tester, _button(_s.blockAdd));
    expect(find.text(_s.errNoAddress), findsOne);
    await tester.enterText(_field(_s.email), 'Boss@Else.example');
    await _tap(tester, _button(_s.blockAdd));
    expect(find.text('boss@else.example'), findsOne);
    await _tap(tester, byTooltip(_s.removeItem('boss@else.example')));
    expect(find.text('boss@else.example'), findsNothing);
    // What a person asked for stays.
    expect(
      byTooltip(_s.removeItem('reception@limdental.example')),
      findsNothing,
    );
  });
}
