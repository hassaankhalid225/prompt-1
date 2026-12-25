/// Web addresses as people type them.
abstract final class WebAddress {
  static bool isValid(String text) {
    final uri = Uri.tryParse(text);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.') &&
        !text.contains(' ');
  }

  static const _marketplaces = {
    'upwork.com': 'Upwork',
    'fiverr.com': 'Fiverr',
    'freelancer.com': 'Freelancer.com',
    'peopleperhour.com': 'PeoplePerHour',
  };

  /// The marketplace an address belongs to. Messages and payment stay there.
  static String? marketplace(String address) {
    final host = Uri.tryParse(address)?.host.toLowerCase() ?? '';
    for (final MapEntry(key: site, value: name) in _marketplaces.entries) {
      if (host == site || host.endsWith('.$site')) return name;
    }
    return null;
  }
}
