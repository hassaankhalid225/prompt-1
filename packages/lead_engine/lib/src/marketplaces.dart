/// Freelance marketplaces, and sites with their own rule for copied text. Only
/// their plain names are ever shown.
abstract final class Marketplaces {
  static const _sites = {
    'upwork.com': 'Upwork',
    'fiverr.com': 'Fiverr',
    'freelancer.com': 'Freelancer.com',
    'peopleperhour.com': 'PeoplePerHour',
    'guru.com': 'Guru',
    'toptal.com': 'Toptal',
    'workana.com': 'Workana',
    'contra.com': 'Contra',
    'malt.com': 'Malt',
    'malt.fr': 'Malt',
    'malt.de': 'Malt',
    'malt.es': 'Malt',
    'malt.uk': 'Malt',
  };

  /// Sites that are not marketplaces, but whose terms leave copying open.
  static const _notice = {'linkedin.com': 'LinkedIn'};

  /// Sites whose terms forbid any copying. Nothing from them is stored.
  static const _refused = {'craigslist.org': 'Craigslist'};

  /// Phrases that belong to the pages of one marketplace. Two of them name it.
  static const _phrases = {
    'Upwork': [
      'connects to submit',
      'send a proposal for',
      'more than 30 hrs/week',
      'less than 30 hrs/week',
      'activity on this job',
      'hire rate',
      'upwork',
      'payment method verified',
    ],
    'Freelancer.com': [
      'freelancer.com',
      'average bid',
      'place a bid',
      'project id:',
    ],
    'PeoplePerHour': ['peopleperhour', 'proposals left', 'project fee'],
    'Fiverr': ['fiverr', 'buyer request', 'brief match', 'gig'],
    'Guru': ['guru.com', 'quotes received'],
    'Workana': ['workana', 'place a bid'],
  };

  static List<String> get names => _sites.values.toSet().toList();

  static String? ofLink(String? link) => _find(_sites, link);
  static String? noticeOnly(String? link) => _find(_notice, link);
  static String? refused(String? link) => _find(_refused, link);

  static String? ofText(String text) {
    final lower = text.toLowerCase();
    for (final MapEntry(key: name, value: phrases) in _phrases.entries) {
      if (phrases.where(lower.contains).length >= 2) return name;
    }
    return null;
  }

  static String? _find(Map<String, String> sites, String? link) {
    final host = Uri.tryParse(link ?? '')?.host.toLowerCase() ?? '';
    for (final MapEntry(key: site, value: name) in sites.entries) {
      if (host == site || host.endsWith('.$site')) return name;
    }
    return null;
  }
}
