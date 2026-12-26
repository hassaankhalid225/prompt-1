/// A text that every new workspace starts with.
class StarterText {
  const StarterText(
    this.starter,
    this.name,
    this.body, {
    this.length,
    this.tags = const [],
  });

  final String starter;
  final String name;
  final String body;

  /// Set for a reply template. A snippet has none.
  final String? length;
  final List<String> tags;

  Map<String, Object?> toFields() => {
    'kind': length == null ? 'snippet' : 'reply',
    'starter': starter,
    'name': name,
    'body': body,
    'length': length,
    'tags': tags,
  };
}

/// The same texts as private.add_starters in supabase/migrations, which a test
/// compares. The demo and a server in memory have them from here.
const starterTexts = [
  StarterText(
    'short',
    'Short reply',
    'Hi {{client.first_name}},\n'
        '\n'
        'You need [[what the client needs, in their own words]].\n'
        '\n'
        'I would start with [[the first thing you would do]].\n'
        '\n'
        '[[One skill or result that fits this job]].\n'
        '\n'
        '[[One question that helps you begin]]?',
    length: 'short',
  ),
  StarterText(
    'standard',
    'Standard reply',
    'Hi {{client.first_name}},\n'
        '\n'
        'You need [[what the client needs, in their own words]]. What '
        'matters most here is [[the result they are after]].\n'
        '\n'
        'This is how I would do it:\n'
        '1. [[First step, and what they get from it]]\n'
        '2. [[Second step]]\n'
        '3. [[Last step, and how it is handed over]]\n'
        '\n'
        '[[One or two skills or results that fit this job]].\n'
        '\n'
        '[[One question, or one next step such as a short call]]?',
    length: 'standard',
  ),
  StarterText(
    'detailed',
    'Detailed reply',
    'Hi {{client.first_name}},\n'
        '\n'
        'You need [[what the client needs, in their own words]]. The result'
        ' you are after is [[the result]], and the hard part is [[the risk '
        'you see]].\n'
        '\n'
        'How I would do it\n'
        '1. [[First step, and what they get from it]]\n'
        '2. [[Second step]]\n'
        '3. [[Third step]]\n'
        '4. [[Last step, and how it is handed over]]\n'
        '\n'
        'Work like this\n'
        '[[Two or three results that fit this job, with their real '
        'numbers]].\n'
        '\n'
        'What I need from you\n'
        '[[Access, texts or decisions you need to begin]].\n'
        '\n'
        '[[One next step, such as a short call this week]]?',
    length: 'detailed',
  ),
  StarterText(
    'howIWork',
    'How I work',
    'I work in short steps. You see something working after each one, '
        'and we agree on the next step before I start it.',
    tags: ['process'],
  ),
  StarterText(
    'howPayment',
    'How payment works',
    'A deposit starts the work. The rest is split over the steps we '
        'agree on, so you pay for what you have seen.',
    tags: ['payment'],
  ),
  StarterText(
    'whatINeed',
    'What I need to start',
    'To start I need access to what exists today, the texts and '
        'pictures you want to use, and the name of one person who decides.',
    tags: ['process'],
  ),
  StarterText(
    'revisions',
    'Revisions',
    'Each step includes two rounds of changes. If you want more, I tell'
        ' you the cost before I start.',
    tags: ['process'],
  ),
  StarterText(
    'whenICanStart',
    'When I can start',
    'I can start on [[date]] and expect the first result by [[date]].',
    tags: ['timing'],
  ),
  StarterText(
    'thanks',
    'Thanks and next step',
    'Thanks for reading. If this fits, send me a time for a short call '
        'and I will bring a plan for the first step.',
    tags: ['closing'],
  ),
];
