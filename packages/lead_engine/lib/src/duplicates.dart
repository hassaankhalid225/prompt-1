import 'dart:math' as math;

/// The parts of a lead that tell whether it is there already.
class LeadIdentity {
  const LeadIdentity({
    required this.title,
    required this.capturedAt,
    this.link,
    this.client,
    this.company,
    this.email,
    this.budget,
  });

  final String title;
  final DateTime capturedAt;
  final String? link;
  final String? client;
  final String? company;
  final String? email;

  /// Amount and currency in one word, or null when not stated.
  final String? budget;
}

abstract final class Duplicates {
  static final _marks = RegExp(r'[^\p{L}\p{N}\s]+', unicode: true);
  static final _spaces = RegExp(r'\s+');

  static bool alike(LeadIdentity a, LeadIdentity b) {
    if (a.link != null &&
        b.link != null &&
        cleanLink(a.link!) == cleanLink(b.link!)) {
      return true;
    }
    bool same(String? x, String? y) =>
        x != null &&
        y != null &&
        x.trim().isNotEmpty &&
        x.trim().toLowerCase() == y.trim().toLowerCase();
    if (same(a.client, b.client) ||
        same(a.company, b.company) ||
        same(a.email, b.email)) {
      return similarity(a.title, b.title) >= 850;
    }
    return ((a.client ?? '').trim().isEmpty ||
            (b.client ?? '').trim().isEmpty) &&
        _clean(a.title) == _clean(b.title) &&
        _clean(a.title).isNotEmpty &&
        a.budget == b.budget &&
        a.capturedAt.difference(b.capturedAt).abs() <= const Duration(days: 30);
  }

  /// An address without what differs between two copies of the same link.
  static String cleanLink(String link) {
    final uri = Uri.tryParse(link.trim());
    if (uri == null || uri.host.isEmpty) return link.trim();
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    final path = uri.path.replaceFirst(RegExp(r'/$'), '');
    final query = [
      for (final part in uri.query.split('&'))
        if (part.isNotEmpty && !_tracking(part.split('=').first.toLowerCase()))
          part,
    ].join('&');
    return '$host$path${query.isEmpty ? '' : '?$query'}';
  }

  static bool _tracking(String key) =>
      key.startsWith('utm_') ||
      const {'fbclid', 'gclid', 'ref', 'source'}.contains(key);

  static String _clean(String title) => title
      .toLowerCase()
      .replaceAll(_marks, '')
      .replaceAll(_spaces, ' ')
      .trim();

  /// How alike two titles are, in thousandths, by their pairs of letters.
  static int similarity(String a, String b) {
    final first = _pairs(a);
    final second = _pairs(b);
    final all =
        first.values.fold<int>(0, (x, y) => x + y) +
        second.values.fold<int>(0, (x, y) => x + y);
    if (all == 0) return _clean(a) == _clean(b) ? 1000 : 0;
    var shared = 0;
    for (final MapEntry(:key, :value) in first.entries) {
      shared += math.min(value, second[key] ?? 0);
    }
    return 2000 * shared ~/ all;
  }

  static Map<String, int> _pairs(String title) {
    final pairs = <String, int>{};
    for (final word in _clean(title).split(' ')) {
      final letters = word.runes.toList();
      for (var i = 0; i + 1 < letters.length; i++) {
        final pair = String.fromCharCodes([letters[i], letters[i + 1]]);
        pairs[pair] = (pairs[pair] ?? 0) + 1;
      }
    }
    return pairs;
  }
}
