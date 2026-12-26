/// Section 4.1 of docs/prd/01_start_account_settings.md.
abstract final class AuthRules {
  static const passwordMin = 10;
  static const passwordMax = 72;
  static const codeLength = 6;
  static const codeLife = Duration(minutes: 15);
  static const sendWait = Duration(seconds: 60);
  static const wrongCodes = 5;

  /// How long the code field of the second step stays closed.
  static const closed = Duration(minutes: 5);

  static final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

  static String cleanEmail(String typed) => typed.trim().toLowerCase();

  static bool isEmail(String email) =>
      email.length <= 254 && _email.hasMatch(email);

  /// Digits only, so a code pasted with spaces works.
  static String cleanCode(String typed) =>
      typed.replaceAll(RegExp('[^0-9]'), '');

  /// The address to open after signing in. Only a path inside the app is
  /// accepted; anything that a browser could read as another site is dropped.
  static String? safeNext(String? next) {
    if (next == null || !next.startsWith('/') || next.startsWith('//')) {
      return null;
    }
    if (next.contains(r'\') || next.contains(RegExp(r'[\x00-\x1f]'))) {
      return null;
    }
    final uri = Uri.tryParse(next);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
    return next;
  }

  /// What a browser or this app calls itself, as a program and a system. Null
  /// where it is not known.
  static (String, String)? device(String agent) {
    final app = RegExp(r'^Tapish \((\w+)\)').firstMatch(agent)?.group(1);
    if (app != null) {
      return (
        'Tapish',
        switch (app) {
          'iOS' => 'iPhone',
          'macOS' => 'Mac',
          _ => '${app[0].toUpperCase()}${app.substring(1)}',
        },
      );
    }
    // The order matters: most browsers also name the ones they are like.
    final program = {
      'Edg': 'Edge',
      'OPR/': 'Opera',
      'SamsungBrowser': 'Samsung Internet',
      'Firefox': 'Firefox',
      'FxiOS': 'Firefox',
      'CriOS': 'Chrome',
      'Chrome': 'Chrome',
      'Safari': 'Safari',
    }.entries.where((e) => agent.contains(e.key)).firstOrNull?.value;
    final system = {
      'iPhone': 'iPhone',
      'iPad': 'iPad',
      'Android': 'Android',
      'Windows': 'Windows',
      'CrOS': 'ChromeOS',
      'Mac OS X': 'Mac',
      'Linux': 'Linux',
    }.entries.where((e) => agent.contains(e.key)).firstOrNull?.value;
    return program == null || system == null ? null : (program, system);
  }

  /// A key in groups of four, to type by hand.
  static String inGroups(String key) =>
      RegExp('.{1,4}').allMatches(key).map((m) => m.group(0)).join(' ');
}
