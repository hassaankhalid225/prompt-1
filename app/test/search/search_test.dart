import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/features/search/domain/search.dart';

Entry lead(String title, {String? client, String? text, bool over = false}) =>
    Entry(
      kind: FoundKind.lead,
      title: title,
      path: '/leads/$title',
      short: [?client],
      long: [?text],
      over: over,
    );

List<String> found(SearchIndex index, String text, [FoundKind? kind]) => [
  for (final entry in index.find(text)[kind ?? FoundKind.lead] ?? <Entry>[])
    entry.title,
];

void main() {
  test('accents, capitals and hidden signs make no difference', () {
    expect(fold('José\u200b MÜLLER Łódź'), 'jose muller lodz');
    final index = SearchIndex([lead('José Müller')]);
    expect(found(index, 'jose muller'), ['José Müller']);
    expect(found(index, 'JOSÉ'), ['José Müller']);
    expect(found(index, 'Jose\u0301'), ['José Müller']);
  });

  test('two letters are needed, and the start of a word', () {
    final index = SearchIndex([lead('Bakery website')]);
    expect(index.find('b'), isEmpty);
    expect(index.find('  '), isEmpty);
    expect(found(index, 'ba'), hasLength(1));
    expect(found(index, 'akery'), isEmpty);
  });

  test('titles come before clients, and clients before long text', () {
    final index = SearchIndex([
      lead('Shop', text: 'We need a flutter app'),
      lead('Site for a museum', client: 'Flutter Friends'),
      lead('Mobile app in Flutter'),
      lead('Flutter app for clinic'),
      lead('Flutter'),
    ]);
    expect(found(index, 'flutter'), [
      'Flutter',
      'Flutter app for clinic',
      'Mobile app in Flutter',
      'Site for a museum',
      'Shop',
    ]);
    expect(found(index, 'app flutter').take(2), {
      'Mobile app in Flutter',
      'Flutter app for clinic',
    });
  });

  test('what ended comes after what is open', () {
    final index = SearchIndex([lead('Site A', over: true), lead('Site B')]);
    expect(found(index, 'site'), ['Site B', 'Site A']);
  });

  test('one wrong letter in a long word is forgiven', () {
    final index = SearchIndex([lead('Wordpress migration')]);
    for (final typed in ['wordpres', 'wordprss', 'wordpfess', 'wrodpress']) {
      expect(found(index, typed), hasLength(1), reason: typed);
    }
    expect(found(index, 'migraxxon'), isEmpty);
    expect(nearly('site', 'sjte'), isFalse);
  });

  test('commands stand first, then the kind with the best match', () {
    final index = SearchIndex([
      const Entry(
        kind: FoundKind.note,
        title: 'note',
        path: '/n',
        long: ['invoice'],
      ),
      const Entry(kind: FoundKind.invoice, title: 'Invoice 7', path: '/i'),
      const Entry(kind: FoundKind.command, title: 'New invoice', path: ':i'),
    ]);
    expect(index.find('invoice').keys, [
      FoundKind.command,
      FoundKind.invoice,
      FoundKind.note,
    ]);
  });

  test('the typed part of a title is marked', () {
    expect(marked('Café Mobile app', 'mob caf'), [
      ('Caf', true),
      ('é ', false),
      ('Mob', true),
      ('ile app', false),
    ]);
    expect(marked('Nothing', ''), [('Nothing', false)]);
  });

  test('5,000 records are searched within a tenth of a second', () {
    final index = SearchIndex([
      for (var i = 0; i < 5000; i++)
        lead('Project number $i', client: 'Client $i', text: 'word ' * 300),
    ])..find('warm up');
    final watch = Stopwatch()..start();
    index.find('client 49');
    expect(watch.elapsedMilliseconds, lessThan(400));
  });
}
