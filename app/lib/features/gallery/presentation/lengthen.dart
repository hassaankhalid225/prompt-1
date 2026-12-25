const _accents = {
  'a': 'á', 'e': 'ë', 'i': 'î', 'o': 'ö', 'u': 'ü', 'c': 'ç', 'n': 'ñ', //
  'A': 'Å', 'E': 'É', 'I': 'Î', 'O': 'Ø', 'U': 'Û', 'S': 'Š', 's': 'š',
};

/// [text] with accents, 40% longer, in brackets.
String lengthen(String text) {
  final extra = (text.length * .4).ceil();
  final filler = StringBuffer();
  while (filler.length < extra) {
    filler.write(filler.length % 6 == 0 ? ' ' : 'õ');
  }
  final accented = text.split('').map((ch) => _accents[ch] ?? ch).join();
  return '[$accented$filler]';
}
