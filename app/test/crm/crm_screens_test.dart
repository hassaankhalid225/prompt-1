import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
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
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

/// The demo, with every list of it at hand.
class _Crm {
  _Crm(this.app) {
    for (final provider in <ProviderListenable<Object?>>[
      myLeadsProvider,
      clientsProvider,
      contactsProvider,
      tasksProvider,
      notesProvider,
    ]) {
      app.listen(provider, (_, _) {});
    }
  }

  static Future<_Crm> open(
    WidgetTester tester,
    String path, {
    double width = 1440,
    double height = 1600,
  }) async {
    final app = await openApp(
      tester,
      path,
      demo: readDemo(),
      width: width,
      height: height,
    );
    final crm = _Crm(app);
    await tester.pumpAndSettle();
    // Whatever a test does, the server must take it.
    final refused = <String>{};
    app.listen(waitingChangesProvider, (_, changes) {
      for (final WaitingChange(:entry) in changes.value ?? const []) {
        if (entry.refusal != null) refused.add(entry.fields);
      }
    });
    addTearDown(() => expect(refused, isEmpty));
    return crm;
  }

  final ProviderContainer app;

  CrmChanges get changes => app.read(crmChangesProvider)!;
  MyLead lead(String id) =>
      app.read(myLeadsProvider).value!.firstWhere((l) => l.id == id);
  List<Task> get tasks => app.read(tasksProvider).value!;
  List<Task> tasksOf(String lead) =>
      tasks.where((t) => t.leadId == lead).toList();
  List<Client> get clients => app.read(clientsProvider).value!;
  List<Contact> peopleOf(String client) => app.read(contactsOfProvider(client));
}

void main() {
  testWidgets('a lead moves with the menu, and the move is undone', (
    tester,
  ) async {
    final crm = await _Crm.open(tester, '/leads/lead-2');
    await _tap(tester, _button(_s.moveTo));
    await _tap(tester, find.text('Negotiating').last);
    expect(crm.lead('lead-2').stage, LeadStage.negotiating);
    await _tap(tester, find.text('Undo'));
    expect(crm.lead('lead-2').stage, LeadStage.contacted);
  });

  testWidgets('a card moves with the keyboard', (tester) async {
    final crm = await _Crm.open(tester, '/pipeline');
    final title = crm.lead('lead-2').title;
    bool onCard() {
      final focused = FocusManager.instance.primaryFocus?.context;
      bool holds(String words) => find
          .descendant(
            of: find.byElementPredicate((e) => e == focused),
            matching: find.text(words),
          )
          .evaluate()
          .isNotEmpty;
      return focused != null &&
          holds(title) &&
          !holds(crm.lead('lead-3').title);
    }

    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    for (var i = 0; i < 60 && !onCard(); i++) {
      await press(LogicalKeyboardKey.tab);
    }
    expect(onCard(), isTrue);
    await press(LogicalKeyboardKey.space);
    await press(LogicalKeyboardKey.arrowRight);
    await press(LogicalKeyboardKey.escape);
    expect(crm.lead('lead-2').stage, LeadStage.contacted);
    await press(LogicalKeyboardKey.space);
    await press(LogicalKeyboardKey.arrowRight);
    await press(LogicalKeyboardKey.space);
    expect(crm.lead('lead-2').stage, LeadStage.proposalSent);
  });

  testWidgets('a lost lead keeps its reason and ends its tasks', (
    tester,
  ) async {
    final crm = await _Crm.open(tester, '/leads/lead-2');
    await _tap(tester, _button(_s.moveTo));
    await _tap(tester, find.text('Lost').last);
    expect(tester.widget<TapishButton>(_button(_s.markLost)).onPressed, isNull);
    await _tap(tester, find.bySemanticsLabel(RegExp(_s.whyLost)));
    await _tap(tester, find.text(_s.lostPrice).last);
    await _tap(tester, _button(_s.markLost));
    expect(crm.lead('lead-2').stage, LeadStage.lost);
    expect(crm.lead('lead-2').lostReason, 'price');
    expect(crm.tasksOf('lead-2').single.cancelled, isTrue);
    await _tap(tester, find.text('Undo'));
    expect(crm.lead('lead-2').stage, LeadStage.contacted);
    expect(crm.lead('lead-2').lostReason, isNull);
    expect(crm.tasksOf('lead-2').single.open, isTrue);
    expect(crm.tasksOf('lead-2').single.marked, isTrue);
  });

  testWidgets('a won lead makes its client, and undo takes it away', (
    tester,
  ) async {
    final crm = await _Crm.open(tester, '/leads/lead-2');
    final before = crm.clients.length;
    await _tap(tester, _button(_s.moveTo));
    await _tap(tester, find.text('Won').last);
    await tester.enterText(_field(_s.finalValue), '6,000');
    await _tap(tester, _button(_s.markWon));
    final won = crm.lead('lead-2');
    expect(won.stage, LeadStage.won);
    expect(won.wonValue, const Money(600000, 'EUR'));
    final client = crm.clients.firstWhere((c) => c.id == won.clientId);
    expect(client.name, 'Windveld');
    expect(client.wonFrom, 'lead-2');
    expect(crm.peopleOf(client.id).single.name, 'Sanne de Wit');
    await _tap(tester, find.text('Undo'));
    expect(crm.lead('lead-2').stage, LeadStage.contacted);
    expect(crm.lead('lead-2').clientId, isNull);
    expect(crm.clients, hasLength(before));
  });

  testWidgets('snoozed leads leave the list and come back', (tester) async {
    final crm = await _Crm.open(tester, '/leads/lead-2');
    await crm.changes.snooze(
      'lead-2',
      DateTime.now().add(const Duration(days: 3)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Snoozed 1'), findsOne);
    await _tap(tester, _button(_s.wakeUp));
    expect(crm.lead('lead-2').snoozedUntil, isNull);
  });

  testWidgets('a task is typed, done, and undone', (tester) async {
    final crm = await _Crm.open(tester, '/today/tasks');
    await tester.enterText(find.byType(TextField).first, 'Send the invoice');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final made = crm.tasks.firstWhere((t) => t.title == 'Send the invoice');
    expect(made.open, isTrue);

    await crm.changes.finishTask(made).then((done) async {
      await tester.pumpAndSettle();
      expect(crm.tasks.firstWhere((t) => t.id == made.id).open, isFalse);
      await done.undo();
      await tester.pumpAndSettle();
      expect(crm.tasks.firstWhere((t) => t.id == made.id).open, isTrue);
    });
  });

  testWidgets('a repeating task makes the next one', (tester) async {
    final crm = await _Crm.open(tester, '/today/tasks');
    final monthly = crm.tasks.firstWhere((t) => t.repeat != null);
    final done = await crm.changes.finishTask(monthly);
    await tester.pumpAndSettle();
    final again = crm.tasks.where((t) => t.title == monthly.title && t.open);
    expect(again.single.id, isNot(monthly.id));
    expect(again.single.day!.isAfter(monthly.day!), isTrue);
    await done.undo();
    await tester.pumpAndSettle();
    expect(
      crm.tasks.where((t) => t.title == monthly.title).single.id,
      monthly.id,
    );
  });

  testWidgets('the task form: a title, a lead, a day, a time and a series', (
    tester,
  ) async {
    final crm = await _Crm.open(tester, '/today/tasks');
    Finder choice(String label) =>
        find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}, '));
    await _tap(tester, _button(_s.addTask));
    await _tap(tester, _button(_s.addTask).last);
    expect(find.text(_s.taskTitleEmpty), findsOne);
    await tester.enterText(_field(_s.taskTitle), 'Weekly report');
    await _tap(tester, choice(_s.belongsTo));
    await _tap(tester, find.text(crm.lead('lead-2').title).last);
    await _tap(tester, _button(_s.chooseDate));
    await _tap(tester, find.text('${DateTime.now().day}').last);
    await _tap(tester, choice(_s.timeField));
    await _tap(tester, find.text('01:15').last);
    await _tap(tester, choice(_s.repeatField));
    await _tap(tester, find.text(_s.repeatWeek).last);
    await tester.enterText(_field(_s.taskNotes), 'Numbers of the week');
    await _tap(tester, find.text(_s.makeNextStep));
    await _tap(tester, _button(_s.addTask).last);
    final made = crm.tasks.firstWhere((t) => t.title == 'Weekly report');
    expect(made.leadId, 'lead-2');
    expect(made.minutes, 75);
    expect(made.repeat, Repeat.week);
    expect(made.marked, isTrue);
    expect(made.notes, 'Numbers of the week');
    expect(made.day, dayOf(DateTime.now()));
  });

  testWidgets('the menu of a task: another day, edit, delete and undo', (
    tester,
  ) async {
    final crm = await _Crm.open(tester, '/leads/lead-2');
    Task task() => crm.tasksOf('lead-2').single;
    Future<void> choose(String words) async {
      await _tap(tester, byTooltip(_s.moreFor(task().title)));
      await _tap(tester, find.widgetWithText(MenuRow, words));
    }

    await choose(_s.nextWeek);
    expect(daysBetween(DateTime.now(), task().day!), 7);
    await choose(_s.today);
    expect(daysBetween(DateTime.now(), task().day!), 0);
    await choose(_s.editTask);
    await tester.enterText(_field(_s.taskTitle), 'Write the plan');
    await _tap(tester, _button(_s.saveChanges));
    expect(task().title, 'Write the plan');
    expect(task().marked, isTrue);
    await choose(_s.deleteTask);
    expect(crm.tasksOf('lead-2'), isEmpty);
    await _tap(tester, find.text('Undo'));
    expect(task().marked, isTrue);
  });

  testWidgets('the last task done asks what comes next', (tester) async {
    final crm = await _Crm.open(tester, '/leads/lead-2');
    final first = crm.tasksOf('lead-2').single;
    await _tap(
      tester,
      find.bySemanticsLabel(_s.taskSpoken(first.title, _s.notDone)),
    );
    await _tap(tester, find.text(_s.followUpThree));
    final next = crm.tasksOf('lead-2').singleWhere((t) => t.open);
    expect(next.title, _s.taskFollowUp('Sanne de Wit'));
    expect(daysBetween(DateTime.now(), next.day!), 3);
    expect((next.marked, next.minutes), (true, 600));
  });

  testWidgets('snooze from the lead, and undo', (tester) async {
    final crm = await _Crm.open(tester, '/leads/lead-2');
    await _tap(tester, _button(_s.snooze));
    await _tap(tester, find.widgetWithText(MenuRow, _s.inThreeDays));
    final until = crm.lead('lead-2').snoozedUntil!.toLocal();
    expect((daysBetween(DateTime.now(), until), until.hour), (3, 9));
    await _tap(tester, find.text('Undo'));
    expect(crm.lead('lead-2').snoozedUntil, isNull);
  });

  testWidgets('a lead has one next step at most', (tester) async {
    final crm = await _Crm.open(tester, '/leads/lead-2');
    final id = await crm.changes.addTask({
      'title': 'Call Sanne',
      'lead_id': 'lead-2',
      'next_step': true,
    });
    await tester.pumpAndSettle();
    expect(crm.tasksOf('lead-2').where((t) => t.marked).single.id, id);
    await crm.changes.removeTask(crm.tasks.firstWhere((t) => t.id == id));
    await tester.pumpAndSettle();
    expect(crm.tasksOf('lead-2').single.marked, isTrue);
  });

  testWidgets('a new client with a person, and a warning about a double', (
    tester,
  ) async {
    final crm = await _Crm.open(tester, '/clients/new', height: 3000);
    await _tap(tester, _button(_s.newClient).last);
    expect(find.text(_s.clientNameEmpty), findsOne);
    await tester.enterText(_field(_s.clientNameLabel).first, 'Gatherly');
    await tester.pumpAndSettle();
    expect(find.text(_s.mayBeSame), findsOne);
    await tester.enterText(_field(_s.clientNameLabel).first, 'Rosa Bakery');
    await tester.enterText(_field(_s.email), 'rosa');
    await _tap(tester, _button(_s.newClient).last);
    expect(find.text(_s.emailInvalid), findsOne);
    await tester.enterText(_field(_s.email), 'Rosa@bakery.example');
    await _tap(tester, _button(_s.newClient).last);
    final made = crm.clients.firstWhere((c) => c.name == 'Rosa Bakery');
    expect(pathOf(crm.app), '/clients/${made.id}');
    final person = crm.peopleOf(made.id).single;
    expect((person.email, person.primary), ('rosa@bakery.example', true));
  });

  testWidgets('a client is changed, archived, and not deleted with leads', (
    tester,
  ) async {
    final crm = await _Crm.open(tester, '/clients/client-1/edit', height: 3000);
    await tester.enterText(_field(_s.paymentTerms), '400');
    await _tap(tester, _button(_s.saveChanges));
    expect(find.text(_s.paymentTermsWrong), findsOne);
    await tester.enterText(_field(_s.paymentTerms), '30');
    await _tap(tester, _button(_s.saveChanges));
    Client client() => crm.clients.firstWhere((c) => c.id == 'client-1');
    expect(client().paymentDays, 30);
    expect(pathOf(crm.app), '/clients/client-1');

    await _tap(tester, byTooltip(_s.moreFor(client().name)));
    await _tap(tester, find.text(_s.archive));
    expect(client().archivedAt, isNotNull);
    await _tap(tester, _button(_s.restore));
    expect(client().archivedAt, isNull);

    final linked = crm.app
        .read(myLeadsProvider)
        .value!
        .firstWhere((l) => l.clientId != null)
        .clientId!;
    await _Crm.open(tester, '/clients/$linked');
    final name = crm.clients.firstWhere((c) => c.id == linked).name;
    await _tap(tester, byTooltip(_s.moreFor(name)));
    expect(find.text(_s.clientInUse), findsOne);
  });

  testWidgets('one person of a client is the primary one', (tester) async {
    final crm = await _Crm.open(tester, '/clients/client-1');
    final people = crm.peopleOf('client-1');
    final second = people.last;
    await crm.changes.saveContact('client-1', second.id, {
      'is_primary': true,
    }, people);
    await tester.pumpAndSettle();
    expect(crm.peopleOf('client-1').first.id, second.id);
    expect(crm.peopleOf('client-1').where((p) => p.primary), hasLength(1));
    final undo = await crm.changes.removeContact(
      crm.peopleOf('client-1').first,
      crm.peopleOf('client-1'),
    );
    await tester.pumpAndSettle();
    expect(crm.peopleOf('client-1').single.primary, isTrue);
    await undo();
    await tester.pumpAndSettle();
    expect(
      crm.peopleOf('client-1').where((p) => p.primary).single.id,
      second.id,
    );
  });

  testWidgets('the chance of one stage keeps the others', (tester) async {
    final crm = await _Crm.open(tester, '/settings/pipeline');
    await tester.enterText(find.byType(TextField).first, '35');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(crm.app.read(myWorkspaceProvider).value!.stageChances, {
      'contacted': 35,
      'proposalSent': 40,
      'negotiating': 70,
    });
  });
}
