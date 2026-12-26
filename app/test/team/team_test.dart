import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/team/data/memory_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

import '../app/onboarding_test.dart' show press, tap, type;
import '../helpers.dart';

void main() {
  late SampleAuth auth;
  late MemoryRows rows;
  late MemoryBackend records;
  late MemoryTeam team;

  Future<String> be(String email) async {
    await auth.sendCode(email);
    await auth.signInWithCode(email, SampleAuth.code);
    // The server knows the address of everybody who was here.
    await team.workspaces();
    return auth.account!.id;
  }

  /// Ana owns Northlight on the Team plan.
  setUp(() async {
    auth = SampleAuth();
    rows = MemoryRows(() => auth.account?.id);
    records = MemoryBackend();
    team = MemoryTeam(records, rows, () => auth.account?.email);
    final ana = await be('ana@example.com');
    await rows.createWorkspace(id: 'w', name: 'Northlight', timeZone: 'UTC');
    rows.tables['onboarding']!.single['finished_at'] = '2027-01-01T00:00:00Z';
    rows.tables['entitlements']!.single['paid_plan'] = 'team';
    rows.tables['accounts']!.singleWhere((a) => a['id'] == ana)['name'] =
        'Ana Reyes';
  });

  Future<String> invite(String email, [MemberRole role = .member]) async {
    await team.invite('w', [email], role, '');
    return rows.tables['invitations']!.last['id']! as String;
  }

  /// Ben joins, and Ana is signed in again.
  Future<String> withBen([MemberRole role = .member]) async {
    final invitation = await invite('ben@example.com', role);
    final ben = await be('ben@example.com');
    await team.answer(invitation, join: true);
    rows.tables['accounts']!.singleWhere((a) => a['id'] == ben)['name'] =
        'Ben Okafor';
    await be('ana@example.com');
    return ben;
  }

  Future<ProviderContainer> open(
    WidgetTester tester,
    String path, {
    double width = 390,
    double textScale = 1,
  }) => openApp(
    tester,
    path,
    auth: auth,
    rows: rows,
    records: records,
    team: team,
    width: width,
    textScale: textScale,
  );
  Map<String, Object?> member(String person) =>
      rows.tables['memberships']!.singleWhere(
        (m) => m['account_id'] == person && m['workspace_id'] == 'w',
      );
  void lead(String id, String title, {String? person}) =>
      records.serverWrites(SyncTable.leads, id, 'w', {
        'title': title,
        'source': 'manual',
        'stage': 'fresh',
        'stage_at': '2027-01-01T00:00:00Z',
        'assigned_to': person,
      });
  Future<void> pick(WidgetTester tester, String label, String option) async {
    await tap(
      tester,
      find
          .descendant(
            of: find.byWidgetPredicate(
              (w) => w is ChoiceField && w.label == label,
            ),
            matching: find.byWidgetPredicate((w) => w is GestureDetector),
          )
          .first,
    );
    await tap(tester, find.text(option).last);
  }

  Finder switcher(String name) => find.byWidgetPredicate(
    (w) => w is Pressable && w.label == 'Switch workspace. $name',
  );

  test('addresses are found between commas, spaces and lines', () {
    expect(addressesIn(' A@x.com, b@x.com\nb@x.com;c@x.com '), [
      'a@x.com', 'b@x.com', 'c@x.com', //
    ]);
    expect(addressesIn('  '), isEmpty);
  });

  testWidgets('invites people and says what each address did', (tester) async {
    await open(tester, '/settings/team');
    expect(find.text('1 of 5 seats used.'), findsOne);
    await press(tester, 'Invite people');
    await type(tester, 'Email addresses', 'ben@example.com, oops');
    expect(
      find.text('Ana Reyes invited you to Northlight on Tapish'),
      findsOne,
    );
    await press(tester, 'Send 2 invitations');
    expect(find.text('oops does not look like an email address.'), findsOne);
    expect(find.text('Invitation sent.'), findsOne);
    await press(tester, 'Cancel');
    expect(find.text('2 of 5 seats used.'), findsOne);
    expect(find.text('ben@example.com'), findsOne);

    await press(tester, 'Send again');
    expect(
      find.text('An invitation can be sent again once an hour.'),
      findsOne,
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
    await press(tester, 'Cancel invitation');
    expect(find.text('ben@example.com'), findsNothing);
  });

  testWidgets('an Admin needs a code', (tester) async {
    await open(tester, '/settings/team');
    await press(tester, 'Invite people');
    await type(tester, 'Email addresses', 'ben@example.com');
    await tap(tester, find.text('Admin').last);
    await press(tester, 'Send 1 invitation');
    expect(find.textContaining('make someone an Admin'), findsOne);
    expect(rows.tables['invitations'] ?? const <Object>[], isEmpty);
  });

  testWidgets('too many addresses are not sent', (tester) async {
    await open(tester, '/settings/team');
    await press(tester, 'Invite people');
    await type(
      tester,
      'Email addresses',
      [for (var i = 0; i < 5; i++) 'p$i@example.com'].join(' '),
    );
    await press(tester, 'Send 5 invitations');
    expect(
      find.text('You have 4 seats left. Remove some addresses.'),
      findsOne,
    );
    expect(rows.tables['invitations'] ?? const <Object>[], isEmpty);
  });

  testWidgets('a new person joins from the link and is greeted', (
    tester,
  ) async {
    final key = await invite('ben@example.com');
    await auth.signOut();
    final app = await open(tester, '/invitation?key=$key');
    expect(
      find.text(
        'Ana Reyes invited you to join Northlight on Tapish as Member.',
      ),
      findsOne,
    );
    await press(tester, 'I already have an account');
    expect(pathOf(app), '/sign-in');
    final ben = await be('ben@example.com');
    app.read(routerProvider).go('/invitation?key=$key');
    await tester.pumpAndSettle();
    await press(tester, 'Join Northlight');
    expect(pathOf(app), '/today');
    expect(find.text('Welcome to Northlight'), findsOne);
    expect(find.text('Ana Reyes added you as Member.'), findsOne);
    await press(tester, 'Got it');
    expect(find.text('Welcome to Northlight'), findsNothing);
    // No empty workspace of their own was made on the way.
    expect(
      rows.tables['memberships']!.where((m) => m['account_id'] == ben),
      hasLength(1),
    );
    // What only managers can use is not offered.
    app.read(routerProvider).go('/settings');
    await tester.pumpAndSettle();
    expect(find.text('Scoring rules'), findsNothing);
    app.read(routerProvider).go('/settings/workspace');
    await tester.pumpAndSettle();
    expect(find.text('Only the owner and Admins can open this.'), findsOne);
  });

  testWidgets('the wrong person cannot join, and a used link says so', (
    tester,
  ) async {
    final key = await invite('ben@example.com');
    await be('zoe@example.com');
    final app = await open(tester, '/invitation?key=$key');
    expect(
      find.textContaining('You are signed in as zoe@example.com.'),
      findsOne,
    );
    expect(find.text('Join Northlight'), findsNothing);
    await be('ben@example.com');
    await tester.pumpAndSettle();
    await press(tester, 'Decline');
    expect(find.text('Invitation declined.'), findsOne);
    app.read(routerProvider).go('/invitation?key=wrong');
    await tester.pumpAndSettle();
    expect(find.textContaining('not valid'), findsOne);
  });

  testWidgets('the emails can be stopped without an account', (tester) async {
    final key = await invite('ben@example.com');
    await auth.signOut();
    await open(tester, '/invitation/stop?key=$key');
    // Opening the page alone changes nothing.
    expect(rows.tables['invitations']!.single['state'], 'waiting');
    await press(tester, 'Stop invitations');
    expect(find.textContaining('Done.'), findsOne);
    expect(rows.tables['invitations']!.single['state'], 'declined');
  });

  testWidgets('a removed person hands their leads on', (tester) async {
    final ben = await withBen();
    lead('l1', 'Shop rebuild', person: ben);
    await open(tester, '/settings/team');
    expect(find.textContaining('1 open lead'), findsOne);
    await tap(tester, find.text('Ben Okafor'));
    await press(tester, 'Remove from workspace');
    expect(
      find.text(
        'Open leads: 1. Open tasks: 0. They go to the person you choose.',
      ),
      findsOne,
    );
    await press(tester, 'Remove');
    expect(find.text('Ben Okafor'), findsNothing);
    expect(member(ben)['state'], 'removed');
    expect(
      records.tables[SyncTable.leads]!['l1']!['assigned_to'],
      auth.account!.id,
    );
  });

  testWidgets('a role is changed, and ownership is offered and taken', (
    tester,
  ) async {
    final ben = await withBen(.admin);
    final app = await open(tester, '/settings/team');
    await tap(tester, find.text('Ben Okafor'));
    await tap(tester, find.text('Member').last);
    await press(tester, 'Change role');
    expect(find.text('Ben Okafor is now Member.'), findsOne);
    expect(member(ben)['role'], 'member');

    await press(tester, 'Transfer ownership');
    await press(tester, 'Ask to take over');
    expect(find.textContaining('give this workspace to'), findsOne);
    await tap(tester, find.text('Cancel').last);
    await press(tester, 'Cancel');
    await team.askOwner('w', ben);
    await be('ben@example.com');
    app
      ..invalidate(myWorkspaceProvider)
      ..read(routerProvider).go('/settings/team');
    await tester.pumpAndSettle();
    expect(
      find.text('Ana Reyes wants to make you the owner of this workspace.'),
      findsOne,
    );
    await press(tester, 'Accept');
    expect(member(ben)['role'], 'owner');
    expect(app.read(myWorkspaceProvider).value!.role, MemberRole.owner);
  });

  testWidgets('leads and tasks belong to a person', (tester) async {
    final ben = await withBen();
    lead('l1', 'Shop rebuild', person: ben);
    lead('l2', 'Logo for a bakery');
    final app = await open(tester, '/leads');
    expect(find.textContaining('Ben Okafor'), findsOne);
    await tap(tester, find.text('Mine'));
    expect(find.text('Shop rebuild'), findsNothing);
    expect(find.text('Logo for a bakery'), findsOne);
    await tap(tester, find.text('Everyone'));

    app.read(routerProvider).go('/leads/l2');
    await tester.pumpAndSettle();
    await pick(tester, 'Assign to', 'Ben Okafor');
    expect(records.tables[SyncTable.leads]!['l2']!['assigned_to'], ben);
  });

  testWidgets('someone alone sees nothing about assigning', (tester) async {
    lead('l1', 'Shop rebuild');
    await open(tester, '/leads/l1');
    expect(find.text('Assign to'), findsNothing);
    expect(find.text('Mine'), findsNothing);
  });

  testWidgets('switches, makes and leaves workspaces', (tester) async {
    await withBen();
    await be('ben@example.com');
    final app = await open(tester, '/today', width: 1280);
    await tap(tester, switcher('Northlight'));
    await tap(tester, find.text('Create a workspace'));
    await press(tester, 'Create workspace');
    expect(find.textContaining('2 to 80'), findsOne);
    await type(tester, 'Workspace name', 'Ben Studio');
    await press(tester, 'Create workspace');
    expect(app.read(myWorkspaceProvider).value!.name, 'Ben Studio');
    app.read(routerProvider).go('/today');
    await tester.pumpAndSettle();
    await tap(tester, switcher('Ben Studio'));
    await tap(tester, find.text('Northlight').last);
    expect(app.read(myWorkspaceProvider).value!.id, 'w');

    app.read(routerProvider).go('/settings/team');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Ben Okafor'));
    await press(tester, 'Leave workspace');
    expect(find.textContaining('go to Ana Reyes'), findsOne);
    await press(tester, 'Leave workspace');
    expect(app.read(myWorkspaceProvider).value!.name, 'Ben Studio');
  });

  testWidgets('says so when access has ended', (tester) async {
    final ben = await withBen();
    await be('ben@example.com');
    final app = await open(tester, '/today');
    expect(app.read(myWorkspaceProvider).value!.id, 'w');
    member(ben)['state'] = 'removed';
    await app.read(myWorkspaceProvider.notifier).again();
    await tester.pumpAndSettle();
    expect(find.text('You no longer have access to Northlight.'), findsOne);
  });

  testWidgets('without the Team plan it says what the plan brings', (
    tester,
  ) async {
    rows.tables['entitlements']!.single['paid_plan'] = 'free';
    final app = await open(tester, '/settings/team');
    expect(find.text('Work with your team'), findsOne);
    expect(find.text('Invite people'), findsNothing);
    await press(tester, 'See plans');
    expect(pathOf(app), '/settings/billing/plans');
  });

  testWidgets('every page fits every width and text size', (tester) async {
    final ben = await withBen();
    lead('l1', 'Shop rebuild', person: ben);
    final key = await invite('a.very.long.address.for.a.person@example.com');
    for (final width in [320.0, 390.0, 1024.0, 1440.0]) {
      for (final scale in [1.0, 2.0]) {
        for (final path in [
          '/settings/team',
          '/invitation?key=$key',
          '/invitation/stop?key=$key&all=1',
          '/leads',
          '/today',
        ]) {
          await open(tester, path, width: width, textScale: scale);
          expect(tester.takeException(), isNull, reason: '$path $width $scale');
        }
        await open(tester, '/settings/team', width: width, textScale: scale);
        await press(tester, 'Invite people');
        expect(tester.takeException(), isNull, reason: 'invite $width $scale');
      }
    }
  });
}
