/// The rules that need no AI and no network: reading a captured text, the
/// score, and duplicates. The phone, the web app and the server share it, so
/// all of them give the same answer.
library;

export 'src/duplicates.dart';
export 'src/facts.dart';
export 'src/listings.dart';
export 'src/marketplaces.dart';
export 'src/reader.dart';
export 'src/rules.dart';
export 'src/score.dart';
export 'src/skills.dart' show Skills;
