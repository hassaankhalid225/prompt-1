import 'package:paper/paper.dart' show Json;

/// The parts of a new contract. A starting point in plain words that a lawyer
/// has not looked at; the app says so where it is used. Text in double square
/// brackets has to be filled in before a contract can be sent.
const List<(String, String)> _clauses = [
  (
    'The work',
    'The Contractor does the work described in the scope of this contract for '
        'the Client, with reasonable care and skill. Work that is not in the '
        'scope needs a written agreement about its price and time first.',
  ),
  (
    'Time',
    'The work starts when this contract is signed by both sides and the first '
        'payment, if one is agreed, has arrived. Dates move by as long as the '
        'Contractor waits for information, access or feedback from the Client.',
  ),
  (
    'Price and payment',
    'The Client pays the price in this contract. Invoices are due within the '
        'number of days that is written on them. If a payment is more than 14 '
        'days late, the Contractor may stop the work until it has arrived.',
  ),
  (
    'Changes and feedback',
    'The Client looks at each delivery within 10 days and says in writing what '
        'does not match the scope. The Contractor corrects that at no cost. A '
        'delivery without an answer after 10 days counts as accepted.',
  ),
  (
    'Who owns the work',
    'The Client owns the final work once it is paid in full. Tools, libraries '
        'and earlier work of the Contractor stay with the Contractor; the '
        'Client may use them as a part of the final work without a time limit.',
  ),
  (
    'Confidential information',
    'Both sides keep private what the other marks as confidential or what is '
        'clearly meant to be, during the work and for two years after it. This '
        'does not cover what is public or has to be disclosed by law.',
  ),
  (
    'Ending early',
    'Either side can end this contract in writing with 14 days of notice. The '
        'Client then pays for the work that was done until that day, and gets '
        'what was finished.',
  ),
  (
    'Responsibility',
    'Neither side is responsible for indirect losses such as lost profit. What '
        'the Contractor owes under this contract is limited to the price that '
        'was paid for the work, except where the law does not allow a limit.',
  ),
  (
    'Law',
    'This contract follows the law of [[country or state]]. Both sides try to '
        'settle a dispute by talking before they go to court there. Changes to '
        'this contract are made in writing and agreed by both sides.',
  ),
];

/// With the country of the workspace in its place, when it is known.
List<Json> starterClauses(String? country) => [
  for (final (i, (title, body)) in _clauses.indexed)
    {
      'id': 'c${i + 1}',
      'title': title,
      'body': country == null
          ? body
          : body.replaceAll('[[country or state]]', country),
    },
];
